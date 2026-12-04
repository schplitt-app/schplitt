import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/api/api_failure.dart';

void main() {
  final request = RequestOptions(path: '/api/v1/groups');

  DioException withStatus(int status, [Object? data]) => DioException(
    requestOptions: request,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: request, statusCode: status, data: data),
  );

  test('statuses map to what the user is told', () {
    expect(apiFailureOf(withStatus(401)), ApiFailure.signedOut);
    expect(apiFailureOf(withStatus(403)), ApiFailure.forbidden);
    expect(apiFailureOf(withStatus(404)), ApiFailure.notFound);
    expect(apiFailureOf(withStatus(409)), ApiFailure.conflict);
    expect(apiFailureOf(withStatus(422)), ApiFailure.invalid);
    expect(apiFailureOf(withStatus(429)), ApiFailure.rateLimited);
    expect(apiFailureOf(withStatus(500)), ApiFailure.server);
  });

  test('no connection is offline', () {
    expect(
      apiFailureOf(
        DioException.connectionError(
          requestOptions: request,
          reason: 'refused',
        ),
      ),
      ApiFailure.offline,
    );
    expect(
      apiFailureOf(
        DioException.connectionTimeout(
          requestOptions: request,
          timeout: const Duration(seconds: 1),
        ),
      ),
      ApiFailure.offline,
    );
  });

  test('the problem code comes from the body', () {
    expect(
      problemCodeOf(withStatus(409, {'code': 'version_conflict'})),
      'version_conflict',
    );
    expect(problemCodeOf(withStatus(500)), isNull);
  });
}
