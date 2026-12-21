//! Fake ports and helpers shared by the HTTP tests.

#![allow(dead_code)] // Each test crate uses a different part of this module.

use std::collections::{HashMap, HashSet};
use std::sync::Arc;
use std::sync::Mutex;
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};
use std::time::SystemTime;

use api::routes::mcp::AgentEndpoint;
use api::state::{
    AccountReviewUseCases, AgentUseCases, CategoryUseCases, DeviceUseCases, ExpenseUseCases,
    GroupNotificationUseCases, GroupUseCases, InviteUseCases, PaymentUseCases, ReceiptUseCases,
    ReminderUseCases, SyncPorts, SyncUseCases,
};
use api::{
    AndroidApp, AppSignInConfig, AppState, ClientAddress, LegalLinks, PushConfig, RateLimiter,
    TrustedProxies, UserRateLimiter, WebConfig, router,
};
use application::policies::AccountApproval;
use application::ports::{
    AccountActions, AgentClientDirectory, AgentIdentity, AgentRepository, AgentTokenVerifier,
    AuthError, AuthorizationParameters, AuthorizationRequest, BalanceRepository,
    CategoryRepository, DeviceRepository, EntryRepository, ExpenseRepository, GroupRepository,
    IdentityProvider, InviteRepository, LoginError, MutedGroupRepository, NewUser,
    PaymentRepository, PendingLogin, ProviderLogin, ProviderLogout, ReceiptRepository,
    ReceiptStorage, ReferenceRateRepository, ReminderRepository, RepositoryError, SessionLifetime,
    SessionRepository, SessionToken, StatisticsRepository, TokenVerifier, UpsertedUser,
    UserRepository, VerifiedIdentity,
};
use application::testing::{
    FixedAgentDirectory, FixedThumbnailMaker, InMemoryActivities, InMemoryAgents,
    InMemoryCredentials, InMemoryDeviceRepository, InMemoryGroupRepository, InMemoryLinkedAccounts,
    InMemoryPayees, InMemoryPendingAccounts, InMemoryProcessedMutations, InMemoryProfiles,
    InMemoryReceiptStorage, InMemoryReferenceRates, RecordingAccountMailer,
    RecordingProviderAccounts, category_templates,
};
use application::use_cases::{
    ApproveAccount, AuthenticateSession, DeleteAccount, Directories, EndProviderSession,
    FinishAccountAction, FinishLogin, GetBalances, GetExchangeRate, GetPayeeDetails, GetStatistics,
    IdentifyUser, Limits, LinkedAccounts, ListActivities, ListCredentials, ListEntries,
    ListPendingAccounts, Logout, RejectAccount, StartLogin, UpdatePayeeDetails, UpdateProfile,
};
use async_trait::async_trait;
use axum::Router;
use axum::body::{Body, to_bytes};
use axum::http::{Request, Response, header};
use domain::{Currency, Transport, TrustedAgentCallbacks, User, UserId};
use serde_json::Value;
use tower::ServiceExt;

/// Receipts with the test limits and a thumbnail for every photo.
fn receipt_use_cases(
    groups: &Arc<dyn GroupRepository>,
    expenses: &Arc<dyn ExpenseRepository>,
    receipts: &Arc<dyn ReceiptRepository>,
    storage: &Arc<dyn ReceiptStorage>,
) -> ReceiptUseCases {
    ReceiptUseCases::new(
        groups,
        expenses,
        receipts,
        storage,
        RECEIPT_MAX_BYTES,
        Some(RECEIPT_UPLOADS_PER_HOUR),
        Arc::new(FixedThumbnailMaker),
    )
}

/// The rate limits trust any proxy: requests in tests have no peer.
const FORWARDED_FOR: ClientAddress = ClientAddress::ForwardedFor(TrustedProxies::any());

pub const PUBLIC_URL: &str = "https://schplitt.example";
/// The MCP endpoint (ADR 0012).
pub const MCP_URL: &str = "https://schplitt.example/mcp";

