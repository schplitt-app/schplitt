//! Composition root of the push gateway: reads the configuration, loads
//! the app's credentials and serves the API (ADR 0008).
//!
//! `schplitt-push-gateway new-key <name>` prints a new key for a server
//! and the line for the keys file instead; `schplitt-push-gateway
//! healthcheck` asks a running gateway whether it is healthy, for
//! container healthchecks.

use std::io::IsTerminal;
use std::net::SocketAddr;
use std::num::NonZeroU32;
use std::path::PathBuf;
use std::sync::Arc;
use std::time::Duration;

use anyhow::Context;
use push_gateway::apns_client::{ApnsClient, ApnsConfig};
use push_gateway::client_address::ClientAddress;
use push_gateway::fcm_client::FcmClient;
use push_gateway::gateway_router::{GatewayState, router};
use push_gateway::health_probe;
use push_gateway::push_dispatcher::PushDispatcher;
use push_gateway::sender_limits::{PerMinute, SenderLimits};
use push_gateway::server_keys::{ServerKeys, new_key};
use tracing_subscriber::EnvFilter;

/// Requests to Google and Apple give up after this long, well within the
/// 20 seconds a request to the gateway may take.
const HTTP_TIMEOUT: Duration = Duration::from_secs(10);

/// Limits forget quiet servers this often.
const LIMIT_CLEANUP_INTERVAL: Duration = Duration::from_mins(10);

struct Config {
    bind_addr: SocketAddr,
    /// The JSON key of a service account of the app's Firebase project.
    fcm_service_account_file: Option<PathBuf>,
    apns: Option<ApnsFiles>,
    keys_file: Option<PathBuf>,
    allow_anonymous: bool,
    client_address: ClientAddress,
    per_minute: PerMinute,
}

struct ApnsFiles {
    key_file: PathBuf,
    key_id: String,
    team_id: String,
    topic: String,
}

impl Config {
    fn from_env() -> anyhow::Result<Self> {
        let bind_addr = bind_addr()?;
        let apns = match (
            optional("APNS_KEY_FILE"),
            optional("APNS_KEY_ID"),
            optional("APNS_TEAM_ID"),
            optional("APNS_TOPIC"),
        ) {
            (Some(key_file), Some(key_id), Some(team_id), Some(topic)) => Some(ApnsFiles {
                key_file: key_file.into(),
                key_id,
                team_id,
                topic,
            }),
            (None, None, None, None) => None,
            _ => anyhow::bail!(
                "APNs needs all of APNS_KEY_FILE, APNS_KEY_ID, APNS_TEAM_ID and APNS_TOPIC"
            ),
        };
        let allow_anonymous = match env_or("ALLOW_ANONYMOUS", "off").as_str() {
            "on" => true,
            "off" => false,
            other => anyhow::bail!("ALLOW_ANONYMOUS must be on or off, not {other:?}"),
        };
        let client_address = match env_or("CLIENT_ADDRESS", "peer").as_str() {
            "peer" => ClientAddress::Peer,
            "x-forwarded-for" => ClientAddress::ForwardedFor,
            other => anyhow::bail!("CLIENT_ADDRESS must be peer or x-forwarded-for, not {other:?}"),
        };
        let defaults = PerMinute::default();
        let per_minute = PerMinute {
            servers: rate("RATE_LIMIT_PER_MINUTE", defaults.servers)?,
            anonymous: rate("ANONYMOUS_RATE_LIMIT_PER_MINUTE", defaults.anonymous)?,
        };
        Ok(Self {
            bind_addr,
            fcm_service_account_file: optional("FCM_SERVICE_ACCOUNT_FILE").map(PathBuf::from),
            apns,
            keys_file: optional("GATEWAY_KEYS_FILE").map(PathBuf::from),
            allow_anonymous,
            client_address,
            per_minute,
        })
    }
}

fn bind_addr() -> anyhow::Result<SocketAddr> {
    env_or("BIND_ADDR", "0.0.0.0:8090")
        .parse()
        .context("BIND_ADDR is not a valid socket address")
}

/// `None` if the variable is unset or empty.
fn optional(name: &str) -> Option<String> {
    std::env::var(name)
        .ok()
        .filter(|value| !value.trim().is_empty())
}

fn env_or(name: &str, default: &str) -> String {
    optional(name).unwrap_or_else(|| default.to_owned())
}

fn rate(name: &str, default: NonZeroU32) -> anyhow::Result<NonZeroU32> {
    optional(name).map_or(Ok(default), |value| {
        value
            .parse()
            .with_context(|| format!("{name} is not a positive number"))
    })
}

