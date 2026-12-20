//! `IdentityProvider` adapter: the web app's sign-in at an OIDC provider,
//! with the server as confidential client (authorization code flow with
//! PKCE, ADR 0002). The protocol itself is `openidconnect`'s.

use std::fmt;
use std::str::FromStr;
use std::sync::Arc;
use std::time::{Duration, Instant};

use application::ports::{
    AuthError, AuthorizationParameters, AuthorizationRequest, IdentityProvider, LoginError,
    PendingLogin, ProviderLogin, ProviderLogout, VerifiedIdentity,
};
use async_trait::async_trait;
use chrono::Utc;
use openidconnect::core::{
    CoreAuthenticationFlow, CoreClient, CoreErrorResponseType, CoreIdToken, CoreIdTokenClaims,
    CoreJwsSigningAlgorithm,
};
use openidconnect::{
    AuthorizationCode, ClaimsVerificationError, ClientId, ClientSecret, CsrfToken, EndSessionUrl,
    EndpointMaybeSet, EndpointNotSet, EndpointSet, IssuerUrl, LogoutRequest, Nonce,
    PkceCodeChallenge, PkceCodeVerifier, PostLogoutRedirectUrl, ProviderMetadataWithLogout,
    RedirectUrl, RequestTokenError, Scope, SignatureVerificationError, TokenResponse,
};
use tokio::sync::RwLock;

use jsonwebtoken::Validation;

use super::OidcSetupError;
use super::http_client::OidcHttpClient;
use super::logout_token::{LogoutClaims, logout_validation};
use super::signing_key_cache::SigningKeyCache;
use super::token_claims::{IdentityClaims, LEEWAY_SECONDS, decode_verified};

/// Endpoints and signing keys are discovered again after this long, so a
/// changed discovery document (new host name, provider upgrade) is picked
/// up without a restart and a key the provider withdrew stops counting, as
/// for access tokens (`SigningKeyCache`).
const DISCOVERY_MAX_AGE: Duration = Duration::from_mins(10);

#[derive(Clone, PartialEq, Eq)]
pub struct WebClientConfig {
    /// Must equal the ID tokens' `iss` exactly.
    pub issuer: String,
    /// The web app's client at the provider, e.g. `schplitt-web`.
    pub client_id: String,
    pub client_secret: String,
    /// The callback route as an absolute URL; registered at the provider.
    pub redirect_uri: String,
    /// Where the provider sends the browser after signing out; registered
    /// at the provider.
    pub post_logout_redirect_uri: String,
}

impl fmt::Debug for WebClientConfig {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.debug_struct("WebClientConfig")
            .field("issuer", &self.issuer)
            .field("client_id", &self.client_id)
            .field("redirect_uri", &self.redirect_uri)
            .field("post_logout_redirect_uri", &self.post_logout_redirect_uri)
            .finish_non_exhaustive()
    }
}

/// A client built from the discovery document: authorization endpoint
/// set, token endpoint possibly missing.
type WebClient = CoreClient<
    EndpointSet,
    EndpointNotSet,
    EndpointNotSet,
    EndpointNotSet,
    EndpointMaybeSet,
    EndpointMaybeSet,
>;

/// What discovery yields: the client with the provider's endpoints and
/// signing keys, and where to sign out.
struct Discovered {
    client: WebClient,
    end_session: Option<EndSessionUrl>,
}

pub struct OidcIdentityProvider {
    issuer: IssuerUrl,
    client_id: ClientId,
    client_secret: ClientSecret,
    redirect_uri: RedirectUrl,
    post_logout_redirect_uri: PostLogoutRedirectUrl,
    http: OidcHttpClient,
    /// Discovered on first use, with the time of discovery.
    discovered: RwLock<Option<(Instant, Arc<Discovered>)>>,
    /// Visible to the test module, which shortens it.
    pub(super) discovery_max_age: Duration,
    /// Logout tokens are plain JWTs, which `openidconnect` does not know;
    /// they are checked like access tokens (ADR 0002).
    logout_keys: SigningKeyCache,
    logout_validation: Validation,
}

