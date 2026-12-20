//! Shared state of all handlers.

use std::sync::Arc;

use application::policies::AccountApproval;
use application::ports::{
    AgentClientDirectory, AgentRepository, BalanceRepository, CategoryRepository, DeviceRepository,
    ExpenseRepository, GroupRepository, InviteRepository, MutedGroupRepository, PaymentRepository,
    ProcessedMutationRepository, ReceiptRepository, ReceiptStorage, ReferenceRateRepository,
    ReminderRepository, SessionLifetime, SyncRepository, ThumbnailMaker, TokenVerifier,
};
use application::use_cases::{
    AcceptInvite, AddCategory, AddExpense, AddPayment, AddPlaceholder, AddReceipt, ApplyMutation,
    ApproveAccount, AuthenticateSession, AuthorizeAgentApp, CheckAgentAccess, CreateAgentKey,
    CreateGroup, CreateInvite, DecideAgentApp, DeleteAccount, DeleteCategory, DeleteDevice,
    DeleteExpense, DeleteGroup, DeletePayment, DeleteReceipt, EndProviderSession,
    FinishAccountAction, FinishLogin, GetAgentAccess, GetBalances, GetDevice, GetExchangeRate,
    GetExpense, GetGroup, GetGroupNotifications, GetPayeeDetails, GetPayment, GetReceipt,
    GetStatistics, IdentifyAgentKey, IdentifyUser, Limits, LinkedAccounts, ListActivities,
    ListAgentApps, ListAgentKeys, ListCategories, ListCredentials, ListEntries, ListExpenses,
    ListGroups, ListInvites, ListPayments, ListPendingAccounts, ListReceipts, ListReminders,
    Logout, PreviewInvite, PullChanges, RegisterDevice, RejectAccount, RemindToPay, RemoveAgentApp,
    RemoveMember, RenameCategory, RestoreCategory, RevokeAgentKey, RevokeInvite, SetAgentAccess,
    StartLogin, UpdateDeviceNotifications, UpdateExpense, UpdateGroup, UpdateGroupNotifications,
    UpdateMember, UpdatePayeeDetails, UpdatePayment, UpdateProfile,
};

use domain::TrustedAgentCallbacks;

use crate::rate_limiter::RateLimiter;
use crate::rate_limiter::UserRateLimiter;
use crate::routes::asset_links::AndroidApp;
use crate::routes::auth_config::AppSignInConfig;
use crate::routes::legal_links::LegalLinks;
use crate::routes::mcp::AgentEndpoint;
use crate::routes::push_config::PushConfig;
use crate::web_config::WebConfig;

/// Use cases and ports the handlers need; built by the `server` binary.
#[derive(Clone)]
pub struct AppState {
    pub web: WebConfig,
    pub verifier: Arc<dyn TokenVerifier>,
    /// Where the app signs in (`GET /auth-config`).
    pub app_sign_in: AppSignInConfig,
    /// The app that may open this server's invite links (App Links);
    /// `None` vouches for no app.
    pub android_app: Option<AndroidApp>,
    /// The operator's privacy policy and legal notice (`GET /legal-links`).
    pub legal_links: LegalLinks,
    pub identify_user: Arc<IdentifyUser>,
    pub update_profile: Arc<UpdateProfile>,
    /// Where users want to be paid back (ADR 0011).
    pub get_payee_details: Arc<GetPayeeDetails>,
    pub update_payee_details: Arc<UpdatePayeeDetails>,
    pub delete_account: Arc<DeleteAccount>,
    /// Whether new accounts wait for approval, and who the admins are
    /// (ADR 0004).
    pub account_approval: AccountApproval,
    pub account_review: AccountReviewUseCases,
    pub start_login: Arc<StartLogin>,
    pub list_credentials: Arc<ListCredentials>,
    pub linked_accounts: Arc<LinkedAccounts>,
    pub finish_login: Arc<FinishLogin>,
    pub finish_account_action: Arc<FinishAccountAction>,
    pub authenticate_session: Arc<AuthenticateSession>,
    pub logout: Arc<Logout>,
    /// The provider's back-channel logout.
    pub end_provider_session: Arc<EndProviderSession>,
    /// The session cookie lives as long as a session can.
    pub session_lifetime: SessionLifetime,
    pub groups: GroupUseCases,
    pub invites: InviteUseCases,
    pub categories: CategoryUseCases,
    pub expenses: ExpenseUseCases,
    pub payments: PaymentUseCases,
    pub entries: Arc<ListEntries>,
    pub activities: Arc<ListActivities>,
    pub receipts: ReceiptUseCases,
    pub balances: Arc<GetBalances>,
    pub statistics: Arc<GetStatistics>,
    pub exchange_rate: Arc<GetExchangeRate>,
    pub sync: SyncUseCases,
    pub devices: DeviceUseCases,
    pub group_notifications: GroupNotificationUseCases,
    pub reminders: ReminderUseCases,
    pub push: PushConfig,
    /// The MCP endpoint for AI agents (ADR 0012); `None` with `MCP=off`.
    pub agent_endpoint: Option<AgentEndpoint>,
    /// What users let their AI agents do (ADR 0012).
    pub agents: AgentUseCases,
    pub agent_write_limiter: Arc<UserRateLimiter>,
    /// Shared by previewing and accepting invites.
    pub invite_rate_limiter: Arc<RateLimiter>,
}