/// The server's VAPID key the fakes announce; without a push gateway,
/// they deliver only to UnifiedPush.
pub const VAPID_PUBLIC_KEY: &str = "BPushKeyOfTheTestServer";

/// The app the server vouches for in `assetlinks.json`.
pub const ANDROID_PACKAGE: &str = "de.schepel.schplitt";
pub const ANDROID_CERT_FINGERPRINT: &str = "14:6D:E9:83:C5:73:06:50:D8:EE:B9:95:2F:34:FC:64:16:A0:83:42:E6:1D:BE:A8:8A:04:96:B2:3F:CF:44:E5";

/// The issuer `GET /api/v1/auth-config` names.
/// The privacy policy the HTTP tests' server names; it names no legal notice.
pub const PRIVACY_POLICY_URL: &str = "https://schplitt.example/datenschutz";

pub const ISSUER: &str = "https://auth.schplitt.example/realms/schplitt";

fn alice() -> VerifiedIdentity {
    VerifiedIdentity {
        issuer: "https://auth.example".to_owned(),
        subject: "alice".to_owned(),
        email: Some("alice@example.com".to_owned()),
        name: Some("Alice".to_owned()),
        preferred_username: None,
        locale: Some("de".to_owned()),
        authenticated_at: None,
    }
}

/// The identity right after signing in at the provider.
fn just_signed_in(identity: VerifiedIdentity) -> VerifiedIdentity {
    VerifiedIdentity {
        authenticated_at: Some(SystemTime::now()),
        ..identity
    }
}

/// The admin of the HTTP tests' server, when it asks for approval.
pub const ADMIN_EMAIL: &str = "admin@example.com";

/// Bob, who signed up and is no admin; his token is "bob".
fn bob() -> VerifiedIdentity {
    VerifiedIdentity {
        subject: "bob".to_owned(),
        email: Some("bob@example.com".to_owned()),
        name: Some("Bob".to_owned()),
        locale: Some("en".to_owned()),
        ..alice()
    }
}

/// The admin; their token is "admin".
fn admin() -> VerifiedIdentity {
    VerifiedIdentity {
        subject: "admin".to_owned(),
        email: Some(ADMIN_EMAIL.to_owned()),
        name: Some("Admin".to_owned()),
        ..alice()
    }
}

/// The user ID the fakes give the user with this subject.
pub fn user_id(subject: &str) -> UserId {
    let n = match subject {
        "alice" => 1,
        "bob" => 2,
        "admin" => 3,
        _ => 99,
    };
    UserId::from_uuid(uuid::Uuid::from_u128(n))
}

/// Accepts "good" (Alice), "bob" and "admin", reports "down" as provider
/// outage, rejects the rest.
pub struct FakeVerifier;

#[async_trait]
impl TokenVerifier for FakeVerifier {
    async fn verify(&self, token: &str) -> Result<VerifiedIdentity, AuthError> {
        match token {
            "good" => Ok(alice()),
            "good-fresh" => Ok(just_signed_in(alice())),
            "bob" => Ok(bob()),
            "admin" => Ok(admin()),
            "down" => Err(AuthError::ProviderUnavailable("test".to_owned())),
            _ => Err(AuthError::InvalidToken("test".to_owned())),
        }
    }
}

/// The client ID of the AI app Alice and Bob let in.
pub const AGENT_CLIENT: &str = "https://claude.ai/oauth/mcp-oauth-client-metadata";
/// The client ID of an app that signed in for Alice, which she has not
/// decided about.
pub const NEW_AGENT_CLIENT: &str = "4f0c-new-app";

/// AI agents' tokens (ADR 0012): "agent" is Alice's and "bob-agent"
/// Bob's, both from [`AGENT_CLIENT`]; "new-agent" Alice's from
/// [`NEW_AGENT_CLIENT`]. The app's tokens do not count here.
pub struct FakeAgentVerifier;

