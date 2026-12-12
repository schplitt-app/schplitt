import 'package:dio/dio.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// What went wrong with an API call, as far as the user is concerned.
enum ApiFailure {
  /// No connection to the server (or to the identity provider).
  offline,
  signedOut,
  forbidden,
  notFound,
  conflict,
  invalid,
  rateLimited,
  server,
}

/// Classifies an error thrown by an API call.
ApiFailure apiFailureOf(Object error) {
  if (error is SignedOutException) return ApiFailure.signedOut;
  if (error is! DioException) return ApiFailure.server;
  if (error.error is SignedOutException) return ApiFailure.signedOut;
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
    case DioExceptionType.connectionError:
      return ApiFailure.offline;
    case DioExceptionType.badCertificate:
    case DioExceptionType.cancel:
    case DioExceptionType.badResponse:
    case DioExceptionType.unknown:
      break;
  }
  return apiFailureOfStatus(error.response?.statusCode);
}

/// Classifies an HTTP status the server answered with, e.g. the `status`
/// of a refused mutation.
ApiFailure apiFailureOfStatus(int? status) {
  return switch (status) {
    401 => ApiFailure.signedOut,
    403 => ApiFailure.forbidden,
    404 || 410 => ApiFailure.notFound,
    409 => ApiFailure.conflict,
    400 || 413 || 415 || 422 => ApiFailure.invalid,
    429 => ApiFailure.rateLimited,
    _ => ApiFailure.server,
  };
}

/// The problem's `code` (RFC 9457), e.g. `version_conflict`, if the server
/// sent one.
String? problemCodeOf(Object error) {
  if (error is! DioException) return null;
  final data = error.response?.data;
  if (data is Map && data['code'] is String) return data['code'] as String;
  return null;
}

/// A message for the user about [error]: the problem's own for codes the
/// app knows, otherwise one for its kind.
String apiFailureMessage(AppLocalizations l10n, Object error) =>
    problemCodeText(l10n, problemCodeOf(error)) ??
    apiFailureText(l10n, apiFailureOf(error));

/// The app's own message for a problem's `code`, if it has one.
String? problemCodeText(AppLocalizations l10n, String? code) => switch (code) {
  'last_owner' => l10n.errorLastOwner,
  'base_currency_locked' => l10n.errorBaseCurrencyLocked,
  'group_full' => l10n.errorGroupFull,
  'too_many_groups' => l10n.errorTooManyGroups,
  'too_many_invites' => l10n.errorTooManyInvites,
  'too_many_ai_clients' => l10n.errorTooManyAiClients,
  'account_pending' => l10n.errorAccountPending,
  'exchange_rate_required' => l10n.errorExchangeRateRequired,
  'invalid_paypal_me' => l10n.payeePaypalInvalid,
  'invalid_iban' => l10n.payeeIbanInvalid,
  'invalid_account_holder' => l10n.payeeHolderInvalid,
  'holder_without_iban' => l10n.payeeHolderWithoutIban,
  'invalid_wero' => l10n.payeeWeroInvalid,
  _ => null,
};

/// A message for the user about [failure].
String apiFailureText(AppLocalizations l10n, ApiFailure failure) =>
    switch (failure) {
      ApiFailure.offline => l10n.errorOffline,
      ApiFailure.signedOut => l10n.errorSignedOut,
      ApiFailure.forbidden => l10n.errorForbidden,
      ApiFailure.notFound => l10n.errorNotFound,
      ApiFailure.conflict => l10n.errorConflict,
      ApiFailure.invalid => l10n.errorInvalid,
      ApiFailure.rateLimited => l10n.errorRateLimited,
      ApiFailure.server => l10n.errorServer,
    };