/// The use cases with which admins review accounts waiting for approval.
#[derive(Clone)]
pub struct AccountReviewUseCases {
    pub list: Arc<ListPendingAccounts>,
    pub approve: Arc<ApproveAccount>,
    pub reject: Arc<RejectAccount>,
}

/// The use cases for groups and their members.
#[derive(Clone)]
pub struct GroupUseCases {
    pub create: Arc<CreateGroup>,
    pub list: Arc<ListGroups>,
    pub get: Arc<GetGroup>,
    pub update: Arc<UpdateGroup>,
    pub delete: Arc<DeleteGroup>,
    pub add_placeholder: Arc<AddPlaceholder>,
    pub update_member: Arc<UpdateMember>,
    pub remove_member: Arc<RemoveMember>,
}

impl GroupUseCases {
    #[must_use]
    pub fn new(groups: &Arc<dyn GroupRepository>, limits: Limits) -> Self {
        Self {
            create: Arc::new(CreateGroup::new(groups.clone(), limits)),
            list: Arc::new(ListGroups::new(groups.clone())),
            get: Arc::new(GetGroup::new(groups.clone())),
            update: Arc::new(UpdateGroup::new(groups.clone())),
            delete: Arc::new(DeleteGroup::new(groups.clone())),
            add_placeholder: Arc::new(AddPlaceholder::new(groups.clone())),
            update_member: Arc::new(UpdateMember::new(groups.clone())),
            remove_member: Arc::new(RemoveMember::new(groups.clone())),
        }
    }
}

/// The use cases for invites.
#[derive(Clone)]
pub struct InviteUseCases {
    pub create: Arc<CreateInvite>,
    pub list: Arc<ListInvites>,
    pub revoke: Arc<RevokeInvite>,
    pub preview: Arc<PreviewInvite>,
    pub accept: Arc<AcceptInvite>,
}

impl InviteUseCases {
    #[must_use]
    pub fn new(
        groups: &Arc<dyn GroupRepository>,
        invites: &Arc<dyn InviteRepository>,
        limits: Limits,
    ) -> Self {
        Self {
            create: Arc::new(CreateInvite::new(groups.clone(), invites.clone())),
            list: Arc::new(ListInvites::new(groups.clone(), invites.clone())),
            revoke: Arc::new(RevokeInvite::new(groups.clone(), invites.clone())),
            preview: Arc::new(PreviewInvite::new(groups.clone(), invites.clone())),
            accept: Arc::new(AcceptInvite::new(groups.clone(), invites.clone(), limits)),
        }
    }
}

/// The use cases for categories.
#[derive(Clone)]
pub struct CategoryUseCases {
    pub list: Arc<ListCategories>,
    pub add: Arc<AddCategory>,
    pub rename: Arc<RenameCategory>,
    pub delete: Arc<DeleteCategory>,
    pub restore: Arc<RestoreCategory>,
}

impl CategoryUseCases {
    #[must_use]
    pub fn new(
        groups: &Arc<dyn GroupRepository>,
        categories: &Arc<dyn CategoryRepository>,
    ) -> Self {
        Self {
            list: Arc::new(ListCategories::new(groups.clone(), categories.clone())),
            add: Arc::new(AddCategory::new(groups.clone(), categories.clone())),
            rename: Arc::new(RenameCategory::new(groups.clone(), categories.clone())),
            delete: Arc::new(DeleteCategory::new(groups.clone(), categories.clone())),
            restore: Arc::new(RestoreCategory::new(groups.clone(), categories.clone())),
        }
    }
}

/// The use cases for expenses.
#[derive(Clone)]
pub struct ExpenseUseCases {
    pub list: Arc<ListExpenses>,
    pub get: Arc<GetExpense>,
    pub add: Arc<AddExpense>,
    pub update: Arc<UpdateExpense>,
    pub delete: Arc<DeleteExpense>,
}

