//! Composition root: reads configuration, wires adapters to use cases and
//! starts the HTTP server.
//!
//! `schplitt healthcheck` asks a running server whether it is healthy
//! instead, for container healthchecks. `schplitt check-idp [issuer]`
//! tells whether an identity provider has what Schplitt needs (ADR 0002).

mod health_probe;
mod provider_report;
#[cfg(test)]
mod tests;

use std::io::IsTerminal;
use std::time::Duration;
use std::{net::SocketAddr, path::PathBuf, sync::Arc};

use anyhow::Context;
use api::routes::web_session::CALLBACK_PATH;
use api::state::{
    AccountReviewUseCases, AgentUseCases, CategoryUseCases, DeviceUseCases, ExpenseUseCases,
    GroupNotificationUseCases, GroupUseCases, InviteUseCases, PaymentUseCases, ReceiptUseCases,
    ReminderUseCases, SyncPorts, SyncUseCases,
};
use api::{
    AndroidApp, AppSignInConfig, ClientAddress, LegalLinks, PushConfig, RateLimiter,
    TrustedProxies, UserRateLimiter, WebConfig, web_page,
};
use application::policies::AccountApproval;
use application::ports::{
    AccountActions, AccountMailer, AgentClientDirectory, AgentRepository, AuthorizationParameters,
    BalanceRepository, CategoryRepository, CredentialDirectory, DeviceRepository, EntryRepository,
    ExpenseRepository, FetchRange, GroupRepository, InviteRepository, MutedGroupRepository,
    PayeeRepository, PaymentRepository, ProviderAccounts, ReceiptRepository, ReceiptStorage,
    ReferenceRateRepository, ReminderRepository, SessionLifetime, StatisticsRepository,
    UnknownAgentClients,
};
use application::use_cases::{
    ApproveAccount, AuthenticateSession, DEFAULT_MAX_RECEIPT_BYTES,
    DEFAULT_RECEIPT_UPLOADS_PER_HOUR, DeleteAccount, Directories, EndProviderSession,
    FinishAccountAction, FinishLogin, GetBalances, GetExchangeRate, GetPayeeDetails, GetStatistics,
    IdentifyUser, Limits, LinkedAccounts, ListActivities, ListCredentials, ListEntries,
    ListPendingAccounts, Logout, PruneAgentClients, PurgeReceipts, RefreshReferenceRates,
    RejectAccount, SendNotifications, StartLogin, SweepReceiptFiles, UpdatePayeeDetails,
    UpdateProfile,
};
use axum::http::{HeaderValue, header};
use domain::CategoryTemplates;
use infrastructure::category_templates;
use infrastructure::ecb::EcbReferenceRateSource;
use infrastructure::image::ImageThumbnailMaker;
use infrastructure::keycloak::{KeycloakAccounts, KeycloakAccountsConfig, KeycloakSetupError};
use infrastructure::oidc::{
    AgentTokenConfig, AgentTokenVerifier, JwksTokenVerifier, OidcConfig, OidcIdentityProvider,
    WebClientConfig,
};
use infrastructure::postgres::{
    PgAccountRepository, PgActivityRepository, PgAgentRepository, PgBalanceRepository,
    PgCategoryRepository, PgChangeFeed, PgDeviceRepository, PgEntryRepository, PgExpenseRepository,
    PgGroupRepository, PgInviteRepository, PgMutedGroupRepository, PgPayeeRepository,
    PgPaymentRepository, PgProcessedMutationRepository, PgReceiptRepository,
    PgReferenceRateRepository, PgReminderRepository, PgSessionRepository, PgStatisticsRepository,
    PgSyncRepository, PgUserRepository, PgVapidKeyRepository,
};
use infrastructure::push::{
    GatewayClient, PublicResolver, PushDispatcher, VapidKey, WebPushClient,
};
use infrastructure::s3::{S3Config, S3ReceiptStorage};
use infrastructure::smtp::{LogOnlyAccountMailer, SmtpAccountMailer, SmtpConfig, SmtpSecurity};
use tower::ServiceBuilder;
use tower_http::{
    services::{ServeDir, ServeFile},
    set_header::SetResponseHeaderLayer,
    trace::TraceLayer,
};
use tracing_subscriber::EnvFilter;

struct Config {
    bind_addr: SocketAddr,
    /// Directory with the built web SPA (`web/build`).
    static_dir: PathBuf,
    /// `postgres://user:password@host/db`; contains a secret, never log it.
    database_url: String,
    web: WebConfig,
    oidc: OidcConfig,
    /// Where the app signs in (ADR 0002).
    app_sign_in: AppSignInConfig,
    /// The app that may open invite links (ADR 0004).
    android_app: Option<AndroidApp>,
    /// The operator's privacy policy and legal notice.
    legal_links: LegalLinks,
    /// Contains the client secret; its `Debug` hides it.
    web_client: WebClientConfig,
    /// Deletes accounts at Keycloak (ADR 0004); `None` leaves them there.
    /// Contains the client secret; its `Debug` hides it.
    keycloak_accounts: Option<KeycloakAccountsConfig>,
    /// Where rate limits take the client's address from.
    client_address: ClientAddress,
    /// Whether to fetch the ECB's reference rates (ADR 0003).
    ecb_rates: bool,
    /// The bucket for receipt files (ADR 0006); its `Debug` hides the
    /// secret.
    s3: S3Config,
    /// The largest receipt the server takes, in bytes.
    receipt_max_bytes: u64,
    /// How many receipts a user may add within an hour; `None` if any.
    receipt_uploads_per_hour: Option<usize>,
    push: PushSettings,
    /// What one user may take up (`MAX_GROUPS_PER_USER`, `MAX_GROUP_MEMBERS`,
    /// `MAX_AI_CLIENTS_PER_USER`).
    limits: Limits,
    /// The categories new groups start with (`CATEGORIES_FILE`).
    categories: CategoryTemplates,
    /// Whether new accounts wait for an admin (ADR 0004).
    account_approval: AccountApproval,
    /// Where mail goes out; `None` sends none. Its `Debug` hides the
    /// password.
    smtp: Option<SmtpConfig>,
    /// The MCP endpoint for AI agents (ADR 0012); `None` with `MCP=off`.
    agents: Option<AgentTokenConfig>,
    /// The return addresses of AI apps that are approved as soon as they
    /// sign in (`TRUSTED_AI_APP_CALLBACKS`).
    trusted_ai_apps: domain::TrustedAgentCallbacks,
    /// After how long clients AI apps registered themselves at Keycloak,
    /// and nobody connected, are deleted; `None` keeps them.
    unused_ai_clients: Option<Duration>,
}

