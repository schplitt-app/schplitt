import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/features/members/domain/access.dart';

/// Whether the user may change or delete an entry (ADR 0005):
/// admins and everyone when the group lets members edit all entries;
/// otherwise who recorded it, and who paid it ([involved]): every payer
/// of an expense (ADR 0005).
bool _canChange(GroupRow group, String? createdBy, Iterable<String> involved) =>
    Access.of(group).isOwner ||
    group.membersCanEditAllEntries ||
    createdBy == group.me ||
    involved.contains(group.me);

/// Admins, who recorded it, and who paid for it.
bool canChangeExpense(GroupRow group, ExpenseEntry entry) => _canChange(
  group,
  entry.expense.createdBy,
  entry.payers.map((payer) => payer.memberId),
);

/// Admins, who recorded it, and who sent or received it.
bool canChangePayment(GroupRow group, PaymentRow payment) => _canChange(
  group,
  payment.createdBy,
  [payment.fromMemberId, payment.toMemberId],
);