impl OidcIdentityProvider {
    /// Nothing is fetched yet; that happens on the first sign-in.
    ///
    /// # Errors
    ///
    /// [`OidcSetupError::InvalidIssuer`] unless the issuer is an absolute
    /// http(s) URL, [`OidcSetupError::InvalidUrl`] if a redirect URI is no
    /// URL, [`OidcSetupError::Http`] if the client cannot be built.
    pub fn new(config: WebClientConfig) -> Result<Self, OidcSetupError> {
        super::check_issuer(&config.issuer)?;
        let invalid_url = |url: &str| OidcSetupError::InvalidUrl(url.to_owned());
        let logout_validation = logout_validation(&config.issuer, &config.client_id);
        Ok(Self {
            issuer: IssuerUrl::new(config.issuer.clone())
                .map_err(|_| OidcSetupError::InvalidIssuer(config.issuer.clone()))?,
            client_id: ClientId::new(config.client_id),
            client_secret: ClientSecret::new(config.client_secret),
            redirect_uri: RedirectUrl::new(config.redirect_uri.clone())
                .map_err(|_| invalid_url(&config.redirect_uri))?,
            post_logout_redirect_uri: PostLogoutRedirectUrl::new(
                config.post_logout_redirect_uri.clone(),
            )
            .map_err(|_| invalid_url(&config.post_logout_redirect_uri))?,
            http: OidcHttpClient::new()?,
            discovered: RwLock::default(),
            discovery_max_age: DISCOVERY_MAX_AGE,
            logout_validation,
            logout_keys: SigningKeyCache::new(config.issuer)?,
        })
    }

    /// The cached discovery, renewed when it is older than
    /// `discovery_max_age` or when `refresh` asks for it. If renewing fails,
    /// the old one is used, unless `refresh` asked for a new one.
    async fn discovered(&self, refresh: bool) -> Result<Arc<Discovered>, LoginError> {
        if !refresh
            && let Some((discovered_at, discovered)) = &*self.discovered.read().await
            && discovered_at.elapsed() < self.discovery_max_age
        {
            return Ok(discovered.clone());
        }
        match self.discover().await {
            Ok(fresh) => {
                let fresh = Arc::new(fresh);
                *self.discovered.write().await = Some((Instant::now(), fresh.clone()));
                Ok(fresh)
            }
            Err(error) if refresh => Err(error),
            // An old discovery beats failing every sign-in while it is down.
            Err(error) => match &*self.discovered.read().await {
                Some((_, stale)) => {
                    tracing::warn!(%error, "cannot rediscover the identity provider");
                    Ok(stale.clone())
                }
                None => Err(error),
            },
        }
    }

    /// Fetches the discovery document, which must name our issuer, and the
    /// signing keys.
    async fn discover(&self) -> Result<Discovered, LoginError> {
        let metadata = ProviderMetadataWithLogout::discover_async(self.issuer.clone(), &self.http)
            .await
            .map_err(|error| LoginError::ProviderUnavailable(with_causes(&error)))?;
        let end_session = metadata.additional_metadata().end_session_endpoint.clone();
        let client = CoreClient::from_provider_metadata(
            metadata,
            self.client_id.clone(),
            Some(self.client_secret.clone()),
        )
        .set_redirect_uri(self.redirect_uri.clone());
        Ok(Discovered {
            client,
            end_session,
        })
    }