fn read(path: &PathBuf, what: &str) -> anyhow::Result<String> {
    std::fs::read_to_string(path).with_context(|| format!("cannot read {what} {}", path.display()))
}

fn http_client() -> anyhow::Result<reqwest::Client> {
    push_gateway::install_crypto_provider();
    reqwest::Client::builder()
        .timeout(HTTP_TIMEOUT)
        .user_agent(concat!("schplitt-push-gateway/", env!("CARGO_PKG_VERSION")))
        .build()
        .context("cannot build the HTTP client")
}

fn main() -> anyhow::Result<()> {
    let args: Vec<String> = std::env::args().collect();
    if args.get(1).map(String::as_str) == Some("new-key") {
        let name = args
            .get(2)
            .context("usage: schplitt-push-gateway new-key <server name>")?;
        let (key, line) = new_key(name).map_err(anyhow::Error::msg)?;
        println!("Key for the server, as PUSH_GATEWAY_KEY (keep it secret):\n  {key}");
        println!("Line for the gateway's keys file (GATEWAY_KEYS_FILE):\n  {line}");
        return Ok(());
    }
    if args.get(1).map(String::as_str) == Some("healthcheck") {
        let bind_addr = bind_addr()?;
        return health_probe::check(bind_addr)
            .with_context(|| format!("the gateway on {bind_addr} is not healthy"));
    }
    // Both commands above are short, so only serving starts a runtime.
    tokio::runtime::Runtime::new()
        .context("cannot start the async runtime")?
        .block_on(serve())
}

async fn serve() -> anyhow::Result<()> {
    tracing_subscriber::fmt()
        // Colours only on a terminal, not in container logs.
        .with_ansi(std::io::stdout().is_terminal())
        .with_env_filter(
            EnvFilter::try_from_default_env().unwrap_or_else(|_| EnvFilter::new("info")),
        )
        .init();
    let config = Config::from_env()?;
    let http = http_client()?;

    let fcm = match &config.fcm_service_account_file {
        Some(path) => {
            let client = FcmClient::new(&read(path, "the FCM service account")?, http.clone())
                .context("cannot set up FCM")?;
            tracing::info!(
                project = client.project_id(),
                "sending to Android through FCM"
            );
            Some(client)
        }
        None => None,
    };
    let apns = match config.apns {
        Some(files) => {
            let apns_config = ApnsConfig {
                key_pem: read(&files.key_file, "the APNs key")?,
                key_id: files.key_id,
                team_id: files.team_id,
                topic: files.topic,
            };
            let client = ApnsClient::new(apns_config, http).context("cannot set up APNs")?;
            tracing::info!(topic = client.topic(), "sending to iOS through APNs");
            Some(client)
        }
        None => None,
    };
    anyhow::ensure!(
        fcm.is_some() || apns.is_some(),
        "nothing to deliver: set FCM_SERVICE_ACCOUNT_FILE or the APNS_* variables"
    );
    let keys = match &config.keys_file {
        Some(path) => ServerKeys::parse(&read(path, "the keys file")?)
            .with_context(|| format!("the keys file {}", path.display()))?,
        None => ServerKeys::default(),
    };
    anyhow::ensure!(
        config.allow_anonymous || !keys.is_empty(),
        "no server may send: add keys to GATEWAY_KEYS_FILE or set ALLOW_ANONYMOUS=on"
    );
    tracing::info!(
        servers = keys.len(),
        allow_anonymous = config.allow_anonymous,
        per_minute = config.per_minute.servers,
        anonymous_per_minute = config.per_minute.anonymous,
        client_address = ?config.client_address,
        "accepting notifications"
    );

    let limits = Arc::new(SenderLimits::new(config.per_minute));
    tokio::spawn(forget_idle_senders(limits.clone()));
    let app = router(GatewayState {
        dispatcher: Arc::new(PushDispatcher::new(fcm, apns)),
        keys: Arc::new(keys),
        allow_anonymous: config.allow_anonymous,
        limits,
        client_address: config.client_address,
    });
    let listener = tokio::net::TcpListener::bind(config.bind_addr)
        .await
        .with_context(|| format!("cannot bind {}", config.bind_addr))?;
    tracing::info!(addr = %config.bind_addr, "listening");
    axum::serve(
        listener,
        app.into_make_service_with_connect_info::<SocketAddr>(),
    )
    .with_graceful_shutdown(shutdown_signal())
    .await?;
    Ok(())
}

/// Runs for the whole life of the gateway.
async fn forget_idle_senders(limits: Arc<SenderLimits>) {
    let mut interval = tokio::time::interval(LIMIT_CLEANUP_INTERVAL);
    loop {
        interval.tick().await;
        limits.forget_idle();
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
