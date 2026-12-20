import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/api/bearer_token_interceptor.dart';
import 'package:schplitt/core/auth/auth_controller.dart';

import '../../helpers/fake_http.dart';

void main() {
  late Dio dio;
  late List<bool> tokenRequests;
  late int rejections;
  var refreshed = 0;

  Future<String> accessToken({bool force = false}) async {
    tokenRequests.add(force);
    if (force) refreshed++;
    return 'token-$refreshed';
  }

  FakeHttp serve(ResponseBody Function(RequestOptions) handle) {
    final http = FakeHttp(handle);
    dio = Dio(BaseOptions(baseUrl: 'https://schplitt.example'))
      ..httpClientAdapter = http;
    dio.interceptors.add(
      BearerTokenInterceptor(
        accessToken: accessToken,
        onSessionRejected: () async => rejections++,
        dio: dio,
      ),
    );
    return http;
  }

  setUp(() {
    tokenRequests = [];
    rejections = 0;
    refreshed = 0;
  });

  test('sends the access token', () async {
    final http = serve((_) => jsonResponse({'ok': true}));

    await dio.get<void>('/api/v1/me');

    expect(http.requests.single.headers['Authorization'], 'Bearer token-0');
    expect(tokenRequests, [false]);
  });

  test('a token of its own stays apart from the session', () async {
    final http = serve((_) => jsonResponse({'status': 401}, status: 401));

    await expectLater(
      dio.delete<void>(
        '/api/v1/me/linked-accounts/google',
        options: Options(extra: {BearerTokenInterceptor.tokenKey: 'fresh'}),
      ),
      throwsA(isA<DioException>()),
    );

    expect(http.requests.single.headers['Authorization'], 'Bearer fresh');
    expect(tokenRequests, isEmpty);
    expect(rejections, 0);
  });

  test('after a 401 it refreshes the token and tries again', () async {
    final http = serve(
      (options) => options.headers['Authorization'] == 'Bearer token-0'
          ? jsonResponse({'status': 401}, status: 401)
          : jsonResponse({'ok': true}),
    );

    final response = await dio.get<Map<String, dynamic>>('/api/v1/me');

    expect(response.data, {'ok': true});
    expect(http.requests, hasLength(2));
    expect(http.requests.last.headers['Authorization'], 'Bearer token-1');
    expect(tokenRequests, [false, true]);
    expect(rejections, 0);
  });

  test('a second 401 forgets the session', () async {
    serve((_) => jsonResponse({'status': 401}, status: 401));

    final error = await dio
        .get<void>('/api/v1/me')
        .then<Object?>((_) => null, onError: (Object e) => e);

    expect(rejections, 1);
    expect(apiFailureOf(error!), ApiFailure.signedOut);
  });

  test('other errors pass through untouched', () async {
    final http = serve((_) => jsonResponse({'status': 403}, status: 403));

    final error = await dio
        .get<void>('/api/v1/groups/x')
        .then<Object?>((_) => null, onError: (Object e) => e);

    expect(apiFailureOf(error!), ApiFailure.forbidden);
    expect(http.requests, hasLength(1));
  });

  test('without a session the request is not sent', () async {
    final http = serve((_) => jsonResponse({'ok': true}));
    dio.interceptors
      ..clear()
      ..add(
        BearerTokenInterceptor(
          accessToken: ({force = false}) =>
              Future.error(const SignedOutException()),
          onSessionRejected: () async {},
          dio: dio,
        ),
      );

    final error = await dio
        .get<void>('/api/v1/me')
        .then<Object?>((_) => null, onError: (Object e) => e);

    expect(http.requests, isEmpty);
    expect(apiFailureOf(error!), ApiFailure.signedOut);
  });
}