/// How notifications are delivered (ADR 0008).
struct PushSettings {
    /// Where FCM and APNs notifications go; `None` sends none.
    gateway_url: Option<String>,
    /// Identifies this server to the gateway; a secret, never log it.
    gateway_key: Option<String>,
    /// Hosts of UnifiedPush endpoints that may have private addresses.
    unifiedpush_allowed_hosts: Vec<String>,
}

/// Ended web sessions are deleted this often.
const SESSION_CLEANUP_INTERVAL: Duration = Duration::from_hours(1);
const INVITE_CLEANUP_INTERVAL: Duration = Duration::from_hours(1);

/// Rate limiters forget idle clients this often.
const RATE_LIMIT_CLEANUP_INTERVAL: Duration = Duration::from_mins(10);

/// The ECB's reference rates are fetched this often, so the rates it
/// publishes on working days around 16:00 CET arrive soon after.
const ECB_RATES_INTERVAL: Duration = Duration::from_hours(1);

/// A failed fetch of the ECB's rates is tried again this soon.
const ECB_RATES_RETRY: Duration = Duration::from_mins(10);

/// Files of deleted receipts are removed this often.
const RECEIPT_CLEANUP_INTERVAL: Duration = Duration::from_hours(1);

/// Files no receipt has are looked for this often.
const RECEIPT_SWEEP_INTERVAL: Duration = Duration::from_hours(24);

/// The change log is checked for news this often.
const NOTIFICATION_INTERVAL: Duration = Duration::from_secs(5);

/// Devices not seen for a long time are deleted this often.
const DEVICE_CLEANUP_INTERVAL: Duration = Duration::from_hours(24);

/// Clients of AI apps nobody connected are looked for this often.
const AGENT_CLIENT_PRUNE_INTERVAL: Duration = Duration::from_hours(24);
const AGENT_CLIENT_PRUNE_DELAY: Duration = Duration::from_hours(1);

impl Config {
    fn from_env() -> anyhow::Result<Self> {
        let bind_addr = bind_addr()?;
        let static_dir = env_or("STATIC_DIR", "../web/build").into();
        let database_url = required("DATABASE_URL")?;
        let web = WebConfig::new(&required("PUBLIC_URL")?)?;
        let issuer = required("OIDC_ISSUER")?;
        let oidc = OidcConfig {
            issuer: issuer.clone(),
            // The app checks that tokens name the server it talks to
            // (ADR 0002).
            audience: optional("OIDC_AUDIENCE").unwrap_or_else(|| web.origin().to_owned()),
            app_client_id: env_or("OIDC_APP_CLIENT_ID", "schplitt-app"),
        };
        let app_sign_in = AppSignInConfig {
            issuer: oidc.issuer.clone(),
            client_id: oidc.app_client_id.clone(),
            scopes: app_scopes(
                &optional("OIDC_APP_SCOPES").unwrap_or_else(|| DEFAULT_APP_SCOPES.to_owned()),
            )?,
            resource_indicator: match env_or("OIDC_RESOURCE_INDICATOR", "off").as_str() {
                "on" => true,
                "off" => false,
                other => anyhow::bail!("OIDC_RESOURCE_INDICATOR must be on or off, not {other:?}"),
            },
            actions: account_actions()?,
            account_url: web_page("OIDC_ACCOUNT_URL", optional("OIDC_ACCOUNT_URL").as_deref())?,
        };
        let android_app = AndroidApp::new(
            &env_or("ANDROID_APP_PACKAGE", "de.schepel.schplitt"),
            &env_or("ANDROID_APP_CERT_FINGERPRINTS", ""),
        )?;
        let legal_links = LegalLinks::new(
            optional("PRIVACY_POLICY_URL").as_deref(),
            optional("LEGAL_NOTICE_URL").as_deref(),
        )?;
        let keycloak_accounts = optional("KEYCLOAK_ACCOUNTS_CLIENT_SECRET").map(|client_secret| {
            KeycloakAccountsConfig {
                issuer: issuer.clone(),
                client_id: env_or("KEYCLOAK_ACCOUNTS_CLIENT_ID", "schplitt-accounts"),
                client_secret,
            }
        });
        let web_client = WebClientConfig {
            issuer,
            client_id: env_or("OIDC_WEB_CLIENT_ID", "schplitt-web"),
            client_secret: required("OIDC_WEB_CLIENT_SECRET")?,
            redirect_uri: web.url(CALLBACK_PATH),
            post_logout_redirect_uri: web.url("/"),
        };
        let client_address = match env_or("CLIENT_ADDRESS", "peer").as_str() {
            "peer" => ClientAddress::Peer,
            "x-forwarded-for" => ClientAddress::ForwardedFor(
                TrustedProxies::parse(&env_or("TRUSTED_PROXIES", "")).context("TRUSTED_PROXIES")?,
            ),
            other => anyhow::bail!("CLIENT_ADDRESS must be peer or x-forwarded-for, not {other:?}"),
        };
        let agents = agents(&oidc.issuer, &web)?;
        let ecb_rates = match env_or("ECB_RATES", "on").as_str() {
            "on" => true,
            "off" => false,
            other => anyhow::bail!("ECB_RATES must be on or off, not {other:?}"),
        };
        let s3 = S3Config {
            endpoint: optional("S3_ENDPOINT"),
            bucket: required("S3_BUCKET")?,
            region: env_or("S3_REGION", "us-east-1"),
            access_key_id: required("S3_ACCESS_KEY_ID")?,
            secret_access_key: required("S3_SECRET_ACCESS_KEY")?,
        };
        let smtp = smtp(web.origin())?;
        let (receipt_max_bytes, receipt_uploads_per_hour) = receipt_limits()?;
        let push = PushSettings {
            gateway_url: optional("PUSH_GATEWAY_URL"),
            gateway_key: optional("PUSH_GATEWAY_KEY"),
            unifiedpush_allowed_hosts: optional("UNIFIEDPUSH_ALLOWED_HOSTS")
                .map_or_default(|hosts| hosts.split(',').map(str::to_owned).collect()),
        };
        Ok(Self {
            bind_addr,
            static_dir,
            database_url,
            web,
            oidc,
            app_sign_in,
            android_app,
            legal_links,
            web_client,
            keycloak_accounts,
            client_address,
            ecb_rates,
            s3,
            receipt_max_bytes,
            receipt_uploads_per_hour,
            push,
            limits: limits()?,
            categories: categories()?,
            account_approval: account_approval()?,
            smtp,
            agents,
            trusted_ai_apps: trusted_ai_apps()?,
            unused_ai_clients: unused_ai_clients()?,
        })
    }
}

