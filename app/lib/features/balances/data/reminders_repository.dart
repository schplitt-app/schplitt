import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// Payment reminders (ADR 0008). They live on the server only, so sending
/// and listing them needs a connection.
class RemindersRepository {
  const RemindersRepository(this._api);

  final SchplittApi _api;

  /// The user's reminders in the group within the last 24 hours.
  Future<List<ReminderResponse>> list(String groupId) async {
    final response = await _api.getBalancesApi().listReminders(
      groupId: groupId,
    );
    return response.requireData.reminders.toList();
  }

  /// Reminds one member, or without [memberId] everyone who pays.
  Future<List<ReminderResponse>> remind(
    String groupId, {
    String? memberId,
  }) async {
    final response = await _api.getBalancesApi().remindToPay(
      groupId: groupId,
      remindToPayRequest: RemindToPayRequest((b) => b..memberId = memberId),
    );
    return response.requireData.reminders.toList();
  }
}

final remindersRepositoryProvider = Provider<RemindersRepository>(
  (ref) => RemindersRepository(ref.watch(apiProvider)),
);

/// The user's recent reminders in a group, loaded when the tab shows.
final FutureProviderFamily<List<ReminderResponse>, String> remindersProvider =
    FutureProvider.autoDispose.family(
      (ref, groupId) => ref.watch(remindersRepositoryProvider).list(groupId),
    );
