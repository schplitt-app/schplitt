//! `ActivityRepository` adapter: the activity log in `PostgreSQL`
//! (ADR 0006). Triggers write it (see the migration `activities`); this
//! only reads it, with the snapshot before each change.

use application::ports::{ActivityPage, ActivityRepository, NamedMember, RepositoryError};
use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use domain::{
    ActingAgent, Activity, ActivityEvent, AgentAccess, Category, CategoryId, CategorySnapshot,
    ExpenseSnapshot, GroupId, GroupSnapshot, MemberId, MemberSnapshot, PaymentSnapshot, Snapshot,
    SnapshotPayer, SnapshotShare, SplitMethod,
};
use serde::Deserialize;
use serde::de::DeserializeOwned;
use sqlx::PgPool;
use sqlx::types::Uuid;

use super::category_repository::CategoryRow;
use super::group_repository::role;
use super::{corrupt, storage};

pub struct PgActivityRepository {
    pool: PgPool,
}

impl PgActivityRepository {
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

/// Visible rows, each with the snapshot of the object's row before it.
/// Built-in categories have the same ID in every group.
/// One row more than asked for says whether there is another page.
const LIST_ACTIVITIES: &str = "
    SELECT a.id, a.created_at, a.actor, a.agent, a.agent_name, a.event, a.entity, a.entity_id, a.snapshot,
           (SELECT p.snapshot FROM activities p
            WHERE p.entity = a.entity AND p.entity_id = a.entity_id AND p.id < a.id
              AND p.group_id = a.group_id
            ORDER BY p.id DESC LIMIT 1) AS before
    FROM activities a
    WHERE a.group_id = $1 AND a.event IS NOT NULL AND ($2::bigint IS NULL OR a.id < $2)
    ORDER BY a.id DESC
    LIMIT $3";

/// Current names, also of members who left; a user's name comes from
/// their account.
const NAMED_MEMBERS: &str = "
    SELECT m.id, coalesce(m.display_name, u.display_name) AS name,
           m.deleted_at IS NOT NULL AS removed
    FROM group_members m LEFT JOIN users u ON u.id = m.user_id
    WHERE m.group_id = $1 AND m.id = ANY($2)
    ORDER BY m.id";

/// Deleted categories too; built-in ones have no group.
const NAMED_CATEGORIES: &str = "
    SELECT c.id, c.key, c.name, c.icon, m.id AS created_by, c.version
    FROM categories c
    LEFT JOIN group_members m ON m.group_id = c.group_id AND m.user_id = c.created_by
    WHERE (c.group_id IS NULL OR c.group_id = $1) AND c.id = ANY($2)
    ORDER BY c.id";

#[derive(sqlx::FromRow)]
struct ActivityRow {
    id: i64,
    created_at: DateTime<Utc>,
    actor: Option<Uuid>,
    agent: Option<String>,
    agent_name: Option<String>,
    event: String,
    entity: String,
    entity_id: Uuid,
    snapshot: serde_json::Value,
    before: Option<serde_json::Value>,
}

#[derive(sqlx::FromRow)]
struct NamedMemberRow {
    id: Uuid,
    name: String,
    removed: bool,
}

// The snapshots as the migration's *_snapshot functions write them.

// One flag per permission column; see `domain::GroupPermissions`.
#[allow(clippy::struct_excessive_bools)]
#[derive(Deserialize)]
struct GroupJson {
    name: String,
    base_currency: String,
    members_can_invite: bool,
    members_can_manage_members: bool,
    members_can_edit_all_entries: bool,
    /// Only written when it limits anything (migration `ai_agents`).
    #[serde(default)]
    ai_access: Option<String>,
}

#[derive(Deserialize)]
struct MemberJson {
    name: String,
    role: String,
    placeholder: bool,
}

#[derive(Deserialize)]
#[serde(untagged)]
enum CategoryJson {
    BuiltIn { key: String },
    Custom { name: String },
}

#[derive(Deserialize)]
struct PayerJson {
    member_id: Uuid,
    amount: i64,
}

#[derive(Deserialize)]
struct ShareJson {
    member_id: Uuid,
    amount: i64,
    value: Option<i64>,
}

#[derive(Deserialize)]
struct ExpenseJson {
    title: String,
    category_id: Option<Uuid>,
    spent_on: NaiveDate,
    amount: i64,
    currency: String,
    exchange_rate: Option<String>,
    base_amount: i64,
    split_method: String,
    note: Option<String>,
    payers: Vec<PayerJson>,
    shares: Vec<ShareJson>,
}

#[derive(Deserialize)]
struct PaymentJson {
    from_member_id: Uuid,
    to_member_id: Uuid,
    amount: i64,
    currency: String,
    exchange_rate: Option<String>,
    base_amount: i64,
    paid_on: NaiveDate,
    note: Option<String>,
}

fn json<T: DeserializeOwned>(value: serde_json::Value) -> Result<T, RepositoryError> {
    serde_json::from_value(value).map_err(storage)
}

fn split_method(value: &str) -> Result<SplitMethod, RepositoryError> {
    Ok(match value {
        "equal" => SplitMethod::Equal,
        "shares" => SplitMethod::Shares,
        "percent" => SplitMethod::Percent,
        "exact" => SplitMethod::Exact,
        _ => return Err(corrupt("unknown split method")),
    })
}

fn event(value: &str) -> Result<ActivityEvent, RepositoryError> {
    Ok(match value {
        "created" => ActivityEvent::Created,
        "changed" => ActivityEvent::Changed,
        "deleted" => ActivityEvent::Deleted,
        "added" => ActivityEvent::Added,
        "joined" => ActivityEvent::Joined,
        "left" => ActivityEvent::Left,
        "removed" => ActivityEvent::Removed,
        "account_deleted" => ActivityEvent::AccountDeleted,
        _ => return Err(corrupt("unknown activity event")),
    })
}

fn snapshot(entity: &str, value: serde_json::Value) -> Result<Snapshot, RepositoryError> {
    Ok(match entity {
        "group" => {
            let g: GroupJson = json(value)?;
            Snapshot::Group(GroupSnapshot {
                name: g.name,
                base_currency: g.base_currency,
                members_can_invite: g.members_can_invite,
                members_can_manage_members: g.members_can_manage_members,
                members_can_edit_all_entries: g.members_can_edit_all_entries,
                ai_access: g
                    .ai_access
                    .as_deref()
                    .map_or(Ok(AgentAccess::DEFAULT), AgentAccess::parse)
                    .map_err(|_| corrupt("unknown agent access"))?,
            })
        }
        "member" => {
            let m: MemberJson = json(value)?;
            Snapshot::Member(MemberSnapshot {
                name: m.name,
                role: role(&m.role)?,
                placeholder: m.placeholder,
            })
        }
        "category" => Snapshot::Category(match json(value)? {
            CategoryJson::BuiltIn { key } => CategorySnapshot::BuiltIn { key },
            CategoryJson::Custom { name } => CategorySnapshot::Custom { name },
        }),
        "expense" => {
            let e: ExpenseJson = json(value)?;
            Snapshot::Expense(ExpenseSnapshot {
                title: e.title,
                category: e.category_id.map(CategoryId::from_uuid),
                spent_on: e.spent_on,
                amount: e.amount,
                currency: e.currency,
                exchange_rate: e.exchange_rate,
                base_amount: e.base_amount,
                split_method: split_method(&e.split_method)?,
                note: e.note,
                payers: e
                    .payers
                    .into_iter()
                    .map(|p| SnapshotPayer {
                        member: MemberId::from_uuid(p.member_id),
                        amount: p.amount,
                    })
                    .collect(),
                shares: e
                    .shares
                    .into_iter()
                    .map(|s| SnapshotShare {
                        member: MemberId::from_uuid(s.member_id),
                        amount: s.amount,
                        value: s.value,
                    })
                    .collect(),
            })
        }
        "payment" => {
            let p: PaymentJson = json(value)?;
            Snapshot::Payment(PaymentSnapshot {
                from: MemberId::from_uuid(p.from_member_id),
                to: MemberId::from_uuid(p.to_member_id),
                amount: p.amount,
                currency: p.currency,
                exchange_rate: p.exchange_rate,
                base_amount: p.base_amount,
                paid_on: p.paid_on,
                note: p.note,
            })
        }
        _ => return Err(corrupt("unknown activity entity")),
    })
}

/// What the change came through, from the row's `agent` and `agent_name`.
fn agent(kind: Option<&str>, name: Option<String>) -> Result<Option<ActingAgent>, RepositoryError> {
    Ok(match (kind, name) {
        (None, _) => None,
        (Some("app"), Some(name)) => Some(ActingAgent::App { name }),
        (Some("key"), None) => Some(ActingAgent::Key),
        _ => return Err(corrupt("unknown activity agent")),
    })
}

impl TryFrom<ActivityRow> for Activity {
    type Error = RepositoryError;