    /// Exchanges the code at the token endpoint. The client authenticates
    /// with HTTP Basic, which every provider must support.
    async fn exchange(
        &self,
        discovered: &Discovered,
        code: &str,
        pending: &PendingLogin,
    ) -> Result<CoreIdToken, LoginError> {
        let response = discovered
            .client
            .exchange_code(AuthorizationCode::new(code.to_owned()))
            .map_err(|_| {
                LoginError::ProviderUnavailable(
                    "discovery document names no token endpoint".to_owned(),
                )
            })?
            .set_pkce_verifier(PkceCodeVerifier::new(pending.code_verifier.clone()))
            .request_async(&self.http)
            .await
            .map_err(|error| match error {
                RequestTokenError::ServerResponse(response) => {
                    let reason = response.error();
                    // A used-up code is the user's bad luck; refused
                    // credentials are the operator's to fix and would
                    // otherwise fail every sign-in.
                    if matches!(
                        reason,
                        CoreErrorResponseType::InvalidClient
                            | CoreErrorResponseType::UnauthorizedClient
                    ) {
                        tracing::error!(
                            %reason,
                            "the identity provider refuses the web client; check OIDC_WEB_CLIENT_ID and OIDC_WEB_CLIENT_SECRET"
                        );
                    }
                    LoginError::Rejected(format!("token endpoint: {reason}"))
                }
                other => LoginError::ProviderUnavailable(with_causes(&other)),
            })?;
        response.id_token().cloned().ok_or_else(|| {
            tracing::error!(
                "the token response has no ID token; allow the openid scope for the web client"
            );
            LoginError::Rejected("token response without an ID token".to_owned())
        })
    }

    /// Checks signature (asymmetric algorithms only, ADR 0002), issuer, audience, `azp`,
    /// expiry and nonce. If the key is unknown, the provider may have
    /// rotated its keys: they are fetched again once.
    async fn verify(
        &self,
        discovered: Arc<Discovered>,
        id_token: &CoreIdToken,
        nonce: &str,
    ) -> Result<CoreIdTokenClaims, LoginError> {
        let nonce = Nonce::new(nonce.to_owned());
        let verify = |discovered: &Discovered| {
            let verifier = discovered
                .client
                .id_token_verifier()
                // Asymmetric algorithms only, as for access tokens (ADR 0002).
                .set_allowed_algs([
                    CoreJwsSigningAlgorithm::RsaSsaPkcs1V15Sha256,
                    CoreJwsSigningAlgorithm::RsaSsaPkcs1V15Sha384,
                    CoreJwsSigningAlgorithm::RsaSsaPkcs1V15Sha512,
                    CoreJwsSigningAlgorithm::EcdsaP256Sha256,
                    CoreJwsSigningAlgorithm::EcdsaP384Sha384,
                    CoreJwsSigningAlgorithm::EdDsa,
                ])
                // Some providers add audiences of their own (Zitadel: the
                // project); `azp` below then has to name us.
                .set_other_audience_verifier_fn(|_| true)
                // Tolerates a server clock running ahead of the provider's.
                .set_time_fn(|| Utc::now() - Duration::from_secs(LEEWAY_SECONDS));
            id_token.claims(&verifier, &nonce).cloned()
        };
        let result = match verify(&discovered) {
            Err(ClaimsVerificationError::SignatureVerification(
                SignatureVerificationError::NoMatchingKey,
            )) => verify(&*self.discovered(true).await?),
            result => result,
        };
        let claims = result.map_err(|error| {
            let reason = match error {
                ClaimsVerificationError::SignatureVerification(source) => {
                    format!("signature: {source}")
                }
                other => other.to_string(),
            };
            LoginError::Rejected(format!("ID token: {reason}"))
        })?;
        // OIDC Core 3.1.3.7, steps 4 and 5, which `openidconnect` leaves to
        // its users: with several audiences `azp` is required, and if it is
        // present, it names this client.
        let issued_to_us = match claims.authorized_party() {
            Some(azp) => *azp == self.client_id,
            None => claims.audiences().len() == 1,
        };
        if !issued_to_us {
            return Err(LoginError::Rejected(
                "ID token: issued to another client".to_owned(),
            ));
        }
        Ok(claims)
    }
}

/// The error with its causes, for logs: `openidconnect` leaves them out of
/// its messages ("Request failed").
fn with_causes(error: &dyn std::error::Error) -> String {
    let mut message = error.to_string();
    let mut cause = error.source();
    while let Some(next) = cause {
        message = format!("{message}: {next}");
        cause = next.source();
    }
    message
}

