import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/features/auth/domain/signed_up_link.dart';
import 'package:schplitt/features/invites/domain/invite_link.dart';

/// An invite link the user opened and has not dealt with yet.
@immutable
class OpenedInvite {
  const OpenedInvite(this.link);

  /// `null` if the link was cut off or is no invite link.
  final InviteLink? link;
}

/// The invite the invite page shows. It lives only in memory, so the token
/// is not stored anywhere; if the system ends the app while the user signs
/// in, they open the link again.
final openedInviteProvider =
    NotifierProvider<OpenedInviteController, OpenedInvite?>(
      OpenedInviteController.new,
    );

class OpenedInviteController extends Notifier<OpenedInvite?> {
  @override
  OpenedInvite? build() => null;

  void open(InviteLink? link) => state = OpenedInvite(link);

  void close() => state = null;
}

/// Links the system hands the app: the one it was started with, then any
/// opened while it runs. Tests replace it.
final incomingLinksProvider = Provider<Stream<Uri>>(
  (ref) => AppLinks().uriLinkStream,
);

const _inviteSchemes = {'https', 'http', 'schplitt'};

/// Opens the invite page for each incoming link (ADR 0004), or signs in
/// after signing up in the browser. Kept alive by the app.
final inviteLinkHandlerProvider = Provider<void>((ref) {
  final subscription = ref.watch(incomingLinksProvider).listen((uri) {
    // Invite links come as https (App Links) or schplitt; anything else,
    // such as the sign-in's redirect on iOS, is not for this handler.
    if (!_inviteSchemes.contains(uri.scheme.toLowerCase())) return;
    if (isSignedUpLink(uri)) {
      ref.read(routerProvider).go(Routes.signedUp);
      return;
    }
    // One of those that does not read as an invite was cut off on the way.
    ref
        .read(openedInviteProvider.notifier)
        .open(inviteLinkOf(uri, allowHttp: kDebugMode));
    ref.read(routerProvider).go(Routes.invite);
  });
  ref.onDispose(subscription.cancel);
});
