import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/auth/auth_config_client.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// What users can change about signing in at the identity provider (ADR
/// 0002). Each is the parameters for the authorization request that leads
/// there, or `null` if the server does not offer it.
@immutable
class SecurityOptions {
  const SecurityOptions({
    this.addPasskey,
    this.changePassword,
    this.changeEmail,
    this.addTotp,
    this.accountPage,
    this.credentialsPage,
  });

  /// What [config] offers; `null` if there is nothing.
  static SecurityOptions? of(AuthConfigResponse config) {
    final issuer = config.issuer.endsWith('/')
        ? config.issuer.substring(0, config.issuer.length - 1)
        : config.issuer;
    final addPasskey = _parameters(config.addPasskeyParameters?.toMap());
    final addTotp = _parameters(config.addTotpParameters?.toMap());
    final options = SecurityOptions(
      addPasskey: addPasskey,
      changePassword: _parameters(config.changePasswordParameters?.toMap()),
      changeEmail: _parameters(config.changeEmailParameters?.toMap()),
      addTotp: addTotp,
      accountPage: switch (config.accountUrl) {
        final url? => Uri.tryParse(url),
        null => null,
      },
      // `kc_action` is Keycloak's, whose account page is below the issuer.
      credentialsPage:
          [
            addPasskey,
            addTotp,
          ].any((parameters) => parameters?.containsKey('kc_action') ?? false)
          ? Uri.tryParse('$issuer/account/account-security/signing-in')
          : null,
    );
    return options._isEmpty ? null : options;
  }

  static Map<String, String>? _parameters(Map<String, String>? parameters) =>
      parameters == null || parameters.isEmpty ? null : parameters;

  final Map<String, String>? addPasskey;
  final Map<String, String>? changePassword;
  final Map<String, String>? changeEmail;
  final Map<String, String>? addTotp;

  /// The provider's page for the rest, if the server names it.
  final Uri? accountPage;

  /// Keycloak's page for passkeys and authenticator apps, for those the
  /// lists do not show.
  final Uri? credentialsPage;

  bool get _isEmpty =>
      addPasskey == null &&
      changePassword == null &&
      changeEmail == null &&
      addTotp == null &&
      accountPage == null;
}

/// `null` if the server offers nothing, offline or in guest mode. Like
/// the legal links, it never keeps the page from loading.
final FutureProvider<SecurityOptions?> securityOptionsProvider =
    FutureProvider.autoDispose((ref) async {
      final server = ref.watch(serverUrlProvider);
      if (server == null) return null;
      try {
        final config = await ref.watch(authConfigClientProvider).fetch(server);
        return SecurityOptions.of(config);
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

/// Every login provider of the server, such as Google, with the user's
/// account there; `null` if the server cannot tell or does not answer.
final FutureProvider<List<LinkedAccountResponse>?> linkedAccountsProvider =
    FutureProvider.autoDispose((ref) async {
      try {
        final response = await ref
            .watch(apiProvider)
            .getUsersApi()
            .listLinkedAccounts();
        return response.data?.toList();
      } on DioException {
        return null;
      }
    });

/// The user's password and authenticator apps; `null` if the server cannot
/// tell or does not answer.
final FutureProvider<SignInMethodsResponse?> signInMethodsProvider =
    FutureProvider.autoDispose((ref) async {
      try {
        final response = await ref
            .watch(apiProvider)
            .getUsersApi()
            .getSignInMethods();
        return response.data;
      } on DioException {
        return null;
      }
    });