#[async_trait]
impl AgentTokenVerifier for FakeAgentVerifier {
    async fn verify(&self, token: &str) -> Result<AgentIdentity, AuthError> {
        let (user, client_id) = match token {
            "agent" => (alice(), AGENT_CLIENT),
            "bob-agent" => (bob(), AGENT_CLIENT),
            "new-agent" => (alice(), NEW_AGENT_CLIENT),
            "down" => return Err(AuthError::ProviderUnavailable("test".to_owned())),
            _ => return Err(AuthError::InvalidToken("test".to_owned())),
        };
        Ok(AgentIdentity {
            user,
            client_id: client_id.to_owned(),
        })
    }
}

fn agent_endpoint() -> AgentEndpoint {
    AgentEndpoint {
        verifier: Arc::new(FakeAgentVerifier),
        issuer: ISSUER.to_owned(),
        resource: MCP_URL.to_owned(),
    }
}

/// Alice's and Bob's agents from [`AGENT_CLIENT`] are let in; the
/// provider knows [`NEW_AGENT_CLIENT`].
fn agent_use_cases(
    agents: &Arc<InMemoryAgents>,
    groups: &Arc<InMemoryGroupRepository>,
    limits: Limits,
) -> AgentUseCases {
    agents.approved(user_id("alice"), AGENT_CLIENT, "Claude");
    agents.approved(user_id("bob"), AGENT_CLIENT, "Claude");
    let directory = FixedAgentDirectory::default();
    directory.add(
        NEW_AGENT_CLIENT,
        "Helpful Assistant",
        "https://assistant.example/callback",
    );
    let agent_port: Arc<dyn AgentRepository> = agents.clone();
    let directory: Arc<dyn AgentClientDirectory> = Arc::new(directory);
    let group_port: Arc<dyn GroupRepository> = groups.clone();
    let expense_port: Arc<dyn ExpenseRepository> = groups.clone();
    let payment_port: Arc<dyn PaymentRepository> = groups.clone();
    AgentUseCases::new(
        &agent_port,
        &directory,
        &group_port,
        &expense_port,
        &payment_port,
        limits,
        TrustedAgentCallbacks::vendors(),
    )
}

/// Echoes the profile back as a user whose ID follows the subject. Alice
/// has had her account since before approvals; for anyone else, the first
/// call creates the user, with the approval the use case asked for.
#[derive(Default)]
pub struct FakeUsers {
    seen: Mutex<HashSet<String>>,
}

#[async_trait]
impl UserRepository for FakeUsers {
    async fn upsert_by_identity(
        &self,
        user: &NewUser,
    ) -> Result<Option<UpsertedUser>, RepositoryError> {
        let alice = user.subject == "alice";
        let created = !alice && self.seen.lock().unwrap().insert(user.subject.clone());
        Ok(Some(UpsertedUser {
            user: User {
                id: user_id(&user.subject),
                display_name: user.display_name.clone(),
                email: user.email.clone(),
                locale: user.locale.clone(),
                default_currency: Currency::from_code("EUR").unwrap(),
                approved: alice || user.approved,
            },
            created,
        }))
    }
}

/// Starts attempts with state `s1`, accepts the codes "good" (Alice) and
/// "bob", reports the
/// code "down" and every call while `down` is set as an outage.
#[derive(Default)]
pub struct FakeProvider {
    pub down: AtomicBool,
}

#[async_trait]
impl IdentityProvider for FakeProvider {
    async fn authorization_request(
        &self,
        extra: Option<&AuthorizationParameters>,
    ) -> Result<AuthorizationRequest, LoginError> {
        if self.down.load(Ordering::SeqCst) {
            return Err(LoginError::ProviderUnavailable("test".to_owned()));
        }
        let mut url = "https://auth.example/auth?state=s1".to_owned();
        for (name, value) in extra.map_or_default(AuthorizationParameters::pairs) {
            url = format!("{url}&{name}={value}");
        }
        Ok(AuthorizationRequest {
            url,
            pending: PendingLogin {
                state: "s1".to_owned(),
                nonce: "n1".to_owned(),
                code_verifier: "v1".to_owned(),
            },
        })
    }