/// `MCP` (default on): the endpoint for AI agents (ADR 0012) at
/// `PUBLIC_URL/mcp`, for tokens from the app's provider.
fn agents(issuer: &str, web: &WebConfig) -> anyhow::Result<Option<AgentTokenConfig>> {
    match env_or("MCP", "on").as_str() {
        "on" => Ok(Some(AgentTokenConfig {
            issuer: issuer.to_owned(),
            resource: web.url("/mcp"),
        })),
        "off" => Ok(None),
        other => anyhow::bail!("MCP must be on or off, not {other:?}"),
    }
}

/// `TRUSTED_AI_APP_CALLBACKS`: comma-separated return addresses of AI
/// vendors' own apps, which are approved at once (ADR 0012); unset or
/// empty for the connectors of Claude, `ChatGPT` and Le Chat, `none` for none.
fn trusted_ai_apps() -> anyhow::Result<domain::TrustedAgentCallbacks> {
    match optional("TRUSTED_AI_APP_CALLBACKS") {
        None => Ok(domain::TrustedAgentCallbacks::vendors()),
        Some(value) if value.trim().eq_ignore_ascii_case("none") => {
            Ok(domain::TrustedAgentCallbacks::default())
        }
        Some(value) => domain::TrustedAgentCallbacks::parse(value.split(',')).context(
            "TRUSTED_AI_APP_CALLBACKS lists HTTPS addresses such as \
             https://claude.ai/api/mcp/auth_callback, or is none",
        ),
    }
}

/// `UNUSED_AI_CLIENT_DAYS` (default 7; 0 keeps the clients).
fn unused_ai_clients() -> anyhow::Result<Option<Duration>> {
    let days = env_or("UNUSED_AI_CLIENT_DAYS", "7")
        .trim()
        .parse::<u16>()
        .context("UNUSED_AI_CLIENT_DAYS is not a number of days")?;
    Ok((days > 0).then(|| Duration::from_hours(24 * u64::from(days))))
}

/// `RECEIPT_MAX_BYTES` (default 10 MiB) and `RECEIPT_UPLOADS_PER_HOUR`
/// (default 50; 0 sets no limit).
fn receipt_limits() -> anyhow::Result<(u64, Option<usize>)> {
    let max_bytes = env_or("RECEIPT_MAX_BYTES", &DEFAULT_MAX_RECEIPT_BYTES.to_string())
        .parse()
        .context("RECEIPT_MAX_BYTES is not a number of bytes")?;
    let uploads_per_hour = env_or(
        "RECEIPT_UPLOADS_PER_HOUR",
        &DEFAULT_RECEIPT_UPLOADS_PER_HOUR.to_string(),
    )
    .parse::<usize>()
    .context("RECEIPT_UPLOADS_PER_HOUR is not a number")?;
    Ok((
        max_bytes,
        (uploads_per_hour > 0).then_some(uploads_per_hour),
    ))
}

/// `ACCOUNT_APPROVAL` (on or off, default off) and `ADMIN_EMAILS`, the
/// admins' addresses separated by commas.
fn account_approval() -> anyhow::Result<AccountApproval> {
    let required = match optional("ACCOUNT_APPROVAL").as_deref().unwrap_or("off") {
        "on" => true,
        "off" => false,
        other => anyhow::bail!("ACCOUNT_APPROVAL must be on or off, not {other:?}"),
    };
    let admins: Vec<String> = optional("ADMIN_EMAILS")
        .map_or_default(|admins| admins.split(',').map(str::to_owned).collect());
    let approval = AccountApproval::new(required, admins);
    anyhow::ensure!(
        !required || !approval.admins().is_empty(),
        "ACCOUNT_APPROVAL is on, but ADMIN_EMAILS names nobody to approve accounts"
    );
    Ok(approval)
}

/// `SMTP_HOST` and the rest; without it, no mail goes out.
fn smtp(public_url: &str) -> anyhow::Result<Option<SmtpConfig>> {
    let Some(host) = optional("SMTP_HOST") else {
        return Ok(None);
    };
    let security = match optional("SMTP_SECURITY").as_deref().unwrap_or("starttls") {
        "starttls" => SmtpSecurity::StartTls,
        "tls" => SmtpSecurity::Tls,
        "none" => SmtpSecurity::None,
        other => anyhow::bail!("SMTP_SECURITY must be starttls, tls or none, not {other:?}"),
    };
    let default_port = if security == SmtpSecurity::Tls {
        "465"
    } else {
        "587"
    };
    let port = env_or("SMTP_PORT", default_port)
        .parse()
        .context("SMTP_PORT is not a port number")?;
    let credentials = match (optional("SMTP_USER"), optional("SMTP_PASSWORD")) {
        (Some(user), Some(password)) => Some((user, password)),
        (None, None) => None,
        _ => anyhow::bail!("set both SMTP_USER and SMTP_PASSWORD, or neither"),
    };
    Ok(Some(SmtpConfig {
        host,
        port,
        security,
        credentials,
        from: required("SMTP_FROM")?,
        public_url: public_url.to_owned(),
    }))
}

