/// Why [parseServerAddress] refused an input.
enum ServerAddressError {
  /// Not a URL with a host, or one with a query or fragment.
  invalid,

  /// `http://` where only `https://` is allowed.
  insecure,
}

/// The outcome of [parseServerAddress]: an address or why there is none.
sealed class ServerAddressResult {
  const ServerAddressResult();
}

final class ValidServerAddress extends ServerAddressResult {
  const ValidServerAddress(this.uri);

  /// Without a trailing slash, so API paths can be appended.
  final Uri uri;
}

final class InvalidServerAddress extends ServerAddressResult {
  const InvalidServerAddress(this.error);

  final ServerAddressError error;
}

/// Reads what a user typed as the server's address.
///
/// `schplitt.example.org` becomes `https://schplitt.example.org`. A path
/// stays, for servers below one (`https://example.org/schplitt`).
/// `http://` is refused unless [allowHttp], which development builds set
/// to reach a server on the computer.
ServerAddressResult parseServerAddress(
  String input, {
  required bool allowHttp,
}) {
  var text = input.trim();
  if (text.isEmpty) {
    return const InvalidServerAddress(ServerAddressError.invalid);
  }
  if (!text.contains('://')) text = 'https://$text';
  final uri = Uri.tryParse(text);
  if (uri == null ||
      uri.host.isEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      uri.userInfo.isNotEmpty) {
    return const InvalidServerAddress(ServerAddressError.invalid);
  }
  switch (uri.scheme) {
    case 'https':
      break;
    case 'http' when allowHttp:
      break;
    case 'http':
      return const InvalidServerAddress(ServerAddressError.insecure);
    default:
      return const InvalidServerAddress(ServerAddressError.invalid);
  }
  var path = uri.path;
  while (path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  return ValidServerAddress(uri.replace(path: path));
}
