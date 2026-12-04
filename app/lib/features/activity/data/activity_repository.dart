import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// A group's activity log on the server (ADR 0006); it is not kept on the
/// device, so reading it needs a connection.
class ActivityRepository {
  const ActivityRepository(this._api);

  final SchplittApi _api;

  /// A page of the log, newest first; [cursor] is the previous page's
  /// `nextCursor`.
  Future<ActivityPageResponse> list(String groupId, {String? cursor}) async {
    final response = await _api.getActivitiesApi().listActivities(
      groupId: groupId,
      cursor: cursor,
    );
    return response.requireData;
  }
}

final activityRepositoryProvider = Provider<ActivityRepository>(
  (ref) => ActivityRepository(ref.watch(apiProvider)),
);

/// The newest page of a group's log, loaded when the tab shows.
final FutureProviderFamily<ActivityPageResponse, String> activityPageProvider =
    FutureProvider.autoDispose.family(
      (ref, groupId) => ref.watch(activityRepositoryProvider).list(groupId),
    );