fn bind_addr() -> anyhow::Result<SocketAddr> {
    env_or("BIND_ADDR", "0.0.0.0:8080")
        .parse()
        .context("BIND_ADDR is not a valid socket address")
}

fn required(name: &str) -> anyhow::Result<String> {
    std::env::var(name).with_context(|| format!("{name} is not set"))
}

/// What the app requests unless `OIDC_APP_SCOPES` says otherwise.
/// `offline_access` keeps it signed in while it is not used.
const DEFAULT_APP_SCOPES: &str = "openid profile email offline_access";

/// Splits `OIDC_APP_SCOPES` at spaces; `openid` must be among them.
fn app_scopes(value: &str) -> anyhow::Result<Vec<String>> {
    let scopes: Vec<String> = value.split_whitespace().map(str::to_owned).collect();
    anyhow::ensure!(
        scopes.iter().any(|scope| scope == "openid"),
        "OIDC_APP_SCOPES must contain openid"
    );
    Ok(scopes)
}

/// What users can change about their account at the provider (ADR 0002).
fn account_actions() -> anyhow::Result<AccountActions> {
    Ok(AccountActions {
        add_passkey: authorization_parameters("OIDC_ADD_PASSKEY_PARAMS")?,
        change_password: authorization_parameters("OIDC_CHANGE_PASSWORD_PARAMS")?,
        change_email: authorization_parameters("OIDC_CHANGE_EMAIL_PARAMS")?,
        add_totp: authorization_parameters("OIDC_ADD_TOTP_PARAMS")?,
    })
}

/// What one of the `OIDC_*_PARAMS` holds, e.g. `kc_action=UPDATE_PASSWORD`.
fn authorization_parameters(name: &str) -> anyhow::Result<Option<AuthorizationParameters>> {
    optional(name)
        .map(|value| AuthorizationParameters::parse(&value))
        .transpose()
        .with_context(|| name.to_owned())
}

/// `None` if the variable is unset or empty.
fn optional(name: &str) -> Option<String> {
    std::env::var(name)
        .ok()
        .filter(|value| !value.trim().is_empty())
}

/// `MAX_GROUPS_PER_USER` (empty: no limit) and `MAX_GROUP_MEMBERS` (members
/// with an account per group, default 100).
/// The host's categories for new groups from `CATEGORIES_FILE`, or the
/// default (ADR 0005).
fn categories() -> anyhow::Result<CategoryTemplates> {
    let Some(path) = optional("CATEGORIES_FILE") else {
        return Ok(category_templates::parse(category_templates::DEFAULT)?);
    };
    let json = std::fs::read_to_string(&path)
        .with_context(|| format!("CATEGORIES_FILE {path} cannot be read"))?;
    category_templates::parse(&json).with_context(|| format!("CATEGORIES_FILE {path}"))
}

fn limits() -> anyhow::Result<Limits> {
    let positive = |name: &str, value: String| -> anyhow::Result<usize> {
        match value.trim().parse::<usize>() {
            Ok(number) if number > 0 => Ok(number),
            _ => anyhow::bail!("{name} must be a whole number above 0, not {value:?}"),
        }
    };
    let groups_per_user = optional("MAX_GROUPS_PER_USER")
        .map(|value| positive("MAX_GROUPS_PER_USER", value))
        .transpose()?;
    let members_with_account = optional("MAX_GROUP_MEMBERS")
        .map(|value| positive("MAX_GROUP_MEMBERS", value))
        .transpose()?
        .unwrap_or(Limits::DEFAULT_MEMBERS_WITH_ACCOUNT);
    anyhow::ensure!(
        members_with_account <= Limits::MOST_MEMBERS,
        "MAX_GROUP_MEMBERS must be at most {}",
        Limits::MOST_MEMBERS
    );
    let ai_clients_per_user = optional("MAX_AI_CLIENTS_PER_USER")
        .map(|value| positive("MAX_AI_CLIENTS_PER_USER", value))
        .transpose()?
        .unwrap_or(Limits::DEFAULT_AI_CLIENTS_PER_USER);
    Ok(Limits {
        groups_per_user,
        members_with_account,
        ai_clients_per_user,
    })
}

fn env_or(name: &str, default: &str) -> String {
    std::env::var(name).unwrap_or_else(|_| default.to_owned())
}

fn main() -> anyhow::Result<()> {
    // Development builds read .env from the repository (see .env.example);
    // variables already set in the environment win. Release builds only use
    // the real environment.
    if cfg!(debug_assertions) {
        dotenvy::dotenv().ok();
    }
    // The healthcheck runs often and briefly, so it starts no runtime.
    if std::env::args().nth(1).as_deref() == Some("healthcheck") {
        let bind_addr = bind_addr()?;
        return health_probe::check(bind_addr)
            .with_context(|| format!("the server on {bind_addr} is not healthy"));
    }
    let runtime = tokio::runtime::Runtime::new().context("cannot start the async runtime")?;
    if std::env::args().nth(1).as_deref() == Some("check-idp") {
        let issuer = match std::env::args().nth(2) {
            Some(issuer) => issuer,
            None => required("OIDC_ISSUER")?,
        };
        return runtime.block_on(provider_report::print(&issuer));
    }
    runtime.block_on(run())
}