/// The caller's identity, by the same rules as for access tokens.
fn identity(claims: &CoreIdTokenClaims) -> Result<VerifiedIdentity, LoginError> {
    IdentityClaims {
        issuer: claims.issuer().as_str().to_owned(),
        subject: claims.subject().as_str().to_owned(),
        email: claims.email().map(|email| email.as_str().to_owned()),
        email_verified: claims.email_verified() == Some(true),
        name: claims
            .name()
            .and_then(|name| name.get(None))
            .map(|name| name.as_str().to_owned()),
        preferred_username: claims
            .preferred_username()
            .map(|name| name.as_str().to_owned()),
        locale: claims.locale().map(|locale| locale.as_str().to_owned()),
        auth_time: claims
            .auth_time()
            .and_then(|time| u64::try_from(time.timestamp()).ok()),
    }
    .into_identity()
    .map_err(|error| LoginError::Rejected(format!("ID token: {error}")))
}

#[async_trait]
impl IdentityProvider for OidcIdentityProvider {
    async fn authorization_request(
        &self,
        extra: Option<&AuthorizationParameters>,
    ) -> Result<AuthorizationRequest, LoginError> {
        let discovered = self.discovered(false).await?;
        let (code_challenge, code_verifier) = PkceCodeChallenge::new_random_sha256();
        let mut request = discovered
            .client
            .authorize_url(
                CoreAuthenticationFlow::AuthorizationCode,
                CsrfToken::new_random,
                Nonce::new_random,
            )
            // `openid` is always requested; these fill in name and address.
            .add_scope(Scope::new("profile".to_owned()))
            .add_scope(Scope::new("email".to_owned()))
            .set_pkce_challenge(code_challenge);
        for (name, value) in extra.map_or_default(AuthorizationParameters::pairs) {
            request = request.add_extra_param(name.as_str(), value.as_str());
        }
        let (url, state, nonce) = request.url();
        Ok(AuthorizationRequest {
            url: url.into(),
            pending: PendingLogin {
                state: state.into_secret(),
                nonce: nonce.secret().clone(),
                code_verifier: code_verifier.into_secret(),
            },
        })
    }

    async fn redeem(
        &self,
        code: &str,
        pending: &PendingLogin,
    ) -> Result<ProviderLogin, LoginError> {
        let discovered = self.discovered(false).await?;
        let id_token = self.exchange(&discovered, code, pending).await?;
        let claims = self.verify(discovered, &id_token, &pending.nonce).await?;
        Ok(ProviderLogin {
            identity: identity(&claims)?,
            id_token: id_token.to_string(),
        })
    }

    async fn logout_url(&self, id_token_hint: &str) -> Result<Option<String>, LoginError> {
        let Some(end_session) = self.discovered(false).await?.end_session.clone() else {
            return Ok(None);
        };
        // OIDC RP-Initiated Logout 1.0: with the hint, the provider signs
        // out without asking again.
        let mut request = LogoutRequest::from(end_session)
            .set_client_id(self.client_id.clone())
            .set_post_logout_redirect_uri(self.post_logout_redirect_uri.clone());
        if let Ok(hint) = CoreIdToken::from_str(id_token_hint) {
            request = request.set_id_token_hint(&hint);
        } else {
            tracing::warn!("the stored ID token is no JWT; signing out without hint");
        }
        Ok(Some(request.http_get_url().into()))
    }

    async fn verify_logout_token(&self, token: &str) -> Result<ProviderLogout, LoginError> {
        let claims: LogoutClaims =
            decode_verified(token, &self.logout_keys, &self.logout_validation)
                .await
                .map_err(|error| match error {
                    AuthError::ProviderUnavailable(reason) => {
                        LoginError::ProviderUnavailable(reason)
                    }
                    AuthError::InvalidToken(reason) => {
                        LoginError::Rejected(format!("logout token: {reason}"))
                    }
                })?;
        claims
            .into_logout()
            .map_err(|reason| LoginError::Rejected(format!("logout token: {reason}")))
    }
}

#[cfg(test)]
mod tests;
