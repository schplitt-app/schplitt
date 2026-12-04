import 'package:flutter/foundation.dart';
import 'package:schplitt/core/settings/server_address.dart';

/// An invite to a group on [server] (ADR 0004).
@immutable
class InviteLink {
  const InviteLink({required this.server, required this.token});

  /// Without a trailing slash, like the app's own server address.
  final Uri server;

  /// Only ever sent in request bodies, never in a URL.
  final String token;

  /// The link to share: `<server>/invite#<token>`, which the web app
  /// opens, and Android the app for the domain it vouches for.
  Uri get shared => Uri.parse('$server/invite#$token');

  @override
  bool operator ==(Object other) =>
      other is InviteLink && other.server == server && other.token == token;

  @override
  int get hashCode => Object.hash(server, token);

  // Keeps the token out of logs and error reports.
  @override
  String toString() => 'InviteLink($server)';
}

/// The server's tokens are 43 URL-safe characters; it takes up to 128.
final _token = RegExp(r'^[A-Za-z0-9_-]{1,128}$');

/// The first link in a text, e.g. a chat message with the link at its end.
final _linkInText = RegExp(r'(?:https?|schplitt)://\S+', caseSensitive: false);

/// What may follow the token in a text: a full stop, a closing bracket or
/// quote and the like, never part of a token.
final _afterToken = RegExp(r'[^A-Za-z0-9_-]+$');

/// Reads an invite link: `<server>/invite#<token>` as the web app shares
/// it, or `schplitt://invite?server=<server>#<token>` from its invite page.
/// In a pasted text, the first link counts. `null` if there is no valid
/// link; `http://` servers only if [allowHttp].
InviteLink? parseInviteLink(String text, {required bool allowHttp}) {
  final match = _linkInText.firstMatch(text);
  if (match == null) return null;
  final uri = Uri.tryParse(match[0]!.replaceFirst(_afterToken, ''));
  if (uri == null) return null;
  return inviteLinkOf(uri, allowHttp: allowHttp);
}

/// Like [parseInviteLink], for a link the system handed over.
InviteLink? inviteLinkOf(Uri uri, {required bool allowHttp}) {
  final token = uri.fragment;
  if (!_token.hasMatch(token)) return null;

  final String address;
  switch (uri.scheme.toLowerCase()) {
    case 'schplitt':
      if (uri.host != 'invite' || uri.path.isNotEmpty) return null;
      final server = uri.queryParameters['server'];
      if (server == null) return null;
      address = server;
    case 'https' || 'http':
      final segments = uri.pathSegments;
      if (segments.isEmpty || segments.last != 'invite' || uri.hasQuery) {
        return null;
      }
      address = Uri(
        scheme: uri.scheme,
        userInfo: uri.userInfo,
        host: uri.host,
        port: uri.hasPort ? uri.port : null,
        pathSegments: segments.sublist(0, segments.length - 1),
      ).toString();
    default:
      return null;
  }

  return switch (parseServerAddress(address, allowHttp: allowHttp)) {
    ValidServerAddress(:final uri) => InviteLink(server: uri, token: token),
    InvalidServerAddress() => null,
  };
}
