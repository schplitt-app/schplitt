//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

import 'dart:async';

import 'package:built_value/json_object.dart';
import 'package:built_value/serializer.dart';
import 'package:dio/dio.dart';

import 'package:schplitt_api/src/api_util.dart';
import 'package:schplitt_api/src/model/date.dart';
import 'package:schplitt_api/src/model/entry_page_response.dart';
import 'package:schplitt_api/src/model/problem.dart';

class EntriesApi {
  final Dio _dio;

  final Serializers _serializers;

  const EntriesApi(this._dio, this._serializers);

  /// The group&#39;s expenses and payments together, newest first, page by page.
  ///
  ///
  /// Parameters:
  /// * [groupId] - The group's ID
  /// * [limit] - Entries per page, 1 to 200; 50 by default.
  /// * [cursor] - `nextCursor` of the previous page, asked for with the same filters.
  /// * [q] - Text an expense's title or note, or a payment's note, contains, ignoring case; up to 100 characters.
  /// * [category] - Only expenses of this category, or with `none` only those without one; either leaves payments out.
  /// * [member] - Only expenses this member paid or shares in, and payments they sent or received.
  /// * [from] - The first day to show; open if left out.
  /// * [to] - The last day to show; open if left out.
  /// * [cancelToken] - A [CancelToken] that can be used to cancel the operation
  /// * [headers] - Can be used to add additional headers to the request
  /// * [extras] - Can be used to add flags to the request
  /// * [validateStatus] - A [ValidateStatus] callback that can be used to determine request success based on the HTTP status of the response
  /// * [onSendProgress] - A [ProgressCallback] that can be used to get the send progress
  /// * [onReceiveProgress] - A [ProgressCallback] that can be used to get the receive progress
  ///
  /// Returns a [Future] containing a [Response] with a [EntryPageResponse] as data
  /// Throws [DioException] if API call or serialization fails
  Future<Response<EntryPageResponse>> listEntries({
    required String groupId,
    int? limit,
    String? cursor,
    String? q,
    String? category,
    String? member,
    Date? from,
    Date? to,
    CancelToken? cancelToken,
    Map<String, dynamic>? headers,
    Map<String, dynamic>? extra,
    ValidateStatus? validateStatus,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    final _path = r'/api/v1/groups/{groupId}/entries'.replaceAll(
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
      if (limit != null)
        r'limit': encodeQueryParameter(
          _serializers,
          limit,
          const FullType(int),
        ),
      if (cursor != null)
        r'cursor': encodeQueryParameter(
          _serializers,
          cursor,
          const FullType(String),
        ),
      if (q != null)
        r'q': encodeQueryParameter(_serializers, q, const FullType(String)),
      if (category != null)
        r'category': encodeQueryParameter(
          _serializers,
          category,
          const FullType(String),
        ),
      if (member != null)
        r'member': encodeQueryParameter(
          _serializers,
          member,
          const FullType(String),
        ),
      if (from != null)
        r'from': encodeQueryParameter(_serializers, from, const FullType(Date)),
      if (to != null)
        r'to': encodeQueryParameter(_serializers, to, const FullType(Date)),
    };

    final _response = await _dio.request<Object>(
      _path,
      options: _options,
      queryParameters: _queryParameters,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );

    EntryPageResponse? _responseData;

    try {
      final rawResponse = _response.data;
      _responseData = rawResponse == null
          ? null
          : _serializers.deserialize(
              rawResponse,
              specifiedType: const FullType(EntryPageResponse),
            ) as EntryPageResponse;
    } catch (error, stackTrace) {
      throw DioException(
        requestOptions: _response.requestOptions,
        response: _response,
        type: DioExceptionType.unknown,
        error: error,
        stackTrace: stackTrace,
      );
    }

    return Response<EntryPageResponse>(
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
