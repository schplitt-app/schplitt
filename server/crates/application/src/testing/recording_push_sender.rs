//! `PushSender` that records what it was asked to send and answers with
//! outcomes the test chose per token.

use std::collections::HashMap;
use std::sync::Mutex;

use async_trait::async_trait;
use domain::Transport;

use crate::ports::{PushMessage, PushOutcome, PushSender};

pub struct RecordingPushSender {
    transports: Vec<Transport>,
    outcomes: Mutex<HashMap<String, PushOutcome>>,
    sent: Mutex<Vec<PushMessage>>,
}

impl RecordingPushSender {
    /// Reaches the transports; every message to them is sent.
    #[must_use]
    pub fn reaching(transports: &[Transport]) -> Self {
        Self {
            transports: transports.to_vec(),
            outcomes: Mutex::default(),
            sent: Mutex::default(),
        }
    }

    /// Messages to the token get this outcome from now on.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    pub fn answer(&self, token: &str, outcome: PushOutcome) {
        self.outcomes
            .lock()
            .unwrap()
            .insert(token.to_owned(), outcome);
    }

    /// Every message asked for so far, in order.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    #[must_use]
    pub fn sent(&self) -> Vec<PushMessage> {
        self.sent.lock().unwrap().clone()
    }
}

#[async_trait]
impl PushSender for RecordingPushSender {
    fn reaches(&self, transport: Transport) -> bool {
        self.transports.contains(&transport)
    }

    async fn send(&self, messages: &[PushMessage]) -> Vec<PushOutcome> {
        self.sent.lock().unwrap().extend_from_slice(messages);
        let outcomes = self.outcomes.lock().unwrap();
        messages
            .iter()
            .map(|message| {
                outcomes
                    .get(message.address.token())
                    .copied()
                    .unwrap_or(PushOutcome::Sent)
            })
            .collect()
    }
}
