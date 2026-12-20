// A group's activity log (ADR 0006), turned into lines to show. The web
// app words them the same way (web/src/lib/features/activity).

import 'package:intl/intl.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/format/dates.dart';
import 'package:schplitt/core/format/money.dart';
import 'package:schplitt/features/ai_apps/domain/agent_access.dart';
import 'package:schplitt/features/ai_apps/presentation/agent_access_label.dart';
import 'package:schplitt/features/entries/presentation/labels.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// One field a change touched, with its old and new value.
typedef ActivityChange = ({String label, String before, String after});

/// What one activity says, ready to show.
typedef ActivityLine = ({
  int id,
  DateTime at,
  String headline,
  String? summary,
  String? by,
  List<ActivityChange> changes,
});

/// What the lines need to name people, categories and amounts.
class ActivityNames {
  ActivityNames({
    required this.l10n,
    required this.group,
    required Iterable<MemberRow> members,
    required Iterable<CategoryRow> categories,
    required this.minorUnits,
    required this.locale,
  }) : _members = {
         for (final m in members)
           m.id: (name: m.displayName, removed: m.removed),
       },
       _categories = {for (final c in categories) c.id: c};

  final AppLocalizations l10n;
  final GroupRow group;
  final Map<String, int> minorUnits;
  final String locale;
  final Map<String, ({String name, bool removed})> _members;
  final Map<String, CategoryRow> _categories;

  /// Adds what a page names: members who left and deleted categories,
  /// which the store no longer lists.
  void learn(ActivityPageResponse page) {
    for (final m in page.members) {
      _members[m.id] = (name: m.displayName, removed: m.removed);
    }
    for (final c in page.categories) {
      _categories[c.id] = CategoryRow(
        id: c.id,
        groupId: group.id,
        key: c.key,
        name: c.name,
        version: c.version,
      );
    }
  }

  String member(String id) {
    final member = _members[id];
    if (member == null) return '?';
    return member.removed ? l10n.memberRemoved(member.name) : member.name;
  }

  String category(String? id) {
    if (id == null) return l10n.activityValueNone;
    final category = _categories[id];
    return category == null ? '?' : categoryName(l10n, category);
  }

  String money(int minor, String currency) =>
      formatMoney(minor, currency, decimalsOf(minorUnits, currency), locale);
}

String _quoted(ActivityNames n, String text) => n.l10n.activityQuoted(text);

String _amount(ActivityNames n, int amount, String currency, int baseAmount) {
  final original = n.money(amount, currency);
  if (currency == n.group.baseCurrency) return original;
  return n.l10n.activityAmountConverted(
    original,
    n.money(baseAmount, n.group.baseCurrency),
  );
}

String _payers(ActivityNames n, ExpenseSnapshotResponse e) {
  if (e.payers.length == 1) return n.member(e.payers.first.memberId);
  return e.payers
      .map((p) => '${n.member(p.memberId)} ${n.money(p.amount, e.currency)}')
      .join(', ');
}

/// Basis points as percent, e.g. 3333 as "33,33" and 5000 as "50".
String _percent(ActivityNames n, int basisPoints) =>
    NumberFormat.decimalPattern(n.locale).format(basisPoints / 100);

/// "Anna, Ben · Gleich" or "Anna 2, Ben 1 · Anteile".
String _shares(ActivityNames n, ExpenseSnapshotResponse e) {
  String value(SnapshotShareResponse share) {
    final value = share.value;
    if (value == null) return '';
    return switch (e.splitMethod) {
      SplitMethod.percent => ' ${_percent(n, value)} %',
      SplitMethod.exact => ' ${n.money(value, e.currency)}',
      _ => ' $value',
    };
  }

  final method = switch (e.splitMethod) {
    SplitMethod.shares => n.l10n.splitShares,
    SplitMethod.percent => n.l10n.splitPercent,
    SplitMethod.exact => n.l10n.splitExact,
    _ => n.l10n.splitEqual,
  };
  final people = e.shares
      .map((s) => '${n.member(s.memberId)}${value(s)}')
      .join(', ');
  return '$people · $method';
}

String _day(ActivityNames n, Date day) =>
    DateFormat.yMd(n.locale).format(parseDay(day.toString()));

String _note(ActivityNames n, String? note) =>
    note == null || note.isEmpty ? n.l10n.activityValueNone : _quoted(n, note);

