import 'package:drift/drift.dart';

// The app's offline store (ADR 0007): what the last pulls brought, as
// the UI shows it, plus the outbox of changes not yet pushed. IDs are the
// server's UUIDs; amounts are minor units (ADR 0003); days are ISO dates
// ("2026-11-15"), which sort as text.

@DataClassName('GroupRow')
class Groups extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get baseCurrency => text()();
  IntColumn get version => integer()();

  /// The signed-in user's own member.
  TextColumn get me => text()();
  TextColumn get myRole => text()();
  BoolColumn get membersCanInvite => boolean()();
  BoolColumn get membersCanManageMembers => boolean()();
  BoolColumn get membersCanEditAllEntries => boolean()();

  /// How far AI agents may go in the group (ADR 0012), by its API name
  /// such as `add`; `null` while the server does not know the setting
  /// (before 0.1.0-rc.11), which counts as the default `add`.
  TextColumn get aiAccess => text().nullable()();

  /// Whether the server's categories have icons (ADR 0005); servers
  /// before 0.1.0-rc.15 refuse them.
  BoolColumn get categoryIcons =>
      boolean().withDefault(const Constant(false))();

  /// Lives only on this device and never syncs (ADR 0007).
  BoolColumn get local => boolean().withDefault(const Constant(false))();

  /// The `cursor` of the last pull; `null` asks for a complete pull.
  TextColumn get cursor => text().nullable()();
  DateTimeColumn get pulledAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('MemberRow')
class Members extends Table {
  TextColumn get id => text()();
  TextColumn get groupId => text().references(Groups, #id)();
  TextColumn get displayName => text()();
  TextColumn get role => text()();
  BoolColumn get placeholder => boolean()();
  BoolColumn get removed => boolean()();
  IntColumn get version => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get groupId => text().references(Groups, #id)();

  /// Set for the built-in categories of servers before 0.1.0-rc.15.
  TextColumn get key => text().nullable()();

  /// Set for all others.
  TextColumn get name => text().nullable()();

  /// The icon the category shows, by its key; `null` for the tag.
  TextColumn get icon => text().nullable()();

  /// For a group on this device: the key of the default category it
  /// copies, such as `groceries`; the upload hands it on.
  TextColumn get template => text().nullable()();
  TextColumn get createdBy => text().nullable()();
  IntColumn get version => integer()();

  /// Built-in categories of older servers have the same ID in every
  /// group.
  @override
  Set<Column> get primaryKey => {groupId, id};
}

@DataClassName('ExpenseRow')
class Expenses extends Table {
  TextColumn get id => text()();
  TextColumn get groupId => text().references(Groups, #id)();
  TextColumn get title => text()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get spentOn => text()();
  IntColumn get amount => integer()();
  TextColumn get currency => text()();
  TextColumn get exchangeRate => text().nullable()();
  TextColumn get rateSource => text().nullable()();
  IntColumn get baseAmount => integer()();
  TextColumn get splitMethod => text()();
  TextColumn get note => text().nullable()();
  TextColumn get createdBy => text().nullable()();
  IntColumn get version => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Who paid an expense and how much (ADR 0005); replaced with it.
@DataClassName('PayerRow')
class ExpensePayers extends Table {
  TextColumn get expenseId => text().references(Expenses, #id)();
  TextColumn get memberId => text()();
  IntColumn get amount => integer()();
  IntColumn get baseAmount => integer()();

  @override
  Set<Column> get primaryKey => {expenseId, memberId};
}

@DataClassName('ShareRow')
class ExpenseShares extends Table {
  TextColumn get expenseId => text().references(Expenses, #id)();
  TextColumn get memberId => text()();

  /// What was entered; `null` for an equal split.
  IntColumn get value => integer().nullable()();
  IntColumn get amount => integer()();
  IntColumn get baseAmount => integer()();

  @override
  Set<Column> get primaryKey => {expenseId, memberId};
}

@DataClassName('PaymentRow')
class Payments extends Table {
  TextColumn get id => text()();
  TextColumn get groupId => text().references(Groups, #id)();
  TextColumn get fromMemberId => text()();
  TextColumn get toMemberId => text()();
  IntColumn get amount => integer()();
  TextColumn get currency => text()();
  TextColumn get exchangeRate => text().nullable()();
  TextColumn get rateSource => text().nullable()();
  IntColumn get baseAmount => integer()();
  TextColumn get paidOn => text()();
  TextColumn get note => text().nullable()();
  TextColumn get createdBy => text().nullable()();
  IntColumn get version => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// What is known about receipts; their files come from the server.
@DataClassName('ReceiptRow')
class Receipts extends Table {
  TextColumn get id => text()();
  TextColumn get groupId => text().references(Groups, #id)();
  TextColumn get expenseId => text()();
  TextColumn get mediaType => text()();
  IntColumn get size => integer()();
  TextColumn get sha256 => text()();
  TextColumn get createdBy => text().nullable()();
  IntColumn get version => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Receipts picked on this device and not uploaded yet (ADR 0006). The
/// file waits in the app's private files under the receipt's ID.
@DataClassName('ReceiptUploadRow')
class ReceiptUploads extends Table {
  /// The receipt's ID, chosen here; the server takes it.
  TextColumn get id => text()();
  TextColumn get groupId => text().references(Groups, #id)();
  TextColumn get expenseId => text()();
  TextColumn get mediaType => text()();
  IntColumn get size => integer()();
  DateTimeColumn get createdAt => dateTime()();

  /// Set once the server refused the file for good, e.g. too large; the
  /// user then discards it.
  IntColumn get refusedStatus => integer().nullable()();
  TextColumn get refusedCode => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CurrencyRow')
class Currencies extends Table {
  TextColumn get code => text()();
  IntColumn get minorUnits => integer()();

  @override
  Set<Column> get primaryKey => {code};
}

/// Changes made here and not yet pushed, in the order they were made.
@DataClassName('OutboxRow')
class Outbox extends Table {
  IntColumn get seq => integer().autoIncrement()();

  /// The mutation's `id`, which makes pushing it again harmless.
  TextColumn get mutationId => text().unique()();
  TextColumn get groupId => text()();

  /// The expense, payment, category, member or receipt it changes.
  TextColumn get entityId => text()();
  TextColumn get type => text()();

  /// The mutation as JSON, as `pushChanges` takes it.
  TextColumn get body => text()();
  DateTimeColumn get createdAt => dateTime()();

  /// For a deleted category: the IDs of the expenses that lose it, as a
  /// JSON list. The server gives them a new version.
  TextColumn get clearedIds => text().nullable()();
}

/// Changes the server refused, kept until the user reapplies or
/// dismisses them.
@DataClassName('SyncIssueRow')
class SyncIssues extends Table {
  TextColumn get mutationId => text()();
  TextColumn get groupId => text()();
  TextColumn get entityId => text()();
  TextColumn get type => text()();
  TextColumn get body => text()();
  IntColumn get status => integer()();
  TextColumn get code => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();

  @override
  Set<Column> get primaryKey => {mutationId};
}

/// Small facts about the store itself, such as whose data it holds.
@DataClassName('MetaRow')
class Meta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