    fn try_from(row: ActivityRow) -> Result<Self, Self::Error> {
        Ok(Self {
            id: row.id,
            at: row.created_at,
            actor: row.actor.map(MemberId::from_uuid),
            agent: agent(row.agent.as_deref(), row.agent_name)?,
            event: event(&row.event)?,
            object: row.entity_id,
            before: row
                .before
                .map(|before| snapshot(&row.entity, before))
                .transpose()?,
            after: snapshot(&row.entity, row.snapshot)?,
        })
    }
}

#[async_trait]
impl ActivityRepository for PgActivityRepository {
    async fn list(
        &self,
        group: GroupId,
        before: Option<i64>,
        limit: usize,
    ) -> Result<ActivityPage, RepositoryError> {
        let fetch = i64::try_from(limit + 1).map_err(storage)?;
        let mut items = sqlx::query_as::<_, ActivityRow>(LIST_ACTIVITIES)
            .bind(group.as_uuid())
            .bind(before)
            .bind(fetch)
            .fetch_all(&self.pool)
            .await
            .map_err(storage)?
            .into_iter()
            .map(Activity::try_from)
            .collect::<Result<Vec<_>, _>>()?;
        let next = (items.len() > limit).then(|| items[limit - 1].id);
        items.truncate(limit);

        let mut members = Vec::new();
        let mut categories = Vec::new();
        for activity in &items {
            let (named_members, named_categories) = activity.named();
            members.extend(named_members.into_iter().map(MemberId::as_uuid));
            categories.extend(named_categories.into_iter().map(CategoryId::as_uuid));
        }
        members.sort_unstable();
        members.dedup();
        categories.sort_unstable();
        categories.dedup();

        let members = sqlx::query_as::<_, NamedMemberRow>(NAMED_MEMBERS)
            .bind(group.as_uuid())
            .bind(&members)
            .fetch_all(&self.pool)
            .await
            .map_err(storage)?
            .into_iter()
            .map(|row| NamedMember {
                id: MemberId::from_uuid(row.id),
                name: row.name,
                removed: row.removed,
            })
            .collect();
        let categories = sqlx::query_as::<_, CategoryRow>(NAMED_CATEGORIES)
            .bind(group.as_uuid())
            .bind(&categories)
            .fetch_all(&self.pool)
            .await
            .map_err(storage)?
            .into_iter()
            .map(Category::try_from)
            .collect::<Result<Vec<_>, _>>()?;

        Ok(ActivityPage {
            items,
            next,
            members,
            categories,
        })
    }
}

#[cfg(test)]
mod tests;
