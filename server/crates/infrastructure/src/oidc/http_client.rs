//! Lets `openidconnect` send its requests through our reqwest version; its
//! own reqwest support is tied to an older one.

use std::future::Future;
use std::pin::Pin;

use openidconnect::{AsyncHttpClient, HttpRequest, HttpResponse};

use super::discovery::http_client;

pub(super) struct OidcHttpClient(reqwest::Client);

impl OidcHttpClient {
    /// The same client as for the apps' tokens: no redirects, a timeout.
    pub(super) fn new() -> Result<Self, reqwest::Error> {
        http_client().map(Self)
    }
}

impl<'c> AsyncHttpClient<'c> for OidcHttpClient {
    type Error = reqwest::Error;
    type Future = Pin<Box<dyn Future<Output = Result<HttpResponse, Self::Error>> + Send + 'c>>;

    fn call(&'c self, request: HttpRequest) -> Self::Future {
        Box::pin(async move {
            let response = self.0.execute(request.try_into()?).await?;
            let status = response.status();
            let headers = response.headers().clone();
            let mut converted = HttpResponse::new(response.bytes().await?.to_vec());
            *converted.status_mut() = status;
            *converted.headers_mut() = headers;
            Ok(converted)
        })
    }
}