    async fn redeem(
        &self,
        code: &str,
        _pending: &PendingLogin,
    ) -> Result<ProviderLogin, LoginError> {
        match code {
            "fresh" => Ok(ProviderLogin {
                identity: just_signed_in(alice()),
                id_token: "id-token-of-alice".to_owned(),
            }),
            "good" => Ok(ProviderLogin {
                identity: alice(),
                id_token: "id-token-of-alice".to_owned(),
            }),
            "bob" => Ok(ProviderLogin {
                identity: VerifiedIdentity {
                    subject: "bob".to_owned(),
                    ..alice()
                },
                id_token: "id-token-of-bob".to_owned(),
            }),
            "down" => Err(LoginError::ProviderUnavailable("test".to_owned())),
            _ => Err(LoginError::Rejected("test".to_owned())),
        }
    }

    async fn logout_url(&self, id_token_hint: &str) -> Result<Option<String>, LoginError> {
        if self.down.load(Ordering::SeqCst) {
            return Err(LoginError::ProviderUnavailable("test".to_owned()));
        }
        Ok(Some(format!(
            "https://auth.example/logout?id_token_hint={id_token_hint}"
        )))
    }

    /// Accepts the token "logout-alice" for all of Alice's sessions.
    async fn verify_logout_token(&self, token: &str) -> Result<ProviderLogout, LoginError> {
        if self.down.load(Ordering::SeqCst) {
            return Err(LoginError::ProviderUnavailable("test".to_owned()));
        }
        match token {
            "logout-alice" => Ok(ProviderLogout {
                issuer: "https://auth.example".to_owned(),
                subject: Some("alice".to_owned()),
                session_id: None,
            }),
            _ => Err(LoginError::Rejected("test".to_owned())),
        }
    }
}

/// Sessions in memory: token → user and ID token. Deleting fails while
/// `broken` is set.
#[derive(Default)]
pub struct FakeSessions {
    pub by_token: Mutex<HashMap<String, (User, String)>>,
    pub broken: AtomicBool,
    created: AtomicUsize,
}

impl FakeSessions {
    pub async fn sign_in_alice(&self) -> String {
        let user = FakeUsers::default()
            .upsert_by_identity(&NewUser {
                issuer: "https://auth.example".to_owned(),
                subject: "alice".to_owned(),
                display_name: "Alice".to_owned(),
                email: None,
                locale: "de".to_owned(),
                approved: true,
            })
            .await
            .unwrap()
            .unwrap()
            .user;
        let token = format!(
            "session-{}",
            self.created.fetch_add(1, Ordering::SeqCst) + 1
        );
        self.by_token
            .lock()
            .unwrap()
            .insert(token.clone(), (user, "id-token-of-alice".to_owned()));
        token
    }
}

#[async_trait]
impl SessionRepository for FakeSessions {
    async fn create(&self, user: UserId, id_token: &str) -> Result<SessionToken, RepositoryError> {
        let token = format!(
            "session-{}",
            self.created.fetch_add(1, Ordering::SeqCst) + 1
        );
        let user = User {
            id: user,
            display_name: "Alice".to_owned(),
            email: None,
            locale: "de".to_owned(),
            default_currency: Currency::from_code("EUR").unwrap(),
            approved: true,
        };
        self.by_token
            .lock()
            .unwrap()
            .insert(token.clone(), (user, id_token.to_owned()));
        Ok(SessionToken::new(token))
    }

    async fn find_user(&self, token: &str) -> Result<Option<User>, RepositoryError> {
        Ok(self
            .by_token
            .lock()
            .unwrap()
            .get(token)
            .map(|(user, _)| user.clone()))
    }

    /// All sessions here are Alice's.
    async fn is_of_identity(
        &self,
        token: &str,
        _issuer: &str,
        subject: &str,
    ) -> Result<Option<bool>, RepositoryError> {
        let known = self.by_token.lock().unwrap().contains_key(token);
        Ok(known.then_some(subject == "alice"))
    }

