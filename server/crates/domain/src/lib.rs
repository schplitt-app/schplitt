//! Domain model: entities, value objects (money, currencies) and pure rules
//! such as splitting expenses and settling balances. No I/O, no frameworks.

pub mod activity;
pub mod agent;
pub mod category;
pub mod currency;
pub mod device;
pub mod entry;
pub mod entry_list;
pub mod exchange_rate;
pub mod expense;
pub mod group;
pub mod invite;
pub mod member;
pub mod money;
pub mod name;
pub mod notification;
pub mod payee;
pub mod payment;
pub mod receipt;
pub mod reference_rate;
pub mod reminder;
pub mod settlement;
pub mod split;
pub mod statistics;
pub mod user;

pub use activity::{
    Activity, ActivityEvent, ActivityField, CategorySnapshot, ExpenseSnapshot, GroupSnapshot,
    MemberSnapshot, PaymentSnapshot, Snapshot, SnapshotPayer, SnapshotShare,
};
pub use agent::{
    AGENT_KEY_PREFIX, ActingAgent, AgentAccess, AgentApp, AgentAppId, AgentAppStatus,
    AgentClientInfo, AgentKey, AgentKeyId, AgentKeyName, InvalidAgentCallback, InvalidAgentKeyName,
    TrustedAgentCallbacks, UnknownAgentAccess,
};
pub use category::{
    Category, CategoryIcon, CategoryIconError, CategoryId, CategoryKind, CategoryName,
    CategoryTemplate, CategoryTemplateError, CategoryTemplates, MAX_CATEGORY_TEMPLATES,
};
pub use currency::{Currency, UnknownCurrency};
pub use device::{
    Device, DeviceId, MAX_DEVICES_PER_USER, NotificationSettings, PushAddress, PushAddressError,
    Transport, WebPushKeys,
};
pub use entry::{EntryError, Note, RateSnapshot, RateSource};
pub use entry_list::{Entry, EntryFilter, MAX_SEARCH_CHARS, SearchText, SearchTooLong};
pub use exchange_rate::{ExchangeError, ExchangeRate, parse_rate};
pub use expense::{
    Expense, ExpenseAmounts, ExpenseDetails, ExpenseId, ExpenseShare, ExpenseTitle, Payers,
    PayersError,
};
pub use group::{Group, GroupId, GroupPermissions};
pub use invite::{Invite, InviteId, InviteLifetime, InviteLimitError, MaxUses, NewInvite};
pub use member::{Member, MemberId, Role};
pub use money::{Money, MoneyError, ParseMoneyError, parse_fixed_point};
pub use name::{Name, NameError};
pub use notification::{
    ChangeKind, DEVICE_RETENTION_DAYS, Notification, NotificationEvent, Subject,
};
pub use payee::{Iban, PayPalMe, PayeeDetails, PayeeError, WeroContact};
pub use payment::{Payment, PaymentDetails, PaymentId};
pub use receipt::{ContentHash, Receipt, ReceiptId, ReceiptType};
pub use reference_rate::ReferenceRates;
pub use reminder::{REMINDER_INTERVAL_HOURS, ReminderError, ReminderTarget, members_to_remind};
pub use settlement::{BalanceError, Balances, Transfer};
pub use split::{Share, Split, SplitError, SplitMethod};
pub use statistics::{
    CategoryFilter, CategorySum, InvertedPeriod, MemberSum, MonthSum, Period, Statistics,
    StatisticsFilter,
};
pub use user::{User, UserId};