// The composition root wires every adapter to its use cases; splitting it
// would only move the list of ports elsewhere.
#[allow(clippy::too_many_lines)]
async fn run() -> anyhow::Result<()> {
    tracing_subscriber::fmt()
        // Colours only on a terminal, not in container logs.
        .with_ansi(std::io::stdout().is_terminal())
        .with_env_filter(
            EnvFilter::try_from_default_env().unwrap_or_else(|_| EnvFilter::new("info")),
        )
        .init();
    let config = Config::from_env()?;
    if config.web.is_plain_http_remotely() {
        tracing::warn!(
            public_url = %config.web.url("/"),
            "PUBLIC_URL uses http for other machines: sign-ins and session cookies cross the \
             network unencrypted. Put a reverse proxy with https in front (docs/self-hosting.md)"
        );
    }

    // Applying migrations at startup keeps the schema in step with the
    // binary.
    let database = infrastructure::postgres::connect_and_migrate(&config.database_url).await?;
    tracing::info!("database ready");

    let issuer = config.oidc.issuer.clone();
    let public_url = config.web.url("/");
    let session_lifetime = SessionLifetime::default();
    let sessions = Arc::new(PgSessionRepository::new(database.clone(), session_lifetime));
    let provider = Arc::new(
        OidcIdentityProvider::new(config.web_client).context("cannot set up the web sign-in")?,
    );
    let groups: Arc<dyn GroupRepository> = Arc::new(PgGroupRepository::new(database.clone()));
    let pg_invites = Arc::new(PgInviteRepository::new(database.clone()));
    let invites: Arc<dyn InviteRepository> = pg_invites.clone();
    let categories: Arc<dyn CategoryRepository> =
        Arc::new(PgCategoryRepository::new(database.clone()));
    let expenses: Arc<dyn ExpenseRepository> = Arc::new(PgExpenseRepository::new(database.clone()));
    let payments: Arc<dyn PaymentRepository> = Arc::new(PgPaymentRepository::new(database.clone()));
    let balances: Arc<dyn BalanceRepository> = Arc::new(PgBalanceRepository::new(database.clone()));
    let entries: Arc<dyn EntryRepository> = Arc::new(PgEntryRepository::new(database.clone()));
    let activities = Arc::new(PgActivityRepository::new(database.clone()));
    let statistics: Arc<dyn StatisticsRepository> =
        Arc::new(PgStatisticsRepository::new(database.clone()));
    let pg_devices = Arc::new(PgDeviceRepository::new(database.clone()));
    let devices: Arc<dyn DeviceRepository> = pg_devices.clone();
    let muted: Arc<dyn MutedGroupRepository> =
        Arc::new(PgMutedGroupRepository::new(database.clone()));
    let reminders: Arc<dyn ReminderRepository> =
        Arc::new(PgReminderRepository::new(database.clone()));
    let rates: Arc<dyn ReferenceRateRepository> =
        Arc::new(PgReferenceRateRepository::new(database.clone()));
    let invite_rate_limiter = Arc::new(RateLimiter::for_invites(config.client_address.clone()));
    let receipts: Arc<dyn ReceiptRepository> = Arc::new(PgReceiptRepository::new(database.clone()));
    let receipt_storage: Arc<dyn ReceiptStorage> =
        Arc::new(S3ReceiptStorage::new(&config.s3).context("cannot set up the receipt storage")?);
    let sync = SyncPorts {
        sync: Arc::new(PgSyncRepository::new(database.clone())),
        // Pushes apply at most four mutations at once.
        processed: Arc::new(PgProcessedMutationRepository::new(
            infrastructure::postgres::connect(&config.database_url, 4).await?,
        )),
        groups: groups.clone(),
        categories: categories.clone(),
        expenses: expenses.clone(),
        payments: payments.clone(),
        receipts: receipts.clone(),
        rates: rates.clone(),
    };
    let vapid_keys = PgVapidKeyRepository::new(database.clone());
    let push = push_dispatcher(&config.push, &vapid_keys, &public_url).await?;
    let push_config = PushConfig {
        transports: push.dispatcher.transports(),
        vapid_public_key: push.vapid_public_key.clone(),
    };
    let send_notifications = SendNotifications::new(
        Arc::new(PgChangeFeed::new(database.clone())),
        devices.clone(),
        Arc::new(push.dispatcher),
    );
    let keycloak = keycloak_accounts(config.keycloak_accounts)?;
    let delete_account = Arc::new(DeleteAccount::new(
        groups.clone(),
        Arc::new(PgAccountRepository::new(database.clone())),
        keycloak
            .clone()
            .map(|accounts| accounts as Arc<dyn ProviderAccounts>),
    ));
    let list_credentials = Arc::new(ListCredentials::new(
        Arc::new(PgAccountRepository::new(database.clone())),
        keycloak
            .clone()
            .map(|accounts| accounts as Arc<dyn CredentialDirectory>),
    ));
    let linked_accounts = Arc::new(LinkedAccounts::new(
        Arc::new(PgAccountRepository::new(database.clone())),
        keycloak.clone().map(|accounts| Directories {
            links: accounts.clone(),
            credentials: accounts,
        }),
    ));
    let agents: Arc<dyn AgentRepository> = Arc::new(PgAgentRepository::new(database.clone()));
    let prune_agent_clients = match (&keycloak, &config.agents, config.unused_ai_clients) {
        (Some(accounts), Some(_), Some(grace)) => {
            tracing::info!(
                days = grace.as_secs() / 86_400,
                "deleting AI app clients at Keycloak that nobody connected"
            );
            Some(PruneAgentClients::new(
                agents.clone(),
                accounts.clone(),
                grace,
            ))
        }
        _ => None,
    };
    let agent_directory: Arc<dyn AgentClientDirectory> = match keycloak {
        Some(accounts) => accounts,
        None => Arc::new(UnknownAgentClients),
    };
    let agent_write_limiter = Arc::new(UserRateLimiter::for_agent_writes());
    let payees: Arc<dyn PayeeRepository> = Arc::new(PgPayeeRepository::new(database.clone()));
    let users = Arc::new(PgUserRepository::new(database));
    let mailer = account_mailer(config.smtp)?;
    let approval = config.account_approval;
    if approval.required() {
        tracing::info!(
            admins = approval.admins().len(),
            "new accounts wait for approval"
        );
    }
    let identify_user = Arc::new(IdentifyUser::new(
        users.clone(),
        approval.clone(),
        mailer.clone(),
    ));
    let account_review = AccountReviewUseCases {
        list: Arc::new(ListPendingAccounts::new(users.clone(), approval.clone())),
        approve: Arc::new(ApproveAccount::new(
            users.clone(),
            approval.clone(),
            mailer.clone(),
        )),
        reject: Arc::new(RejectAccount::new(
            users.clone(),
            delete_account.clone(),
            approval.clone(),
            mailer,
        )),
    };
    let state = api::AppState {
        web: config.web,
        start_login: Arc::new(StartLogin::new(
            provider.clone(),
            config.app_sign_in.actions.clone(),
        )),
        list_credentials,
        linked_accounts,
        app_sign_in: config.app_sign_in,
        android_app: config.android_app,
        legal_links: config.legal_links,
        verifier: Arc::new(
            JwksTokenVerifier::new(config.oidc).context("cannot set up token verification")?,
        ),
        identify_user: identify_user.clone(),
        update_profile: Arc::new(UpdateProfile::new(users)),
        get_payee_details: Arc::new(GetPayeeDetails::new(groups.clone(), payees.clone())),
        update_payee_details: Arc::new(UpdatePayeeDetails::new(payees)),
        delete_account,
        account_approval: approval,
        account_review,
        finish_account_action: Arc::new(FinishAccountAction::new(
            provider.clone(),
            sessions.clone(),
        )),
        finish_login: Arc::new(FinishLogin::new(
            provider.clone(),
            identify_user,
            sessions.clone(),
        )),
        authenticate_session: Arc::new(AuthenticateSession::new(sessions.clone())),
        logout: Arc::new(Logout::new(provider.clone(), sessions.clone())),
        end_provider_session: Arc::new(EndProviderSession::new(provider, sessions.clone())),
        session_lifetime,
        groups: GroupUseCases::new(&groups, config.limits, Arc::new(config.categories.clone())),
        invites: InviteUseCases::new(&groups, &invites, config.limits),
        categories: CategoryUseCases::new(&groups, &categories),
        expenses: ExpenseUseCases::new(&groups, &expenses, &rates),
        payments: PaymentUseCases::new(&groups, &payments, &rates),
        entries: Arc::new(ListEntries::new(groups.clone(), entries)),
        activities: Arc::new(ListActivities::new(groups.clone(), activities)),
        balances: Arc::new(GetBalances::new(groups.clone(), balances.clone())),
        statistics: Arc::new(GetStatistics::new(groups.clone(), statistics)),
        exchange_rate: Arc::new(GetExchangeRate::new(rates.clone())),
        receipts: ReceiptUseCases::new(
            &groups,
            &expenses,
            &receipts,
            &receipt_storage,
            config.receipt_max_bytes,
            config.receipt_uploads_per_hour,
            Arc::new(ImageThumbnailMaker::default()),
        ),
        sync: SyncUseCases::new(sync),
        devices: DeviceUseCases::new(&devices),
        group_notifications: GroupNotificationUseCases::new(&groups, &muted),
        reminders: ReminderUseCases::new(&groups, &balances, &reminders),
        push: push_config,
        invite_rate_limiter: invite_rate_limiter.clone(),
        agent_endpoint: config.agents.map(agent_endpoint).transpose()?,
        agents: AgentUseCases::new(
            &agents,
            &agent_directory,
            &groups,
            &expenses,
            &payments,
            config.limits,
            config.trusted_ai_apps.clone(),
        ),
        agent_write_limiter: agent_write_limiter.clone(),
    };
    tracing::info!(%issuer, %public_url, "signing in with the identity provider");
    tracing::info!(
        groups_per_user = ?config.limits.groups_per_user,
        members_with_account = config.limits.members_with_account,
        ai_clients_per_user = config.limits.ai_clients_per_user,
        "limits for users and groups"
    );
    tracing::info!(client_address = ?config.client_address, "rate limits by client address");
    tracing::info!(bucket = %config.s3.bucket, "keeping receipts in S3");
    spawn_jobs(Jobs {
        sessions,
        invites: pg_invites,
        devices: pg_devices,
        send_notifications,
        invite_rate_limiter,
        agent_write_limiter,
        purge_receipts: PurgeReceipts::new(receipts.clone(), receipt_storage.clone()),
        sweep_receipt_files: SweepReceiptFiles::new(receipts, receipt_storage),
        reference_rates: if config.ecb_rates {
            let source =
                EcbReferenceRateSource::new().context("cannot set up fetching ECB rates")?;
            Some(RefreshReferenceRates::new(Arc::new(source), rates))
        } else {
            tracing::info!("not fetching ECB reference rates (ECB_RATES=off)");
            None
        },
        prune_agent_clients,
    });

    let policy = web_app_policy(&config.static_dir, &issuer)?;
    serve(config.bind_addr, &config.static_dir, policy, state).await
}

