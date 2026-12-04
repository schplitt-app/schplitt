import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// The address answers, but not as a Schplitt server.
class NotSchplittServerException implements Exception {
  const NotSchplittServerException();
}

/// Asks a server where its app signs in (`GET /api/v1/auth-config`).
class AuthConfigClient {
  /// Tests pass an adapter that answers the requests.
  AuthConfigClient([this._adapter]);

  final HttpClientAdapter? _adapter;

  /// Throws [NotSchplittServerException] if [server] answers with
  /// something else, and a [DioException] if it cannot be reached or
  /// fails.
  Future<AuthConfigResponse> fetch(Uri server) async {
    final dio = Dio(
      BaseOptions(
        baseUrl: server.toString(),
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );
    if (_adapter case final adapter?) dio.httpClientAdapter = adapter;
    final api = SchplittApi(dio: dio, interceptors: const []);
    try {
      final response = await api.getAuthApi().getAuthConfig();
      final config = response.data;
      if (config == null || config.scopes.isEmpty) {
        throw const NotSchplittServerException();
      }
      return config;
    } on DioException catch (error) {
      if (_isSomethingElse(error)) throw const NotSchplittServerException();
      rethrow;
    } finally {
      dio.close();
    }
  }

  /// Unknown path, or a body that is not our JSON. Server errors and rate
  /// limits are a Schplitt server having trouble, not a wrong address.
  static bool _isSomethingElse(DioException error) => switch (error.type) {
    DioExceptionType.badResponse => switch (error.response?.statusCode) {
      404 || 405 || 406 || 410 => true,
      _ => false,
    },
    DioExceptionType.unknown => error.response != null,
    _ => false,
  };
}

final authConfigClientProvider = Provider<AuthConfigClient>(
  (ref) => AuthConfigClient(),
);
