import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// The signed-in user's profile; asked again when someone else signs in.
final meProvider = FutureProvider<MeResponse>((ref) async {
  ref.watch(authControllerProvider.select((session) => session?.subject));
  final response = await ref.watch(apiProvider).getUsersApi().getMe();
  return response.requireData;
});

final profileEditorProvider = Provider<ProfileEditor>(ProfileEditor.new);

/// Changes the signed-in user's profile (ADR 0004). Needs the server: the
/// profile is not part of the offline store.
class ProfileEditor {
  ProfileEditor(this._ref);

  final Ref _ref;

  /// Changes the name or the default currency; `null` leaves one as it is.
  Future<MeResponse> update({
    String? displayName,
    String? defaultCurrency,
  }) async {
    final response = await _ref
        .read(apiProvider)
        .getUsersApi()
        .updateMe(
          updateMeRequest: UpdateMeRequest(
            (request) => request
              ..displayName = displayName
              ..defaultCurrency = defaultCurrency,
          ),
        );
    _ref.invalidate(meProvider);
    // The groups show the user's name as of the last pull.
    if (displayName != null) {
      unawaited(_ref.read(syncControllerProvider.notifier).sync());
    }
    return response.requireData;
  }
}

/// What deleting the account would do (ADR 0004); asked anew each time the
/// dialog opens.
final FutureProvider<AccountDeletionResponse> accountDeletionProvider =
    FutureProvider.autoDispose((ref) async {
      final response = await ref
          .watch(apiProvider)
          .getUsersApi()
          .getAccountDeletion();
      return response.requireData;
    });

final accountDeleterProvider = Provider<AccountDeleter>(AccountDeleter.new);

/// Deletes the signed-in user's account on the server.
class AccountDeleter {
  AccountDeleter(this._ref);

  final Ref _ref;

  /// Throws the API's error if the server refuses, e.g. `sole_owner`;
  /// nothing changes then. Afterwards the caller lets this device forget
  /// the account (`AuthController.accountDeleted`), once the form that
  /// asked is closed: forgetting it leaves the signed-in screens.
  Future<DeletedAccountResponse> delete() async {
    final response = await _ref.read(apiProvider).getUsersApi().deleteMe();
    return response.requireData;
  }
}
