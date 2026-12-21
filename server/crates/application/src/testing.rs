//! In-memory adapters of the ports, for tests of the use cases and of the
//! HTTP layer. Only built for tests and with the `testing` feature.

pub mod fixed_thumbnail_maker;
pub mod in_memory_activities;
pub mod in_memory_agents;
pub mod in_memory_change_feed;
pub mod in_memory_credentials;
pub mod in_memory_device_repository;
pub mod in_memory_group_repository;
pub mod in_memory_linked_accounts;
pub mod in_memory_payees;
pub mod in_memory_pending_accounts;
pub mod in_memory_processed_mutations;
pub mod in_memory_profiles;
pub mod in_memory_receipt_storage;
pub mod in_memory_reference_rates;
pub mod receipt_files;
pub mod recording_account_mailer;
pub mod recording_provider_accounts;
pub mod recording_push_sender;
pub mod trip;
pub mod users;

pub use fixed_thumbnail_maker::FixedThumbnailMaker;
pub use in_memory_activities::InMemoryActivities;
pub use in_memory_agents::{FakeAgentClientRegistry, FixedAgentDirectory, InMemoryAgents};
pub use in_memory_change_feed::InMemoryChangeFeed;
pub use in_memory_credentials::InMemoryCredentials;
pub use in_memory_device_repository::InMemoryDeviceRepository;
pub use in_memory_group_repository::InMemoryGroupRepository;
pub use in_memory_group_repository::category_repository::{GROCERIES, OTHER};
pub use in_memory_group_repository::invite_repository::NOW;
pub use in_memory_group_repository::sync_repository::CURSOR;
pub use in_memory_linked_accounts::InMemoryLinkedAccounts;
pub use in_memory_payees::InMemoryPayees;
pub use in_memory_pending_accounts::InMemoryPendingAccounts;
pub use in_memory_processed_mutations::InMemoryProcessedMutations;
pub use in_memory_profiles::InMemoryProfiles;
pub use in_memory_receipt_storage::InMemoryReceiptStorage;
pub use in_memory_reference_rates::{InMemoryReferenceRates, friday, friday_rates};
pub use receipt_files::{jpeg, receipt_id};
pub use recording_account_mailer::{AccountMail, RecordingAccountMailer};
pub use recording_provider_accounts::RecordingProviderAccounts;
pub use recording_push_sender::RecordingPushSender;
pub use trip::Trip;
pub use users::user;

/// The host's categories for tests: "Groceries" and "Other", also in
/// German.
///
/// # Panics
///
/// Never; the names are valid.
#[must_use]
pub fn category_templates() -> domain::CategoryTemplates {
    let template = |key: &str, de: &str, en: &str| domain::CategoryTemplate {
        key: key.to_owned(),
        icon: domain::CategoryIcon::parse("tag").ok(),
        names: vec![
            ("de".to_owned(), domain::CategoryName::parse(de).unwrap()),
            ("en".to_owned(), domain::CategoryName::parse(en).unwrap()),
        ],
    };
    domain::CategoryTemplates::new(vec![
        template("groceries", "Lebensmittel", "Groceries"),
        template("other", "Sonstiges", "Other"),
    ])
    .unwrap()
}