    async fn delete(&self, token: &str) -> Result<Option<String>, RepositoryError> {
        if self.broken.load(Ordering::SeqCst) {
            return Err(RepositoryError("test".into()));
        }
        Ok(self
            .by_token
            .lock()
            .unwrap()
            .remove(token)
            .map(|(_, id_token)| id_token))
    }

    /// All sessions here are Alice's; without a provider session, all end.
    async fn delete_for_provider_session(
        &self,
        _issuer: &str,
        subject: Option<&str>,
        session_id: Option<&str>,
    ) -> Result<u64, RepositoryError> {
        if subject != Some("alice") || session_id.is_some() {
            return Ok(0);
        }
        let mut sessions = self.by_token.lock().unwrap();
        let ended = sessions.len() as u64;
        sessions.clear();
        Ok(ended)
    }
}

/// The router's state with fakes, and the fakes tests look into.
pub struct Fakes {
    pub state: AppState,
    pub provider: Arc<FakeProvider>,
    pub sessions: Arc<FakeSessions>,
    pub groups: Arc<InMemoryGroupRepository>,
    /// The ECB's rates of Friday, 30 October 2026.
    pub rates: Arc<InMemoryReferenceRates>,
    pub processed: Arc<InMemoryProcessedMutations>,
    pub receipt_storage: Arc<InMemoryReceiptStorage>,
    pub devices: Arc<InMemoryDeviceRepository>,
    /// Holds Alice, the user of the token "good".
    pub profiles: Arc<InMemoryProfiles>,
    pub activities: Arc<InMemoryActivities>,
    pub provider_accounts: Arc<RecordingProviderAccounts>,
    /// Accounts waiting for approval, for the admins' use cases.
    pub pending_accounts: Arc<InMemoryPendingAccounts>,
    pub mailer: Arc<RecordingAccountMailer>,
    pub credentials: Arc<InMemoryCredentials>,
    pub linked_accounts: Arc<InMemoryLinkedAccounts>,
    /// What users let their AI agents do.
    pub agents: Arc<InMemoryAgents>,
}

/// The largest receipt the HTTP tests' server takes.
pub const RECEIPT_MAX_BYTES: u64 = 64;
/// How many receipts a user may add within an hour in tests.
pub const RECEIPT_UPLOADS_PER_HOUR: usize = 12;

/// Holds Alice, the user of the token "good".
fn profiles_with_alice() -> Arc<InMemoryProfiles> {
    let profiles = Arc::new(InMemoryProfiles::default());
    profiles.insert(User {
        id: UserId::from_uuid(uuid::Uuid::from_u128(1)),
        display_name: "Alice".to_owned(),
        email: Some("alice@example.com".to_owned()),
        locale: "de".to_owned(),
        default_currency: Currency::from_code("EUR").unwrap(),
        approved: true,
    });
    profiles
}

/// Where the app signs in at the fake provider.
fn app_sign_in() -> AppSignInConfig {
    AppSignInConfig {
        issuer: ISSUER.to_owned(),
        client_id: "schplitt-app".to_owned(),
        scopes: vec!["openid".to_owned(), "offline_access".to_owned()],
        resource_indicator: false,
        actions: AccountActions::default(),
        account_url: None,
    }
}

impl Fakes {
    /// A server whose provider lets users change their account there.
    pub fn with_account_actions() -> Self {
        let mut fakes = Self::new();
        let parameters = |value| Some(AuthorizationParameters::parse(value).unwrap());
        let actions = AccountActions {
            add_passkey: parameters("kc_action=add"),
            change_password: parameters("kc_action=password"),
            change_email: parameters("kc_action=email"),
            add_totp: parameters("kc_action=totp"),
        };
        fakes.state.start_login =
            Arc::new(StartLogin::new(fakes.provider.clone(), actions.clone()));
        fakes.state.app_sign_in.actions = actions;
        fakes.state.app_sign_in.account_url = Some("https://auth.example/account".to_owned());
        fakes
    }
}

