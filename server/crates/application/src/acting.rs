//! Which agent, if any, the current request acts through (ADR 0012), so
//! the activity log can say so.
//!
//! The MCP endpoint calls the same handlers and use cases as the REST
//! API. Instead of threading the agent through all of them, it runs the
//! call inside [`through`]; repositories that write read it with
//! [`current`] and hand it to the database within their transaction.

use std::future::Future;

use domain::ActingAgent;

tokio::task_local! {
    static AGENT: ActingAgent;
}

/// Runs `work` as done through `agent`.
pub async fn through<F: Future>(agent: ActingAgent, work: F) -> F::Output {
    AGENT.scope(agent, work).await
}

/// The agent the running work goes through; `None` outside [`through`].
#[must_use]
pub fn current() -> Option<ActingAgent> {
    AGENT.try_with(Clone::clone).ok()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn is_set_only_within_through() {
        assert_eq!(current(), None);
        let inside = through(ActingAgent::Key, async { current() }).await;
        assert_eq!(inside, Some(ActingAgent::Key));
        assert_eq!(current(), None);
    }
}
