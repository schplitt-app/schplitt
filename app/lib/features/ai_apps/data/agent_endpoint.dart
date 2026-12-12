import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/api/api_client.dart';

/// Where the server describes its MCP endpoint for AI apps (RFC 9728,
/// ADR 0012).
const resourceMetadataPath = '/.well-known/oauth-protected-resource/mcp';

/// The MCP endpoint's address in [metadata], if it is an http(s) URL.
Uri? endpointOf(Object? metadata) {
  if (metadata case {'resource': final String resource}) {
    final uri = Uri.tryParse(resource);
    if (uri != null &&
        uri.hasAuthority &&
        (uri.isScheme('https') || uri.isScheme('http'))) {
      return uri;
    }
  }
  return null;
}

/// The address users add in Claude, Gemini or Le Chat; `null` if the
/// server offers none (`MCP=off`, older servers), offline or in guest
/// mode. Like the legal links, it never keeps the page from loading.
final FutureProvider<Uri?> agentEndpointProvider = FutureProvider.autoDispose((
  ref,
) async {
  try {
    final response = await ref
        .watch(apiProvider)
        .dio
        .get<Object?>(resourceMetadataPath);
    return endpointOf(response.data);
  } on DioException {
    return null;
  }
});
