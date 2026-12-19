import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/auth/auth_config_client.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// How users add and manage passkeys at the identity provider (ADR 0002).
class PasskeyOptions {
  const PasskeyOptions({required this.parameters, required this.manageUrl});

  /// What [config] offers; `null` if the server lets nobody add passkeys.
  static PasskeyOptions? of(AuthConfigResponse config) {
    final parameters = config.addPasskeyParameters?.toMap();
    if (parameters == null || parameters.isEmpty) return null;
    final issuer = config.issuer.endsWith('/')
        ? config.issuer.substring(0, config.issuer.length - 1)
        : config.issuer;
    return PasskeyOptions(
      parameters: parameters,
      // `kc_action` is Keycloak's, whose account page is below the issuer.
      manageUrl: parameters.containsKey('kc_action')
          ? Uri.tryParse('$issuer/account/account-security/signing-in')
          : null,
    );
  }

  /// Added to the authorization request.
  final Map<String, String> parameters;

  /// The provider's page to rename and delete passkeys, if it is known.
  final Uri? manageUrl;
}

/// `null` if the server offers no passkeys, offline or in guest mode. Like
/// the legal links, it never keeps the page from loading.
final FutureProvider<PasskeyOptions?> passkeyOptionsProvider =
    FutureProvider.autoDispose((ref) async {
      final server = ref.watch(serverUrlProvider);
      if (server == null) return null;
      try {
        final config = await ref.watch(authConfigClientProvider).fetch(server);
        return PasskeyOptions.of(config);
      } on DioException {
        return null;
      } on NotSchplittServerException {
        return null;
      }
    });

/// The user's passkeys, oldest first, read from the server when shown;
/// `null` if it cannot tell or does not answer.
final FutureProvider<List<PasskeyResponse>?> passkeysProvider =
    FutureProvider.autoDispose((ref) async {
      try {
        final response = await ref
            .watch(apiProvider)
            .getUsersApi()
            .listPasskeys();
        return response.data?.toList();
      } on DioException {
        return null;
      }
    });