String _yesNo(ActivityNames n, bool value) =>
    value ? n.l10n.activityYes : n.l10n.activityNo;

String _label(AppLocalizations l10n, ActivityFieldDto field) => switch (field) {
  ActivityFieldDto.baseCurrency => l10n.activityFieldBaseCurrency,
  ActivityFieldDto.membersCanInvite => l10n.permissionInvite,
  ActivityFieldDto.membersCanManageMembers => l10n.permissionManageMembers,
  ActivityFieldDto.membersCanEditAllEntries => l10n.permissionEditAll,
  ActivityFieldDto.aiAccess => l10n.settingsAiAccess,
  ActivityFieldDto.role => l10n.activityFieldRole,
  ActivityFieldDto.title => l10n.activityFieldTitle,
  ActivityFieldDto.category => l10n.activityFieldCategory,
  ActivityFieldDto.date => l10n.activityFieldDate,
  ActivityFieldDto.amount => l10n.activityFieldAmount,
  ActivityFieldDto.payers => l10n.activityFieldPayers,
  ActivityFieldDto.shares => l10n.activityFieldShares,
  ActivityFieldDto.note => l10n.activityFieldNote,
  ActivityFieldDto.from => l10n.activityFieldFrom,
  ActivityFieldDto.to => l10n.activityFieldTo,
  _ => l10n.activityFieldName,
};

/// A field's value in [snapshot], as text.
String _value(
  ActivityNames n,
  Object snapshot,
  ActivityFieldDto field,
) => switch (snapshot) {
  GroupSnapshotResponse(:final name) when field == ActivityFieldDto.name_ =>
    _quoted(n, name),
  GroupSnapshotResponse(:final baseCurrency)
      when field == ActivityFieldDto.baseCurrency =>
    baseCurrency,
  GroupSnapshotResponse(:final membersCanInvite)
      when field == ActivityFieldDto.membersCanInvite =>
    _yesNo(n, membersCanInvite),
  GroupSnapshotResponse(:final membersCanManageMembers)
      when field == ActivityFieldDto.membersCanManageMembers =>
    _yesNo(n, membersCanManageMembers),
  GroupSnapshotResponse(:final membersCanEditAllEntries)
      when field == ActivityFieldDto.membersCanEditAllEntries =>
    _yesNo(n, membersCanEditAllEntries),
  GroupSnapshotResponse(:final aiAccess)
      when field == ActivityFieldDto.aiAccess =>
    agentAccessLabel(n.l10n, aiAccess ?? defaultAgentAccess),
  MemberSnapshotResponse(:final name) when field == ActivityFieldDto.name_ =>
    name,
  MemberSnapshotResponse(:final role) when field == ActivityFieldDto.role =>
    role == MemberRole.owner ? n.l10n.roleOwner : n.l10n.activityRoleMember,
  CategorySnapshotResponse(:final name) => _quoted(n, name),
  final ExpenseSnapshotResponse e => switch (field) {
    ActivityFieldDto.title => _quoted(n, e.title),
    ActivityFieldDto.category => n.category(e.categoryId),
    ActivityFieldDto.date => _day(n, e.spentOn),
    ActivityFieldDto.amount => _amount(n, e.amount, e.currency, e.baseAmount),
    ActivityFieldDto.payers => _payers(n, e),
    ActivityFieldDto.shares => _shares(n, e),
    ActivityFieldDto.note => _note(n, e.note),
    _ => '',
  },
  final PaymentSnapshotResponse p => switch (field) {
    ActivityFieldDto.from => n.member(p.fromMemberId),
    ActivityFieldDto.to => n.member(p.toMemberId),
    ActivityFieldDto.amount => _amount(n, p.amount, p.currency, p.baseAmount),
    ActivityFieldDto.date => _day(n, p.paidOn),
    ActivityFieldDto.note => _note(n, p.note),
    _ => '',
  },
  _ => '',
};

