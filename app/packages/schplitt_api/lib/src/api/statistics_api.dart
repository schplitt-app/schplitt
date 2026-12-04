//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

import 'dart:async';

import 'package:built_value/json_object.dart';
import 'package:built_value/serializer.dart';
import 'package:dio/dio.dart';

import 'package:schplitt_api/src/api_util.dart';
import 'package:schplitt_api/src/model/date.dart';
import 'package:schplitt_api/src/model/problem.dart';
import 'package:schplitt_api/src/model/statistics_response.dart';

class StatisticsApi {
  final Dio _dio;

  final Serializers _serializers;

  const StatisticsApi(this._dio, this._serializers);

  /// Where the group&#39;s money went, by category, month and member.
  ///
  ///
  /// Parameters:
  /// * [groupId] - The group's ID
  /// * [from] - The first day that counts; open if left out.
  /// * [to] - The last day that counts; open if left out.
  /// * [member] - Count only this member's shares, and only what they paid.
  /// * [category] - Count only this category's expenses, or with `none` only those without a category.
  /// * [cancelToken] - A [CancelToken] that can be used to cancel the operation
  /// * [headers] - Can be used to add additional headers to the request
  /// * [extras] - Can be used to add flags to the request
  /// * [validateStatus] - A [ValidateStatus] callback that can be used to determine request success based on the HTTP status of the response
  /// * [onSendProgress] - A [ProgressCallback] that can be used to get the send progress
  /// * [onReceiveProgress] - A [ProgressCallback] that can be used to get the receive progress
  ///
  /// Returns a [Future] containing a [Response] with a [StatisticsResponse] as data
  /// Throws [DioException] if API call or serialization fails
  Future<Response<StatisticsResponse>> getStatistics({
    required String groupId,
    Date? from,
    Date? to,
    String? member,
    String? category,
    CancelToken? cancelToken,
    Map<String, dynamic>? headers,
    Map<String, dynamic>? extra,
    ValidateStatus? validateStatus,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    final _path = r'/api/v1/groups/{groupId}/statistics'.replaceAll(
      '{'
      r'groupId'
      '}',
      encodeQueryParameter(
        _serializers,
        groupId,
        const FullType(String),
      ).toString(),
    );
    final _options = Options(
      method: r'GET',
      headers: <String, dynamic>{...?headers},
      extra: <String, dynamic>{
        'secure': <Map<String, String>>[
          {
            'type': 'apiKey',
            'name': 'session',
            'keyName': 'schplitt_session',
            'where': '',
          },
          {'type': 'http', 'scheme': 'bearer', 'name': 'bearer'},
        ],
        ...?extra,
      },
      validateStatus: validateStatus,
    );

    final _queryParameters = <String, dynamic>{
      if (from != null)
        r'from': encodeQueryParameter(_serializers, from, const FullType(Date)),
      if (to != null)
        r'to': encodeQueryParameter(_serializers, to, const FullType(Date)),
      if (member != null)
        r'member': encodeQueryParameter(
          _serializers,
          member,
          const FullType(String),
        ),
      if (category != null)
        r'category': encodeQueryParameter(
          _serializers,
          category,
          const FullType(String),
        ),
    };

    final _response = await _dio.request<Object>(
      _path,
      options: _options,
      queryParameters: _queryParameters,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );

    StatisticsResponse? _responseData;

    try {
      final rawResponse = _response.data;
      _responseData = rawResponse == null
          ? null
          : _serializers.deserialize(
              rawResponse,
              specifiedType: const FullType(StatisticsResponse),
            ) as StatisticsResponse;
    } catch (error, stackTrace) {
      throw DioException(
        requestOptions: _response.requestOptions,
        response: _response,
        type: DioExceptionType.unknown,
        error: error,
        stackTrace: stackTrace,
      );
    }

    return Response<StatisticsResponse>(
      data: _responseData,
      headers: _response.headers,
      isRedirect: _response.isRedirect,
      requestOptions: _response.requestOptions,
      redirects: _response.redirects,
      statusCode: _response.statusCode,
      statusMessage: _response.statusMessage,
      extra: _response.extra,
    );
  }
}