/// Mail over SMTP, or only a log line without `SMTP_HOST`.
/// The MCP endpoint's token check (ADR 0012).
fn agent_endpoint(config: AgentTokenConfig) -> anyhow::Result<api::routes::mcp::AgentEndpoint> {
    Ok(api::routes::mcp::AgentEndpoint {
        issuer: config.issuer.clone(),
        resource: config.resource.clone(),
        verifier: Arc::new(
            AgentTokenVerifier::new(config).context("cannot set up agent token verification")?,
        ),
    })
}

fn account_mailer(config: Option<SmtpConfig>) -> anyhow::Result<Arc<dyn AccountMailer>> {
    match config {
        Some(config) => {
            tracing::info!(host = %config.host, port = config.port, "mail goes out over SMTP");
            Ok(Arc::new(
                SmtpAccountMailer::new(config).context("cannot set up mail")?,
            ))
        }
        None => Ok(Arc::new(LogOnlyAccountMailer)),
    }
}

/// Keycloak's admin API, where accounts are deleted as well (ADR 0004)
/// and AI apps' clients looked up (ADR 0012).
fn keycloak_accounts(
    keycloak: Option<KeycloakAccountsConfig>,
) -> anyhow::Result<Option<Arc<KeycloakAccounts>>> {
    let Some(keycloak) = keycloak else {
        tracing::info!(
            "no KEYCLOAK_ACCOUNTS_CLIENT_SECRET: deleted accounts stay at the identity provider"
        );
        return Ok(None);
    };
    let client_id = keycloak.client_id.clone();
    match KeycloakAccounts::new(keycloak) {
        Ok(accounts) => {
            tracing::info!(%client_id, "deleting accounts at Keycloak too");
            Ok(Some(Arc::new(accounts)))
        }
        // deploy/.env.example sets the secret for the keycloak profile; with
        // another provider it means nothing.
        Err(KeycloakSetupError::InvalidIssuer(_)) => {
            tracing::warn!(
                "KEYCLOAK_ACCOUNTS_CLIENT_SECRET is set, but OIDC_ISSUER is no Keycloak realm: \
                 deleted accounts stay at the identity provider"
            );
            Ok(None)
        }
        Err(error) => Err(error).context("cannot set up deleting accounts at Keycloak"),
    }
}