fn finish_login(
    provider: &Arc<FakeProvider>,
    identify_user: Arc<IdentifyUser>,
    sessions: &Arc<FakeSessions>,
) -> Arc<FinishLogin> {
    Arc::new(FinishLogin::new(
        provider.clone(),
        identify_user,
        sessions.clone(),
    ))
}

fn linked_account_use_cases(
    accounts: &Arc<InMemoryGroupRepository>,
    links: &Arc<InMemoryLinkedAccounts>,
    credentials: &Arc<InMemoryCredentials>,
) -> Arc<LinkedAccounts> {
    Arc::new(LinkedAccounts::new(
        accounts.clone(),
        Some(Directories {
            links: links.clone(),
            credentials: credentials.clone(),
        }),
    ))
}

fn delete_account(
    groups: &Arc<InMemoryGroupRepository>,
    provider_accounts: &Arc<RecordingProviderAccounts>,
) -> Arc<DeleteAccount> {
    Arc::new(DeleteAccount::new(
        groups.clone(),
        groups.clone(),
        Some(provider_accounts.clone()),
    ))
}

fn list_credentials(
    accounts: &Arc<InMemoryGroupRepository>,
    credentials: &Arc<InMemoryCredentials>,
) -> Arc<ListCredentials> {
    Arc::new(ListCredentials::new(
        accounts.clone(),
        Some(credentials.clone()),
    ))
}

fn finish_account_action(
    provider: &Arc<FakeProvider>,
    sessions: &Arc<FakeSessions>,
) -> Arc<FinishAccountAction> {
    Arc::new(FinishAccountAction::new(provider.clone(), sessions.clone()))
}

/// Identifies users in [`FakeUsers`].
fn identify_user(
    approval: &AccountApproval,
    mailer: &Arc<RecordingAccountMailer>,
) -> Arc<IdentifyUser> {
    Arc::new(IdentifyUser::new(
        Arc::new(FakeUsers::default()),
        approval.clone(),
        mailer.clone(),
    ))
}

/// The admins' use cases, on the accounts waiting in memory.
fn account_review(
    pending: &Arc<InMemoryPendingAccounts>,
    delete_account: Arc<DeleteAccount>,
    approval: &AccountApproval,
    mailer: &Arc<RecordingAccountMailer>,
) -> AccountReviewUseCases {
    AccountReviewUseCases {
        list: Arc::new(ListPendingAccounts::new(pending.clone(), approval.clone())),
        approve: Arc::new(ApproveAccount::new(
            pending.clone(),
            approval.clone(),
            mailer.clone(),
        )),
        reject: Arc::new(RejectAccount::new(
            pending.clone(),
            delete_account,
            approval.clone(),
            mailer.clone(),
        )),
    }
}

/// The ports the sync use cases need, all on the in-memory groups.
fn sync_ports(
    groups: &Arc<InMemoryGroupRepository>,
    processed: Arc<InMemoryProcessedMutations>,
    rates: Arc<dyn ReferenceRateRepository>,
) -> SyncPorts {
    SyncPorts {
        sync: groups.clone(),
        processed,
        groups: groups.clone(),
        categories: groups.clone(),
        expenses: groups.clone(),
        payments: groups.clone(),
        receipts: groups.clone(),
        rates,
    }
}

impl Fakes {
    pub fn new() -> Self {
        Self::with_limits(Limits::default())
    }

    /// With the server's limits for users and groups set.
    pub fn with_limits(limits: Limits) -> Self {
        Self::build(limits, AccountApproval::default())
    }

    /// New accounts wait for the approval of the admin ([`ADMIN_EMAIL`]).
    pub fn with_account_approval() -> Self {
        Self::build(
            Limits::default(),
            AccountApproval::new(true, [ADMIN_EMAIL.to_owned()]),
        )
    }