impl ExpenseUseCases {
    #[must_use]
    pub fn new(
        groups: &Arc<dyn GroupRepository>,
        expenses: &Arc<dyn ExpenseRepository>,
        rates: &Arc<dyn ReferenceRateRepository>,
    ) -> Self {
        Self {
            list: Arc::new(ListExpenses::new(groups.clone(), expenses.clone())),
            get: Arc::new(GetExpense::new(groups.clone(), expenses.clone())),
            add: Arc::new(AddExpense::new(
                groups.clone(),
                expenses.clone(),
                rates.clone(),
            )),
            update: Arc::new(UpdateExpense::new(
                groups.clone(),
                expenses.clone(),
                rates.clone(),
            )),
            delete: Arc::new(DeleteExpense::new(groups.clone(), expenses.clone())),
        }
    }
}

/// The use cases for payments.
#[derive(Clone)]
pub struct PaymentUseCases {
    pub list: Arc<ListPayments>,
    pub get: Arc<GetPayment>,
    pub add: Arc<AddPayment>,
    pub update: Arc<UpdatePayment>,
    pub delete: Arc<DeletePayment>,
}

impl PaymentUseCases {
    #[must_use]
    pub fn new(
        groups: &Arc<dyn GroupRepository>,
        payments: &Arc<dyn PaymentRepository>,
        rates: &Arc<dyn ReferenceRateRepository>,
    ) -> Self {
        Self {
            list: Arc::new(ListPayments::new(groups.clone(), payments.clone())),
            get: Arc::new(GetPayment::new(groups.clone(), payments.clone())),
            add: Arc::new(AddPayment::new(
                groups.clone(),
                payments.clone(),
                rates.clone(),
            )),
            update: Arc::new(UpdatePayment::new(
                groups.clone(),
                payments.clone(),
                rates.clone(),
            )),
            delete: Arc::new(DeletePayment::new(groups.clone(), payments.clone())),
        }
    }
}

/// The use cases of offline sync (ADR 0007).
#[derive(Clone)]
pub struct SyncUseCases {
    pub pull: Arc<PullChanges>,
    pub apply: Arc<ApplyMutation>,
}

/// The ports offline sync reads and writes.
pub struct SyncPorts {
    pub sync: Arc<dyn SyncRepository>,
    pub processed: Arc<dyn ProcessedMutationRepository>,
    pub groups: Arc<dyn GroupRepository>,
    pub categories: Arc<dyn CategoryRepository>,
    pub expenses: Arc<dyn ExpenseRepository>,
    pub payments: Arc<dyn PaymentRepository>,
    pub receipts: Arc<dyn ReceiptRepository>,
    pub rates: Arc<dyn ReferenceRateRepository>,
}

impl SyncUseCases {
    #[must_use]
    pub fn new(ports: SyncPorts) -> Self {
        Self {
            pull: Arc::new(PullChanges::new(ports.groups.clone(), ports.sync)),
            apply: Arc::new(ApplyMutation::new(
                ports.groups,
                ports.categories,
                ports.expenses,
                ports.payments,
                ports.receipts,
                ports.rates,
                ports.processed,
            )),
        }
    }
}

/// The use cases for receipts (ADR 0006).
#[derive(Clone)]
pub struct ReceiptUseCases {
    pub list: Arc<ListReceipts>,
    pub add: Arc<AddReceipt>,
    pub get: Arc<GetReceipt>,
    pub delete: Arc<DeleteReceipt>,
}

impl ReceiptUseCases {
    /// `max_bytes` is the largest receipt the server takes,
    /// `uploads_per_hour` how many a user may add within an hour (`None`:
    /// any number).
    #[must_use]
    pub fn new(
        groups: &Arc<dyn GroupRepository>,
        expenses: &Arc<dyn ExpenseRepository>,
        receipts: &Arc<dyn ReceiptRepository>,
        storage: &Arc<dyn ReceiptStorage>,
        max_bytes: u64,
        uploads_per_hour: Option<usize>,
        thumbnails: Arc<dyn ThumbnailMaker>,
    ) -> Self {
        Self {
            list: Arc::new(ListReceipts::new(
                groups.clone(),
                expenses.clone(),
                receipts.clone(),
            )),
            add: Arc::new(
                AddReceipt::new(
                    groups.clone(),
                    expenses.clone(),
                    receipts.clone(),
                    storage.clone(),
                    max_bytes,
                )
                .with_uploads_per_hour(uploads_per_hour)
                .with_thumbnails(thumbnails),
            ),
            get: Arc::new(GetReceipt::new(
                groups.clone(),
                expenses.clone(),
                receipts.clone(),
                storage.clone(),
            )),
            delete: Arc::new(DeleteReceipt::new(
                groups.clone(),
                expenses.clone(),
                receipts.clone(),
            )),
        }
    }
}

