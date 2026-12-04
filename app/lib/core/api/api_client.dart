import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/api/bearer_token_interceptor.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// The generated client (`packages/schplitt_api`) for the chosen server,
/// sending the signed-in user's access token. Without a server, in guest
/// mode (ADR 0007), every request fails as if offline, so what is built
/// on it still works on the device.
final apiProvider = Provider<SchplittApi>((ref) {
  final server = ref.watch(serverUrlProvider);
  if (server == null) {
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.reject(
            DioException.connectionError(
              requestOptions: options,
              reason: 'no server chosen',
            ),
          ),
        ),
      );
    ref.onDispose(dio.close);
    return SchplittApi(dio: dio, interceptors: const []);
  }
  // A new client, and so fresh data in everything built on it, whenever
  // someone signs in or out: nothing of one user is shown to the next.
  ref.watch(authControllerProvider.select((session) => session != null));
  final auth = ref.read(authControllerProvider.notifier);
  final dio = Dio(
    BaseOptions(
      baseUrl: server.toString(),
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  dio.interceptors.add(
    BearerTokenInterceptor(
      accessToken: auth.accessToken,
      onSessionRejected: auth.forget,
      dio: dio,
    ),
  );
  ref.onDispose(dio.close);
  return SchplittApi(dio: dio, interceptors: const []);
});

extension RequireData<T> on Response<T> {
  /// The body; a 2xx without one counts as a server error.
  T get requireData =>
      data ??
      (throw DioException.badResponse(
        statusCode: statusCode ?? 0,
        requestOptions: requestOptions,
        response: this,
      ));
}