    fn build(limits: Limits, approval: AccountApproval) -> Self {
        let provider = Arc::new(FakeProvider::default());
        let sessions = Arc::new(FakeSessions::default());
        let mailer = Arc::new(RecordingAccountMailer::default());
        let pending_accounts = Arc::new(InMemoryPendingAccounts::default());
        let identify_user = identify_user(&approval, &mailer);
        let profiles = profiles_with_alice();
        let groups = Arc::new(InMemoryGroupRepository::default());
        let provider_accounts = Arc::new(RecordingProviderAccounts::default());
        let group_port: Arc<dyn GroupRepository> = groups.clone();
        let invite_port: Arc<dyn InviteRepository> = groups.clone();
        let category_port: Arc<dyn CategoryRepository> = groups.clone();
        let expense_port: Arc<dyn ExpenseRepository> = groups.clone();
        let payment_port: Arc<dyn PaymentRepository> = groups.clone();
        let balance_port: Arc<dyn BalanceRepository> = groups.clone();
        let statistics_port: Arc<dyn StatisticsRepository> = groups.clone();
        let entry_port: Arc<dyn EntryRepository> = groups.clone();
        let muted_port: Arc<dyn MutedGroupRepository> = groups.clone();
        let reminder_port: Arc<dyn ReminderRepository> = groups.clone();
        let devices = Arc::new(InMemoryDeviceRepository::default());
        let rates = Arc::new(InMemoryReferenceRates::default());
        let rate_port: Arc<dyn ReferenceRateRepository> = rates.clone();
        let processed = Arc::new(InMemoryProcessedMutations::default());
        let activities = Arc::new(InMemoryActivities::default());
        let receipt_port: Arc<dyn ReceiptRepository> = groups.clone();
        let receipt_storage = Arc::new(InMemoryReceiptStorage::default());
        let storage_port: Arc<dyn ReceiptStorage> = receipt_storage.clone();
        let sync = sync_ports(&groups, processed.clone(), rate_port.clone());
        let delete_account = delete_account(&groups, &provider_accounts);
        let payees = Arc::new(InMemoryPayees::default());
        let agents = Arc::new(InMemoryAgents::default());
        let credentials = Arc::new(InMemoryCredentials::default());
        let linked_accounts = Arc::new(InMemoryLinkedAccounts::default());
        let state = AppState {
            web: WebConfig::new(PUBLIC_URL).unwrap(),
            verifier: Arc::new(FakeVerifier),
            app_sign_in: app_sign_in(),
            android_app: AndroidApp::new(ANDROID_PACKAGE, ANDROID_CERT_FINGERPRINT).unwrap(),
            legal_links: LegalLinks::new(Some(PRIVACY_POLICY_URL), None).unwrap(),
            identify_user: identify_user.clone(),
            update_profile: Arc::new(UpdateProfile::new(profiles.clone())),
            get_payee_details: Arc::new(GetPayeeDetails::new(group_port.clone(), payees.clone())),
            update_payee_details: Arc::new(UpdatePayeeDetails::new(payees)),
            delete_account: delete_account.clone(),
            account_review: account_review(&pending_accounts, delete_account, &approval, &mailer),
            account_approval: approval,
            start_login: Arc::new(StartLogin::new(provider.clone(), AccountActions::default())),
            list_credentials: list_credentials(&groups, &credentials),
            linked_accounts: linked_account_use_cases(&groups, &linked_accounts, &credentials),
            finish_account_action: finish_account_action(&provider, &sessions),
            finish_login: finish_login(&provider, identify_user, &sessions),
            authenticate_session: Arc::new(AuthenticateSession::new(sessions.clone())),
            logout: Arc::new(Logout::new(provider.clone(), sessions.clone())),
            end_provider_session: Arc::new(EndProviderSession::new(
                provider.clone(),
                sessions.clone(),
            )),
            session_lifetime: SessionLifetime::default(),
            groups: GroupUseCases::new(&group_port, limits, Arc::new(category_templates())),
            invites: InviteUseCases::new(&group_port, &invite_port, limits),
            categories: CategoryUseCases::new(&group_port, &category_port),
            expenses: ExpenseUseCases::new(&group_port, &expense_port, &rate_port),
            payments: PaymentUseCases::new(&group_port, &payment_port, &rate_port),
            entries: Arc::new(ListEntries::new(group_port.clone(), entry_port)),
            activities: Arc::new(ListActivities::new(group_port.clone(), activities.clone())),
            balances: Arc::new(GetBalances::new(group_port.clone(), balance_port.clone())),
            statistics: Arc::new(GetStatistics::new(group_port.clone(), statistics_port)),
            exchange_rate: Arc::new(GetExchangeRate::new(rate_port)),
            receipts: receipt_use_cases(&group_port, &expense_port, &receipt_port, &storage_port),
            sync: SyncUseCases::new(sync),
            devices: DeviceUseCases::new(&(devices.clone() as Arc<dyn DeviceRepository>)),
            group_notifications: GroupNotificationUseCases::new(&group_port, &muted_port),
            reminders: ReminderUseCases::new(&group_port, &balance_port, &reminder_port),
            push: PushConfig {
                transports: vec![Transport::UnifiedPush],
                vapid_public_key: VAPID_PUBLIC_KEY.to_owned(),
            },
            invite_rate_limiter: Arc::new(RateLimiter::for_invites(FORWARDED_FOR)),
            agent_endpoint: Some(agent_endpoint()),
            agents: agent_use_cases(&agents, &groups, limits),
            agent_write_limiter: Arc::new(UserRateLimiter::for_agent_writes()),
        };
        Self {
            state,
            provider,
            sessions,
            groups,
            rates,
            processed,
            receipt_storage,
            devices,
            profiles,
            activities,
            provider_accounts,
            pending_accounts,
            mailer,
            credentials,
            linked_accounts,
            agents,
        }
    }