/// Push delivery with the server's VAPID key, and its public half.
struct Push {
    dispatcher: PushDispatcher,
    vapid_public_key: String,
}

/// Sets up push delivery (ADR 0008). The VAPID key is created at the
/// first start and stays in the database for good.
async fn push_dispatcher(
    settings: &PushSettings,
    vapid_keys: &PgVapidKeyRepository,
    public_url: &str,
) -> anyhow::Result<Push> {
    let candidate = VapidKey::generate()?;
    let stored = vapid_keys
        .load_or_insert(&candidate)
        .await
        .context("cannot load the VAPID key")?;
    let vapid_key = VapidKey::from_pkcs8(&stored)?;
    let vapid_public_key = vapid_key.public_key();
    let resolver = PublicResolver::new(settings.unifiedpush_allowed_hosts.iter().cloned());
    let web_push = WebPushClient::new(Arc::new(vapid_key), public_url.to_owned(), resolver)
        .context("cannot set up Web Push")?;
    let gateway = if let Some(url) = &settings.gateway_url {
        let gateway = GatewayClient::new(url, settings.gateway_key.clone())
            .context("cannot set up the push gateway")?;
        tracing::info!(
            url = %gateway.url(),
            key = settings.gateway_key.is_some(),
            "sending FCM and APNs notifications through the push gateway"
        );
        Some(gateway)
    } else {
        tracing::info!("no PUSH_GATEWAY_URL: FCM and APNs devices get no notifications");
        None
    };
    if !settings.unifiedpush_allowed_hosts.is_empty() {
        tracing::info!(
            hosts = ?settings.unifiedpush_allowed_hosts,
            "UnifiedPush endpoints on these hosts may have private addresses"
        );
    }
    Ok(Push {
        dispatcher: PushDispatcher::new(gateway, web_push),
        vapid_public_key,
    })
}

/// The Content Security Policy of the web app (ADR 0009), which allows
/// the inline scripts of the built `index.html` by their hashes. Without a
/// built web app (only the API in development) it allows no inline script.
fn web_app_policy(static_dir: &std::path::Path, issuer: &str) -> anyhow::Result<HeaderValue> {
    let index = static_dir.join("index.html");
    let html = match std::fs::read_to_string(&index) {
        Ok(html) => html,
        Err(error) if error.kind() == std::io::ErrorKind::NotFound => {
            tracing::warn!(path = %index.display(), "no web app to serve");
            String::new()
        }
        Err(error) => {
            return Err(error).with_context(|| format!("cannot read {}", index.display()));
        }
    };
    HeaderValue::from_str(&api::web_app_policy(&html, issuer))
        .context("the web app's Content Security Policy is no valid header")
}

/// Serves the API and the web app until the server is told to stop.
async fn serve(
    bind_addr: SocketAddr,
    static_dir: &std::path::Path,
    policy: HeaderValue,
    state: api::AppState,
) -> anyhow::Result<()> {
    // Unknown paths fall back to the SPA so client-side routing works.
    let spa = ServiceBuilder::new()
        .layer(SetResponseHeaderLayer::overriding(
            header::CONTENT_SECURITY_POLICY,
            policy,
        ))
        .service(ServeDir::new(static_dir).fallback(ServeFile::new(static_dir.join("index.html"))));
    let app = api::router(state)
        .fallback_service(spa)
        .layer(TraceLayer::new_for_http());

    let listener = tokio::net::TcpListener::bind(bind_addr)
        .await
        .with_context(|| format!("cannot bind {bind_addr}"))?;
    tracing::info!(addr = %bind_addr, "listening");

    // Rate limits need the peer's address.
    axum::serve(
        listener,
        app.into_make_service_with_connect_info::<SocketAddr>(),
    )
    .with_graceful_shutdown(shutdown_signal())
    .await?;
    Ok(())
}

/// The background jobs, which run for the whole life of the server.
struct Jobs {
    sessions: Arc<PgSessionRepository>,
    invites: Arc<PgInviteRepository>,
    devices: Arc<PgDeviceRepository>,
    send_notifications: SendNotifications,
    invite_rate_limiter: Arc<RateLimiter>,
    agent_write_limiter: Arc<UserRateLimiter>,
    purge_receipts: PurgeReceipts,
    sweep_receipt_files: SweepReceiptFiles,
    /// `None` with `ECB_RATES=off`.
    reference_rates: Option<RefreshReferenceRates>,
    /// `None` without Keycloak's admin API, with `MCP=off` or
    /// `UNUSED_AI_CLIENT_DAYS=0`.
    prune_agent_clients: Option<PruneAgentClients>,
}

fn spawn_jobs(jobs: Jobs) {
    tokio::spawn(delete_ended_sessions(jobs.sessions));
    tokio::spawn(delete_dead_invites(jobs.invites));
    tokio::spawn(send_notifications(jobs.send_notifications));
    tokio::spawn(delete_unseen_devices(jobs.devices));
    tokio::spawn(forget_idle_clients(jobs.invite_rate_limiter));
    tokio::spawn(forget_idle_users(jobs.agent_write_limiter));
    tokio::spawn(purge_receipts(jobs.purge_receipts));
    tokio::spawn(sweep_receipt_files(jobs.sweep_receipt_files));
    if let Some(refresh) = jobs.reference_rates {
        tokio::spawn(refresh_reference_rates(refresh));
    }
    if let Some(prune) = jobs.prune_agent_clients {
        tokio::spawn(prune_agent_clients(prune));
    }
}