String _headline(ActivityNames n, ActivityResponse a) {
  final l10n = n.l10n;
  final event = a.event;
  final after = a.after.oneOf.value;
  final before = a.before?.oneOf.value;
  return switch (after) {
    GroupSnapshotResponse() =>
      event == ActivityEventDto.created
          ? l10n.activityGroupCreated
          : l10n.activityGroupChanged,
    MemberSnapshotResponse(:final placeholder) => switch (event) {
      ActivityEventDto.added => l10n.activityMemberAdded(n.member(a.objectId)),
      ActivityEventDto.joined
          when before is MemberSnapshotResponse &&
              before.placeholder &&
              !placeholder =>
        l10n.activityMemberClaimed(before.name, n.member(a.objectId)),
      ActivityEventDto.joined => l10n.activityMemberJoined(
        n.member(a.objectId),
      ),
      ActivityEventDto.left => l10n.activityMemberLeft(n.member(a.objectId)),
      ActivityEventDto.removed => l10n.activityMemberRemoved(
        n.member(a.objectId),
      ),
      ActivityEventDto.accountDeleted => l10n.activityMemberAccountDeleted(
        n.member(a.objectId),
      ),
      _ => l10n.activityMemberChanged(n.member(a.objectId)),
    },
    // A built-in one is there from the start; it only comes back.
    CategorySnapshotResponse(key: final key?) => switch (event) {
      ActivityEventDto.created => l10n.activityCategoryRestored(
        _quoted(n, builtInCategoryName(l10n, key)),
      ),
      _ => l10n.activityCategoryDeleted(
        _quoted(n, builtInCategoryName(l10n, key)),
      ),
    },
    CategorySnapshotResponse(:final name) => switch (event) {
      ActivityEventDto.created => l10n.activityCategoryCreated(
        _quoted(n, name),
      ),
      ActivityEventDto.deleted => l10n.activityCategoryDeleted(
        _quoted(n, name),
      ),
      _ => l10n.activityCategoryChanged(_quoted(n, name)),
    },
    ExpenseSnapshotResponse(:final title) => switch (event) {
      ActivityEventDto.created => l10n.activityExpenseCreated(
        _quoted(n, title),
      ),
      ActivityEventDto.deleted => l10n.activityExpenseDeleted(
        _quoted(n, title),
      ),
      _ => l10n.activityExpenseChanged(_quoted(n, title)),
    },
    PaymentSnapshotResponse(:final fromMemberId, :final toMemberId) =>
      switch (event) {
        ActivityEventDto.created => l10n.activityPaymentCreated(
          n.member(fromMemberId),
          n.member(toMemberId),
        ),
        ActivityEventDto.deleted => l10n.activityPaymentDeleted(
          n.member(fromMemberId),
          n.member(toMemberId),
        ),
        _ => l10n.activityPaymentChanged(
          n.member(fromMemberId),
          n.member(toMemberId),
        ),
      },
    _ => '',
  };
}

String? _summary(ActivityNames n, ActivityResponse a) {
  if (a.event != ActivityEventDto.created &&
      a.event != ActivityEventDto.deleted) {
    return null;
  }
  return switch (a.after.oneOf.value) {
    final ExpenseSnapshotResponse e => n.l10n.activityExpenseSummary(
      _amount(n, e.amount, e.currency, e.baseAmount),
      _payers(n, e),
    ),
    final PaymentSnapshotResponse p => _amount(
      n,
      p.amount,
      p.currency,
      p.baseAmount,
    ),
    _ => null,
  };
}

/// Who acted, and the AI app or key they acted through.
String? _byline(ActivityNames n, ActivityResponse a) {
  final actor = a.actorId;
  // Joining or leaving on their own says who already.
  if (actor == null || actor == a.objectId) return null;
  final by = actor == n.group.me
      ? n.l10n.activityByYou
      : n.l10n.activityBy(n.member(actor));
  final agent = a.agent;
  if (agent == null) return by;
  final name = agent.name;
  return n.l10n.activityVia(
    by,
    agent.kind == ActivityAgentKindDto.app && name != null && name.isNotEmpty
        ? name
        : n.l10n.activityViaKey,
  );
}

ActivityLine describeActivity(ActivityNames n, ActivityResponse a) {
  final before = a.before?.oneOf.value;
  return (
    id: a.id,
    at: a.at.toLocal(),
    headline: _headline(n, a),
    summary: _summary(n, a),
    by: _byline(n, a),
    changes: before == null
        ? const []
        : [
            for (final field in a.changes)
              // Taking over a placeholder already names both in the
              // headline.
              if (!(a.event == ActivityEventDto.joined &&
                  field == ActivityFieldDto.name_))
                (
                  label: _label(n.l10n, field),
                  before: _value(n, before, field),
                  after: _value(n, a.after.oneOf.value!, field),
                ),
          ],
  );
}
