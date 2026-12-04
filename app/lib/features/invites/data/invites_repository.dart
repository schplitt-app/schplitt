import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/core/sync/sync_service.dart';
import 'package:schplitt/features/invites/domain/invite_link.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// A group's invites on the server; they are not kept on the device, so
/// everything here needs a connection (ADR 0004).
class InvitesRepository {
  InvitesRepository(this._api, this._server, this._sync);

  final SchplittApi _api;
  final Uri _server;
  final SyncService _sync;

  /// The group's invites that still work, oldest first.
  Future<List<InviteResponse>> list(String groupId) async {
    final response = await _api.getInvitesApi().listInvites(groupId: groupId);
    return response.requireData.toList();
  }

  /// A new invite and its link, which the server shows only this once.
  /// A [placeholderId] makes it a personal invite, which works once.
  Future<CreatedInvite> create(
    String groupId, {
    required int expiresInHours,
    int? maxUses,
    String? placeholderId,
  }) async {
    final response = await _api.getInvitesApi().createInvite(
      groupId: groupId,
      createInviteRequest: CreateInviteRequest(
        (b) => b
          ..expiresInHours = expiresInHours
          ..maxUses = placeholderId == null ? maxUses : null
          ..placeholderId = placeholderId,
      ),
    );
    final created = response.requireData;
    return CreatedInvite(
      invite: created.invite,
      link: InviteLink(server: _server, token: created.token),
    );
  }

  Future<void> revoke(String groupId, String inviteId) =>
      _api.getInvitesApi().revokeInvite(groupId: groupId, inviteId: inviteId);

  /// Joins the group, then fetches it, so the app can open it.
  Future<JoinedGroup> accept(String token) async {
    final response = await _api.getInvitesApi().acceptInvite(
      inviteTokenRequest: InviteTokenRequest((b) => b..token = token),
    );
    final groupId = response.requireData.groupId;
    try {
      await _sync.syncAll();
    } on Exception {
      // Joined anyway; the next sync brings the group.
      return JoinedGroup(groupId, fetched: false);
    }
    return JoinedGroup(groupId, fetched: true);
  }
}

class CreatedInvite {
  const CreatedInvite({required this.invite, required this.link});

  final InviteResponse invite;
  final InviteLink link;
}

class JoinedGroup {
  const JoinedGroup(this.groupId, {required this.fetched});

  final String groupId;

  /// Whether the group is on the device yet.
  final bool fetched;
}

final invitesRepositoryProvider = Provider<InvitesRepository>(
  (ref) => InvitesRepository(
    ref.watch(apiProvider),
    ref.watch(serverUrlProvider)!,
    ref.watch(syncServiceProvider),
  ),
);

/// The group's open invites, fetched when shown.
final FutureProviderFamily<List<InviteResponse>, String> openInvitesProvider =
    FutureProvider.autoDispose.family(
      (ref, groupId) => ref.watch(invitesRepositoryProvider).list(groupId),
    );

/// Shows what an invite leads to; asks the invite's server, which need
/// not be the app's, and without signing in.
class InvitePreviewer {
  /// Tests pass an adapter that answers the requests.
  InvitePreviewer([this._adapter]);

  final HttpClientAdapter? _adapter;

  Future<InvitePreviewResponse> preview(InviteLink link) async {
    final dio = Dio(
      BaseOptions(
        baseUrl: link.server.toString(),
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );
    if (_adapter case final adapter?) dio.httpClientAdapter = adapter;
    try {
      final response = await SchplittApi(dio: dio, interceptors: const [])
          .getInvitesApi()
          .previewInvite(
            inviteTokenRequest: InviteTokenRequest(
              (b) => b..token = link.token,
            ),
          );
      return response.requireData;
    } finally {
      dio.close();
    }
  }
}

final invitePreviewerProvider = Provider<InvitePreviewer>(
  (ref) => InvitePreviewer(),
);

/// What an invite leads to, from the invite's own server.
final FutureProviderFamily<InvitePreviewResponse, InviteLink>
invitePreviewProvider = FutureProvider.autoDispose.family(
  (ref, link) => ref.watch(invitePreviewerProvider).preview(link),
);
