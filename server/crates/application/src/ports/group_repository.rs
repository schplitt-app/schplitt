//! Port: storing groups and their members.

use async_trait::async_trait;
use domain::{
    CategoryIcon, CategoryId, CategoryName, Currency, Group, GroupId, GroupPermissions, Member,
    MemberId, Name, Role, User, UserId,
};

use crate::ports::RepositoryError;

/// A group to create; its creator becomes the first owner.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewGroup {
    /// Chosen by a client that made the group offline (ADR 0007);
    /// otherwise the storage picks one.
    pub id: Option<GroupId>,
    /// The creator's member, chosen like `id`.
    pub owner_member: Option<MemberId>,
    pub name: Name,
    pub base_currency: Currency,
    pub permissions: GroupPermissions,
    /// The categories it starts with, in this order; names differ,
    /// ignoring case.
    pub categories: Vec<NewCategory>,
}

/// A category a new group starts with.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewCategory {
    /// Chosen by a client that made the group offline; otherwise the
    /// storage picks one.
    pub id: Option<CategoryId>,
    pub name: CategoryName,
    pub icon: Option<CategoryIcon>,
    /// The key of the host's template it comes from: it has no creator,
    /// and expenses of older clients that name the former built-in
    /// category of this key get it. `None` for a client's own, whose
    /// creator is the group's.
    pub template: Option<String>,
}

/// A group with its current members, ordered by member ID.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct GroupWithMembers {
    pub group: Group,
    pub members: Vec<Member>,
}

impl GroupWithMembers {
    #[must_use]
    pub fn member(&self, id: MemberId) -> Option<&Member> {
        self.members.iter().find(|member| member.id == id)
    }

    #[must_use]
    pub fn member_of_user(&self, user: UserId) -> Option<&Member> {
        self.members.iter().find(|member| member.user == Some(user))
    }

    /// Whether another member would exceed [`Group::MAX_MEMBERS`].
    #[must_use]
    pub fn is_full(&self) -> bool {
        self.members.len() >= Group::MAX_MEMBERS
    }

    /// Current members with an account.
    #[must_use]
    pub fn account_count(&self) -> usize {
        self.members
            .iter()
            .filter(|member| member.user.is_some())
            .count()
    }

    #[must_use]
    pub fn owner_count(&self) -> usize {
        self.members
            .iter()
            .filter(|member| member.is_owner())
            .count()
    }
}

/// A group in the list of a user's groups.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct GroupSummary {
    pub group: Group,
    /// The user's role in the group.
    pub role: Role,
    /// The user's net balance in the group's base currency, in minor
    /// units: positive if they get money, negative if they owe.
    pub balance: i64,
}

/// Why a write did not happen.
#[derive(Debug, thiserror::Error)]
pub enum WriteError {
    /// The group or member does not exist or was deleted.
    #[error("not found")]
    NotFound,
    /// Someone changed it since the given version was read.
    #[error("the version is outdated")]
    VersionConflict,
    /// The group would be left without an owner.
    #[error("the group would have no owner")]
    LastOwner,
    /// A member the expense names was removed, and the expense did not
    /// have them before.
    #[error("the member was removed")]
    MemberRemoved,
    /// The member was never part of the group.
    #[error("not a member of the group")]
    MemberUnknown,
    /// The base currency cannot change once amounts were converted to it.
    #[error("the group has expenses or payments")]
    HasEntries,
    /// Another category of the group has this name.
    #[error("the name is taken")]
    CategoryNameTaken,
    /// The category is deleted or belongs to another group.
    #[error("the category is not available")]
    CategoryUnavailable,
    /// The group's base currency is no longer the one the amounts were
    /// converted to.
    #[error("the base currency changed")]
    BaseCurrencyChanged,
    /// Something else already has the ID a client chose.
    #[error("the ID is taken")]
    IdTaken,
    /// The expense has as many receipts as it may have.
    #[error("too many receipts")]
    TooManyReceipts,
    #[error(transparent)]
    Storage(#[from] RepositoryError),
}

/// Reads only see groups and members that are not deleted. Writes that
/// take a version apply only if the stored version is still that one, and
/// increase it.
#[async_trait]
pub trait GroupRepository: Send + Sync {
    /// Creates the group with `owner` as its only member and owner.
    ///
    /// # Errors
    ///
    /// [`WriteError::IdTaken`] if a group or member with the chosen ID
    /// exists, also a deleted one; [`WriteError::Storage`] if the storage
    /// fails.
    async fn create(&self, group: &NewGroup, owner: &User) -> Result<GroupWithMembers, WriteError>;

    /// The groups the user is a member of, ordered by name.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn list_for_user(&self, user: UserId) -> Result<Vec<GroupSummary>, RepositoryError>;

    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn find(&self, id: GroupId) -> Result<Option<GroupWithMembers>, RepositoryError>;

    /// Members who left or were removed but still pay or share in an
    /// expense or payment that is not deleted, ordered by ID; clients
    /// need their names (ADR 0005). They have no access to the group.
    ///
    /// # Errors
    ///
    /// [`RepositoryError`] if the storage fails.
    async fn removed_members(&self, id: GroupId) -> Result<Vec<Member>, RepositoryError>;

    /// Stores name, base currency and permissions; `group.version` is the
    /// version the change is based on.
    ///
    /// # Errors
    ///
    /// [`WriteError::HasEntries`] if the base currency changes while the
    /// group has expenses or payments, else see [`WriteError`].
    async fn update(&self, group: &Group, by: UserId) -> Result<Group, WriteError>;

    /// Marks the group as deleted.
    ///
    /// # Errors
    ///
    /// See [`WriteError`].
    async fn delete(&self, id: GroupId, version: i64, by: UserId) -> Result<(), WriteError>;

    /// Adds a placeholder, with the `id` a client chose or a new one.
    ///
    /// # Errors
    ///
    /// [`WriteError::NotFound`] if the group was deleted,
    /// [`WriteError::IdTaken`], or [`WriteError::Storage`].
    async fn add_placeholder(
        &self,
        group: GroupId,
        id: Option<MemberId>,
        name: &Name,
        by: UserId,
    ) -> Result<Member, WriteError>;

    /// Stores the member's role and, for placeholders, the display name;
    /// `member.version` is the version the change is based on.
    ///
    /// # Errors
    ///
    /// [`WriteError::LastOwner`] if the group would have no owner, else see
    /// [`WriteError`].
    async fn update_member(
        &self,
        group: GroupId,
        member: &Member,
        by: UserId,
    ) -> Result<Member, WriteError>;

    /// Marks the member as removed. Their expenses stay; a user who joins
    /// again gets the same member back.
    ///
    /// # Errors
    ///
    /// [`WriteError::LastOwner`] if the group would have no owner, else see
    /// [`WriteError`].
    async fn remove_member(
        &self,
        group: GroupId,
        member: MemberId,
        version: i64,
        by: UserId,
    ) -> Result<(), WriteError>;
}