/// The use cases for the user's devices.
#[derive(Clone)]
pub struct DeviceUseCases {
    pub register: Arc<RegisterDevice>,
    pub get: Arc<GetDevice>,
    pub update_notifications: Arc<UpdateDeviceNotifications>,
    pub delete: Arc<DeleteDevice>,
}

impl DeviceUseCases {
    #[must_use]
    pub fn new(devices: &Arc<dyn DeviceRepository>) -> Self {
        Self {
            register: Arc::new(RegisterDevice::new(devices.clone())),
            get: Arc::new(GetDevice::new(devices.clone())),
            update_notifications: Arc::new(UpdateDeviceNotifications::new(devices.clone())),
            delete: Arc::new(DeleteDevice::new(devices.clone())),
        }
    }
}

/// The use cases for muting groups.
#[derive(Clone)]
pub struct GroupNotificationUseCases {
    pub get: Arc<GetGroupNotifications>,
    pub update: Arc<UpdateGroupNotifications>,
}

impl GroupNotificationUseCases {
    #[must_use]
    pub fn new(groups: &Arc<dyn GroupRepository>, muted: &Arc<dyn MutedGroupRepository>) -> Self {
        Self {
            get: Arc::new(GetGroupNotifications::new(groups.clone(), muted.clone())),
            update: Arc::new(UpdateGroupNotifications::new(groups.clone(), muted.clone())),
        }
    }
}

/// The use cases for AI agents (ADR 0012).
#[derive(Clone)]
pub struct AgentUseCases {
    pub get_access: Arc<GetAgentAccess>,
    pub set_access: Arc<SetAgentAccess>,
    pub check: Arc<CheckAgentAccess>,
    pub authorize_app: Arc<AuthorizeAgentApp>,
    pub list_apps: Arc<ListAgentApps>,
    pub decide_app: Arc<DecideAgentApp>,
    pub remove_app: Arc<RemoveAgentApp>,
    pub create_key: Arc<CreateAgentKey>,
    pub list_keys: Arc<ListAgentKeys>,
    pub revoke_key: Arc<RevokeAgentKey>,
    pub identify_key: Arc<IdentifyAgentKey>,
    /// Approved apps and live keys a user may have together.
    pub max_clients: usize,
}

impl AgentUseCases {
    #[must_use]
    pub fn new(
        agents: &Arc<dyn AgentRepository>,
        directory: &Arc<dyn AgentClientDirectory>,
        groups: &Arc<dyn GroupRepository>,
        expenses: &Arc<dyn ExpenseRepository>,
        payments: &Arc<dyn PaymentRepository>,
        limits: Limits,
        trusted: TrustedAgentCallbacks,
    ) -> Self {
        let max_clients = limits.ai_clients_per_user;
        Self {
            get_access: Arc::new(GetAgentAccess::new(agents.clone())),
            set_access: Arc::new(SetAgentAccess::new(agents.clone())),
            check: Arc::new(CheckAgentAccess::new(
                agents.clone(),
                groups.clone(),
                expenses.clone(),
                payments.clone(),
            )),
            authorize_app: Arc::new(AuthorizeAgentApp::new(
                agents.clone(),
                directory.clone(),
                trusted,
                max_clients,
            )),
            list_apps: Arc::new(ListAgentApps::new(agents.clone())),
            decide_app: Arc::new(DecideAgentApp::new(agents.clone(), max_clients)),
            remove_app: Arc::new(RemoveAgentApp::new(agents.clone())),
            create_key: Arc::new(CreateAgentKey::new(agents.clone(), max_clients)),
            list_keys: Arc::new(ListAgentKeys::new(agents.clone())),
            revoke_key: Arc::new(RevokeAgentKey::new(agents.clone())),
            identify_key: Arc::new(IdentifyAgentKey::new(agents.clone())),
            max_clients,
        }
    }
}

/// The use cases for payment reminders.
#[derive(Clone)]
pub struct ReminderUseCases {
    pub remind: Arc<RemindToPay>,
    pub list: Arc<ListReminders>,
}

impl ReminderUseCases {
    #[must_use]
    pub fn new(
        groups: &Arc<dyn GroupRepository>,
        balances: &Arc<dyn BalanceRepository>,
        reminders: &Arc<dyn ReminderRepository>,
    ) -> Self {
        Self {
            remind: Arc::new(RemindToPay::new(
                groups.clone(),
                balances.clone(),
                reminders.clone(),
            )),
            list: Arc::new(ListReminders::new(groups.clone(), reminders.clone())),
        }
    }
}