/// Runs for the whole life of the server, first an hour after it started,
/// when Keycloak is surely up.
async fn prune_agent_clients(prune: PruneAgentClients) {
    let mut interval = tokio::time::interval_at(
        tokio::time::Instant::now() + AGENT_CLIENT_PRUNE_DELAY,
        AGENT_CLIENT_PRUNE_INTERVAL,
    );
    loop {
        interval.tick().await;
        match prune.execute().await {
            Ok(0) => {}
            Ok(count) => tracing::info!(count, "deleted AI app clients nobody connected"),
            Err(error) => tracing::warn!(%error, "cannot delete AI app clients nobody connected"),
        }
    }
}

/// Runs for the whole life of the server.
async fn delete_ended_sessions(sessions: Arc<PgSessionRepository>) {
    let mut interval = tokio::time::interval(SESSION_CLEANUP_INTERVAL);
    loop {
        interval.tick().await;
        match sessions.delete_ended().await {
            Ok(0) => {}
            Ok(count) => tracing::info!(count, "deleted ended web sessions"),
            Err(error) => tracing::warn!(error = ?error, "cannot delete ended web sessions"),
        }
    }
}

/// Runs for the whole life of the server.
async fn delete_dead_invites(invites: Arc<PgInviteRepository>) {
    let mut interval = tokio::time::interval(INVITE_CLEANUP_INTERVAL);
    loop {
        interval.tick().await;
        match invites.delete_dead().await {
            Ok(0) => {}
            Ok(count) => tracing::info!(count, "deleted invites that are no longer live"),
            Err(error) => tracing::warn!(error = ?error, "cannot delete dead invites"),
        }
    }
}

/// Runs for the whole life of the server. A round that fails loses its
/// notifications at most; the next one goes on.
async fn send_notifications(notify: SendNotifications) {
    let mut interval = tokio::time::interval(NOTIFICATION_INTERVAL);
    // After a slow round, wait a whole interval instead of catching up.
    interval.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Delay);
    loop {
        interval.tick().await;
        match notify.execute().await {
            Ok(round) if round.sent + round.failed == 0 => {}
            Ok(round) => tracing::info!(
                sent = round.sent,
                failed = round.failed,
                retrying = round.retrying,
                removed = round.removed,
                "sent notifications"
            ),
            Err(error) => tracing::warn!(error = ?error, "cannot send notifications"),
        }
    }
}

/// Runs for the whole life of the server.
async fn delete_unseen_devices(devices: Arc<PgDeviceRepository>) {
    let mut interval = tokio::time::interval(DEVICE_CLEANUP_INTERVAL);
    loop {
        interval.tick().await;
        match devices.delete_unseen().await {
            Ok(0) => {}
            Ok(count) => tracing::info!(count, "deleted devices not seen for a long time"),
            Err(error) => tracing::warn!(error = ?error, "cannot delete devices not seen"),
        }
    }
}

/// Runs for the whole life of the server.
async fn forget_idle_clients(limiter: Arc<RateLimiter>) {
    let mut interval = tokio::time::interval(RATE_LIMIT_CLEANUP_INTERVAL);
    loop {
        interval.tick().await;
        limiter.forget_idle_clients();
    }
}

/// Runs for the whole life of the server.
async fn forget_idle_users(limiter: Arc<UserRateLimiter>) {
    let mut interval = tokio::time::interval(RATE_LIMIT_CLEANUP_INTERVAL);
    loop {
        interval.tick().await;
        limiter.forget_idle_users();
    }
}

/// Runs for the whole life of the server.
async fn purge_receipts(purge: PurgeReceipts) {
    let mut interval = tokio::time::interval(RECEIPT_CLEANUP_INTERVAL);
    loop {
        interval.tick().await;
        match purge.execute().await {
            Ok(0) => {}
            Ok(count) => tracing::info!(count, "removed the files of deleted receipts"),
            Err(error) => {
                tracing::warn!(error = ?error, "cannot remove the files of deleted receipts");
            }
        }
    }
}

/// Runs for the whole life of the server.
/// The first sweep waits a whole interval: a database restored only after
/// the server started would otherwise look as if no file had a receipt.
async fn sweep_receipt_files(sweep: SweepReceiptFiles) {
    let mut interval = tokio::time::interval_at(
        tokio::time::Instant::now() + RECEIPT_SWEEP_INTERVAL,
        RECEIPT_SWEEP_INTERVAL,
    );
    loop {
        interval.tick().await;
        match sweep.execute().await {
            Ok(0) => {}
            Ok(count) => tracing::info!(count, "removed files no receipt has"),
            Err(error) => tracing::warn!(error = ?error, "cannot look for files no receipt has"),
        }
    }
}

/// Runs for the whole life of the server. It fetches the last 90 days at
/// startup and after a failure, so no day goes missing, and else only the
/// latest day. Until a fetch succeeds, entries use the rates already
/// stored.
async fn refresh_reference_rates(refresh: RefreshReferenceRates) {
    let mut range = FetchRange::Last90Days;
    loop {
        let wait = match refresh.execute(range).await {
            Ok(refreshed) => {
                if refreshed.changed > 0 {
                    tracing::info!(
                        changed = refreshed.changed,
                        latest = ?refreshed.latest,
                        "fetched ECB reference rates"
                    );
                }
                range = FetchRange::LatestDay;
                ECB_RATES_INTERVAL
            }
            Err(error) => {
                tracing::warn!(error = ?error, "cannot fetch ECB reference rates");
                range = FetchRange::Last90Days;
                ECB_RATES_RETRY
            }
        };
        tokio::time::sleep(wait).await;
    }
}

/// Resolves on Ctrl+C or SIGTERM (sent by `docker stop`).
async fn shutdown_signal() {
    let ctrl_c = async {
        tokio::signal::ctrl_c().await.ok();
    };
    let terminate = async {
        if let Ok(mut signal) =
            tokio::signal::unix::signal(tokio::signal::unix::SignalKind::terminate())
        {
            signal.recv().await;
        }
    };
    tokio::select! {
        () = ctrl_c => {},
        () = terminate => {},
    }
    tracing::info!("shutting down");
}
