//! `PushSender` adapter: sends each message the way its device is reached,
//! FCM and APNs through the push gateway, UnifiedPush by Web Push
//! (ADR 0008).

use application::ports::{PushMessage, PushOutcome, PushSender};
use async_trait::async_trait;
use domain::Transport;

use super::gateway_client::GatewayClient;
use super::web_push_client::WebPushClient;

pub struct PushDispatcher {
    /// `None` without `PUSH_GATEWAY_URL`: FCM and APNs devices then get
    /// nothing.
    gateway: Option<GatewayClient>,
    web_push: WebPushClient,
}

impl PushDispatcher {
    #[must_use]
    pub fn new(gateway: Option<GatewayClient>, web_push: WebPushClient) -> Self {
        Self { gateway, web_push }
    }

    /// The transports this server delivers to.
    #[must_use]
    pub fn transports(&self) -> Vec<Transport> {
        [
            Transport::Fcm,
            Transport::Apns,
            Transport::ApnsSandbox,
            Transport::UnifiedPush,
        ]
        .into_iter()
        .filter(|transport| self.reaches(*transport))
        .collect()
    }
}

#[async_trait]
impl PushSender for PushDispatcher {
    fn reaches(&self, transport: Transport) -> bool {
        transport == Transport::UnifiedPush || self.gateway.is_some()
    }

    async fn send(&self, messages: &[PushMessage]) -> Vec<PushOutcome> {
        let (web_push, gateway): (Vec<_>, Vec<_>) = messages
            .iter()
            .enumerate()
            .partition(|(_, message)| message.address.transport() == Transport::UnifiedPush);
        let (web_push_indices, web_push): (Vec<usize>, Vec<&PushMessage>) =
            web_push.into_iter().unzip();
        let (gateway_indices, gateway): (Vec<usize>, Vec<&PushMessage>) =
            gateway.into_iter().unzip();
        let gateway_outcomes = async {
            match &self.gateway {
                Some(client) => client.send(&gateway).await,
                None => vec![PushOutcome::Failed; gateway.len()],
            }
        };
        let (web_push_outcomes, gateway_outcomes) =
            futures_util::future::join(self.web_push.send(&web_push), gateway_outcomes).await;
        let mut outcomes = vec![PushOutcome::Failed; messages.len()];
        for (index, outcome) in web_push_indices
            .into_iter()
            .zip(web_push_outcomes)
            .chain(gateway_indices.into_iter().zip(gateway_outcomes))
        {
            outcomes[index] = outcome;
        }
        outcomes
    }
}