    pub fn router(&self) -> Router {
        router(self.state.clone())
    }

    pub async fn send(&self, request: Request<Body>) -> Response<Body> {
        self.router().oneshot(request).await.unwrap()
    }
}

/// Pushes with 100 results and pulls run to some kilobytes.
pub async fn json_body(response: Response<Body>) -> Value {
    serde_json::from_slice(&to_bytes(response.into_body(), 1 << 20).await.unwrap()).unwrap()
}

pub fn header_of(response: &Response<Body>, name: header::HeaderName) -> &str {
    response.headers()[name].to_str().unwrap()
}

/// All `Set-Cookie` values of the response, sorted (the cookie jar sends
/// them in any order), decoded and with attributes in one order
/// (`name=value; HttpOnly; SameSite=…; Secure; Path=…; Max-Age=…`).
/// `Expires`, which deletions add, is left out.
pub fn set_cookies(response: &Response<Body>) -> Vec<String> {
    let mut cookies: Vec<String> = response
        .headers()
        .get_all(header::SET_COOKIE)
        .iter()
        .map(|value| {
            let mut cookie = cookie::Cookie::parse_encoded(value.to_str().unwrap()).unwrap();
            cookie.unset_expires();
            cookie.to_string()
        })
        .collect();
    cookies.sort();
    cookies
}

/// The ID of the group's category `name`, as `listCategories` names it;
/// `group` is the group's path, such as `/api/v1/groups/{id}`.
///
/// # Panics
///
/// If the group has no such category.
pub async fn category_id(fakes: &Fakes, group: &str, name: &str) -> String {
    let request = Request::builder()
        .uri(format!("{group}/categories"))
        .header(header::AUTHORIZATION, "Bearer good")
        .body(Body::empty())
        .unwrap();
    let categories = json_body(fakes.send(request).await).await;
    categories
        .as_array()
        .unwrap()
        .iter()
        .find(|category| category["name"] == name)
        .unwrap_or_else(|| panic!("no category {name}"))["id"]
        .as_str()
        .unwrap()
        .to_owned()
}
