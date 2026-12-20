import 'package:dio/dio.dart';
import 'package:schplitt/core/auth/auth_controller.dart';

/// Adds the access token to API requests. After a 401 it refreshes the
/// token and tries once more; a second 401 means the server no longer
/// accepts the session, which is then forgotten.
class BearerTokenInterceptor extends Interceptor {
  BearerTokenInterceptor({
    required this._accessToken,
    required this._onSessionRejected,
    required this._dio,
  });

  static const _retried = 'schplitt.retried';

  /// In a request's `extra`: the access token to send instead of the
  /// session's, for what needs one from a fresh sign-in. The session is
  /// neither refreshed nor forgotten if the server refuses it.
  static const tokenKey = 'schplitt.token';

  final Future<String> Function({bool force}) _accessToken;
  final Future<void> Function() _onSessionRejected;

  /// Sends the retry; the same client, so it passes this interceptor again.
  final Dio _dio;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[tokenKey] case final String token) {
      options.headers['Authorization'] = 'Bearer $token';
      return handler.next(options);
    }
    final force = options.extra[_retried] == true;
    try {
      final token = await _accessToken(force: force);
      options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    } on SignedOutException catch (error) {
      handler.reject(DioException(requestOptions: options, error: error));
    } on Exception catch (error) {
      // The identity provider could not be asked for a new token.
      handler.reject(
        DioException.connectionError(
          requestOptions: options,
          reason: 'token refresh failed',
          error: error,
        ),
      );
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    if (err.response?.statusCode != 401 || options.extra[tokenKey] != null) {
      return handler.next(err);
    }
    if (options.extra[_retried] == true) {
      await _onSessionRejected();
      return handler.next(err.copyWith(error: const SignedOutException()));
    }
    try {
      final response = await _dio.fetch<dynamic>(
        options.copyWith(extra: {...options.extra, _retried: true}),
      );
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}
