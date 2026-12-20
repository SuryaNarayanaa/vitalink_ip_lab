import 'package:frontend/core/config/app_properties.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:frontend/core/constants/strings.dart';
import 'package:frontend/core/auth/session_expiry_handler.dart';
import 'package:frontend/core/storage/secure_storage.dart';

enum ApiErrorKind {
  badRequest,
  unauthorized,
  forbidden,
  notFound,
  locked,
  gone,
  rateLimited,
  requestTooLarge,
  server,
  network,
  timeout,
  malformedResponse,
  deprecatedApi,
  unknown,
}

class ApiException implements Exception {
  ApiException(
    this.message, {
    this.statusCode,
    this.kind = ApiErrorKind.unknown,
    String? title,
    this.retryAfter,
    this.isDeprecatedApi = false,
    this.sunset,
    this.apiVersion,
    this.supportedVersions,
    Map<String, dynamic>? details,
  }) : details = details == null
           ? null
           : Map<String, dynamic>.unmodifiable(details),
       title = title ?? _defaultTitle(kind);

  final String message;
  final int? statusCode;
  final ApiErrorKind kind;
  final String title;
  final Duration? retryAfter;
  final bool isDeprecatedApi;
  final String? sunset;
  final String? apiVersion;
  final String? supportedVersions;
  final Map<String, dynamic>? details;

  bool get isConflict => statusCode == 409;

  Map<String, dynamic>? get conflictDetails => isConflict ? details : null;

  bool get canRetry =>
      kind == ApiErrorKind.network ||
      kind == ApiErrorKind.timeout ||
      kind == ApiErrorKind.rateLimited ||
      kind == ApiErrorKind.server;

  bool get shouldReturnToLogin =>
      kind == ApiErrorKind.unauthorized || kind == ApiErrorKind.locked;

  /// Authenticator-code failures stay on the challenge form.
  ///
  /// Prefers a structured `details.code` when the server sends one; falls back
  /// to the documented "Invalid TOTP code" message.
  bool get isInvalidTotpCode {
    final code = details?['code']?.toString().trim().toUpperCase();
    if (code == 'INVALID_TOTP') return true;
    return message.toLowerCase().contains('invalid totp');
  }

  String get actionLabel {
    if (shouldReturnToLogin) return AppCopy.text('text.back_to_login_78247cd6');
    if (canRetry) return AppCopy.label('Retry');
    return AppCopy.label('Dismiss');
  }

  static String _defaultTitle(ApiErrorKind kind) {
    switch (kind) {
      case ApiErrorKind.badRequest:
        return AppCopy.text('text.check_the_details_be987422');
      case ApiErrorKind.unauthorized:
        return AppCopy.text('text.session_expired_cc9faa82');
      case ApiErrorKind.forbidden:
        return AppCopy.text('text.access_not_allowed_c176c16e');
      case ApiErrorKind.notFound:
        return AppCopy.text('text.this_service_is_unavailable_b71365dc');
      case ApiErrorKind.locked:
        return AppCopy.text('text.account_temporarily_locked_93707e5a');
      case ApiErrorKind.gone:
        return AppCopy.text('text.this_sign_in_step_expired_87e4ad65');
      case ApiErrorKind.rateLimited:
        return AppCopy.text('text.please_slow_down_9ccfdf78');
      case ApiErrorKind.requestTooLarge:
        return AppCopy.text('text.file_or_request_too_large_f794fd38');
      case ApiErrorKind.server:
        return AppCopy.text('text.server_problem_fe957fbd');
      case ApiErrorKind.network:
        return AppCopy.text('text.cannot_reach_vitalink_eaed2779');
      case ApiErrorKind.timeout:
        return AppCopy.text('text.request_timed_out_819ad5');
      case ApiErrorKind.malformedResponse:
        return AppCopy.text('text.unexpected_server_response_1b5fca54');
      case ApiErrorKind.deprecatedApi:
        return AppCopy.text('text.app_update_needed_19a0e662');
      case ApiErrorKind.unknown:
        return AppCopy.text('text.something_went_wrong_76fc465e');
    }
  }

  @override
  String toString() => message;
}

class ApiConflictException extends ApiException {
  ApiConflictException(
    super.message, {
    required super.statusCode,
    super.apiVersion,
    super.supportedVersions,
    super.details,
  }) : super(
         kind: ApiErrorKind.unknown,
         title: AppCopy.text('text.changes_are_out_of_date_2fc3b0ab'),
       );
}

class _RefreshRejected implements Exception {
  const _RefreshRejected(this.cause);

  final Object cause;
}

/// Lightweight API client that attaches bearer tokens when available and
/// normalizes the backend's ApiResponse shape.
class ApiClient {
  ApiClient({Dio? dio, SecureStorage? secureStorage, String? baseUrl})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl ?? AppStrings.apiBaseUrl,
              connectTimeout: const Duration(seconds: 15),
              sendTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(seconds: 20),
            ),
          ),
      _secureStorage = secureStorage ?? SecureStorage() {
    _configureInterceptors();
  }

  final Dio _dio;
  final SecureStorage _secureStorage;
  static const int _maxGetRetries = 2;
  static const Duration _retryBaseDelay = Duration(milliseconds: 300);
  static const String _requiresAuthExtra = 'requiresAuth';
  static const String _skipAuthRefreshExtra = 'skipAuthRefresh';
  static const String _hasRetriedAfterRefreshExtra = 'hasRetriedAfterRefresh';
  Future<String>? _pendingRefresh;
  VoidCallback? _authorizationDeniedHandler;
  VoidCallback? _passwordChangeRequiredHandler;

  static const String passwordExpiredMessage =
      'Password has expired. Change your password before continuing.';
  static const String passwordChangeRequiredMessage =
      'Password change is required before continuing.';

  void setAuthorizationDeniedHandler(VoidCallback? handler) {
    _authorizationDeniedHandler = handler;
  }

  void setPasswordChangeRequiredHandler(VoidCallback? handler) {
    _passwordChangeRequiredHandler = handler;
  }

  void _notifyAuthorizationDenied() {
    final handler = _authorizationDeniedHandler;
    if (handler == null) return;
    try {
      handler();
    } catch (error) {
      _logDebug('Authorization-denied handler failed: $error');
    }
  }

  void _notifyPasswordChangeRequired() {
    final handler = _passwordChangeRequiredHandler;
    if (handler == null) return;
    try {
      handler();
    } catch (error) {
      _logDebug('Password-change-required handler failed: $error');
    }
  }

  static bool isPasswordChangeRequiredMessage(String? message) {
    final text = (message ?? '').trim();
    return text == passwordExpiredMessage ||
        text == passwordChangeRequiredMessage;
  }

  void _logDebug(String message) {
    if (kDebugMode) debugPrint(message);
  }

  void _configureInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final settings = AppProperties.instance;
          if (settings.hasAccount ||
              settings.explicitChoice ||
              settings.language != 'en') {
            options.headers['Accept-Language'] = settings.language;
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (_shouldHandleUnauthorized(error)) {
            try {
              final token = await _refreshAccessToken();
              final retryResponse = await _retryWithAccessToken(error, token);
              handler.resolve(retryResponse);
              return;
            } on _RefreshRejected catch (refreshError) {
              await SessionExpiryHandler.clearSessionAndRedirectToLogin();
              handler.next(_refreshFailureAsDio(error, refreshError.cause));
              return;
            } on DioException catch (refreshError) {
              if (refreshError
                      .requestOptions
                      .extra[_hasRetriedAfterRefreshExtra] ==
                  true) {
                if (refreshError.response?.statusCode == 401) {
                  await SessionExpiryHandler.clearSessionAndRedirectToLogin();
                }
                handler.next(refreshError);
                return;
              }
              handler.next(refreshError);
              return;
            } catch (refreshError) {
              handler.next(_refreshFailureAsDio(error, refreshError));
              return;
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  bool _shouldHandleUnauthorized(DioException error) {
    if (error.response?.statusCode != 401) return false;
    if (error.requestOptions.extra[_skipAuthRefreshExtra] == true) {
      return false;
    }
    if (error.requestOptions.extra[_hasRetriedAfterRefreshExtra] == true) {
      return false;
    }

    final requiresAuth = error.requestOptions.extra[_requiresAuthExtra] == true;
    final authHeader = error.requestOptions.headers['Authorization'];
    final hasAuthHeader = authHeader is String && authHeader.trim().isNotEmpty;
    return requiresAuth || hasAuthHeader;
  }

  Future<String> _refreshAccessToken() {
    return _pendingRefresh ??= _runRefreshAccessToken().whenComplete(
      () => _pendingRefresh = null,
    );
  }

  Future<String> _runRefreshAccessToken() async {
    final generationBefore = SecureStorage.authSessionGeneration;
    final refreshToken = await _secureStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      throw const _RefreshRejected('Refresh token is missing');
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        AppStrings.authRefreshPath,
        data: {'refresh_token': refreshToken},
        options: Options(
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          extra: const {_requiresAuthExtra: false, _skipAuthRefreshExtra: true},
        ),
      );
      final body = _normalizeResponse(response);
      final token = _firstString([
        body['token'],
        body['access_token'],
        body['accessToken'],
      ]);
      final rotatedRefreshToken = _firstString([
        body['refresh_token'],
        body['refreshToken'],
      ]);

      if (token == null || rotatedRefreshToken == null) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          message: AppCopy.text(
            'text.refresh_response_did_not_contain_valid_tokens_17a36bb9',
          ),
        );
      }

      final session = body['session'];
      final sessionMap = session is Map<String, dynamic>
          ? session
          : session is Map
          ? Map<String, dynamic>.from(session)
          : null;
      final saved = await _secureStorage.saveRefreshedTokensIfCurrent(
        expectedGeneration: generationBefore,
        token: token,
        refreshToken: rotatedRefreshToken,
        session: sessionMap,
      );
      if (!saved) {
        throw const _RefreshRejected('Session was cleared during refresh');
      }
      return token;
    } on DioException catch (e) {
      _logDebug('Session refresh failed: ${e.response?.statusCode ?? e.type}');
      if (_isConfirmedRefreshRejection(e)) throw _RefreshRejected(e);
      rethrow;
    } on ApiException catch (e) {
      if (_isExplicitInvalidRefreshTokenMessage(e.message)) {
        throw _RefreshRejected(e);
      }
      rethrow;
    }
  }

  bool _isConfirmedRefreshRejection(DioException error) {
    final statusCode = error.response?.statusCode;
    if (statusCode == 401 || statusCode == 403) return true;
    final data = error.response?.data;
    if (data is! Map) return false;
    return _isExplicitInvalidRefreshTokenMessage(
      '${data['message'] ?? data['error'] ?? ''}',
    );
  }

  bool _isExplicitInvalidRefreshTokenMessage(String message) {
    final normalized = message.toLowerCase();
    return normalized.contains('refresh token') &&
        (normalized.contains('invalid') ||
            normalized.contains('expired') ||
            normalized.contains('revoked'));
  }

  DioException _refreshFailureAsDio(
    DioException originalRequestError,
    Object cause,
  ) {
    if (cause is DioException) return cause;
    return DioException(
      requestOptions: originalRequestError.requestOptions,
      type: DioExceptionType.unknown,
      error: cause,
      message: AppCopy.text(
        'text.access_token_refresh_failed_value1_b40cbc9f',
        arguments: {'value1': (cause).toString()},
      ),
    );
  }

  Future<Response<dynamic>> _retryWithAccessToken(
    DioException error,
    String token,
  ) {
    final request = error.requestOptions;
    final headers = Map<String, dynamic>.from(request.headers);
    headers['Authorization'] = 'Bearer $token';
    final extra = Map<String, dynamic>.from(request.extra);
    extra[_hasRetriedAfterRefreshExtra] = true;

    // FormData streams are single-use after finalize; clone for the 401 retry.
    final data = request.data is FormData
        ? (request.data as FormData).clone()
        : request.data;

    return _dio.fetch<dynamic>(
      request.copyWith(headers: headers, extra: extra, data: data),
    );
  }

  Options _buildRequestOptions({
    required Map<String, String> headers,
    required bool requiresAuth,
  }) {
    return Options(headers: headers, extra: {_requiresAuthExtra: requiresAuth});
  }

  Future<Response<Map<String, dynamic>>> _sendWithRetry(
    Future<Response<Map<String, dynamic>>> Function() send, {
    bool retryOnFailure = false,
  }) async {
    var attempt = 0;
    while (true) {
      try {
        return await send();
      } on DioException catch (e) {
        final shouldRetry =
            retryOnFailure &&
            attempt < _maxGetRetries &&
            _isTransientFailure(e);
        if (!shouldRetry) rethrow;

        attempt++;
        final exponential = Duration(
          milliseconds: _retryBaseDelay.inMilliseconds * (1 << (attempt - 1)),
        );
        final fromHeader = _parseRetryAfter(
          e.response?.headers.value('retry-after'),
        );
        // Prefer Retry-After when present, but never exceed exponential backoff cap * 4.
        final maxWait = Duration(milliseconds: exponential.inMilliseconds * 4);
        Duration wait = exponential;
        if (fromHeader != null) {
          wait = fromHeader > maxWait ? maxWait : fromHeader;
          if (wait < Duration.zero) wait = Duration.zero;
        }
        _logDebug(
          'Transient API failure. Retrying in ${wait.inMilliseconds}ms (attempt $attempt/$_maxGetRetries)',
        );
        await Future.delayed(wait);
      }
    }
  }

  bool _isTransientFailure(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return true;
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode ?? 0;
        return code == 429 || code >= 500;
      case DioExceptionType.badCertificate:
      case DioExceptionType.cancel:
      case DioExceptionType.unknown:
        return false;
    }
  }

  Future<Map<String, dynamic>> post(
    String path, {
    void Function(int sent, int total)? onSendProgress,
    Object? data,
    bool authenticated = true,
    Map<String, String>? extraHeaders,
  }) async {
    try {
      // FormData must not force application/json — Dio sets multipart boundary.
      final headers = await _buildHeaders(
        includeAuth: authenticated,
        includeJsonContentType: data is! FormData,
      );
      if (extraHeaders != null) headers.addAll(extraHeaders);
      final response = await _sendWithRetry(
        () => _dio.post<Map<String, dynamic>>(
          path,
          data: data,
          onSendProgress: onSendProgress,
          options: _buildRequestOptions(
            headers: headers,
            requiresAuth: authenticated,
          ),
        ),
      );
      return _normalizeResponse(response);
    } on DioException catch (e) {
      throw _apiExceptionFromDio(e);
    }
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool authenticated = true,
  }) async {
    try {
      final headers = await _buildHeaders(includeAuth: authenticated);
      _logDebug('GET Request to: $path');
      final response = await _sendWithRetry(
        () => _dio.get<Map<String, dynamic>>(
          path,
          queryParameters: queryParameters,
          options: _buildRequestOptions(
            headers: headers,
            requiresAuth: authenticated,
          ),
        ),
        retryOnFailure: true,
      );
      _logDebug('GET Response status: ${response.statusCode}');
      return _normalizeResponse(response);
    } on DioException catch (e) {
      throw _apiExceptionFromDio(e, fallbackMessage: _extractMessage(e));
    }
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? data,
    bool authenticated = true,
    Map<String, String>? extraHeaders,
  }) async {
    try {
      final headers = await _buildHeaders(includeAuth: authenticated);
      if (extraHeaders != null) headers.addAll(extraHeaders);
      _logDebug('PUT Request to: $path');
      final response = await _sendWithRetry(
        () => _dio.put<Map<String, dynamic>>(
          path,
          data: data,
          options: _buildRequestOptions(
            headers: headers,
            requiresAuth: authenticated,
          ),
        ),
      );
      _logDebug('PUT Response status: ${response.statusCode}');
      return _normalizeResponse(response);
    } on DioException catch (e) {
      throw _apiExceptionFromDio(e);
    }
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? data,
    bool authenticated = true,
  }) async {
    try {
      final headers = await _buildHeaders(includeAuth: authenticated);
      final response = await _sendWithRetry(
        () => _dio.patch<Map<String, dynamic>>(
          path,
          data: data,
          options: _buildRequestOptions(
            headers: headers,
            requiresAuth: authenticated,
          ),
        ),
      );
      return _normalizeResponse(response);
    } on DioException catch (e) {
      throw _apiExceptionFromDio(e);
    }
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? data,
    bool authenticated = true,
  }) async {
    try {
      final headers = await _buildHeaders(includeAuth: authenticated);
      _logDebug('DELETE Request to: $path');
      final response = await _sendWithRetry(
        () => _dio.delete<Map<String, dynamic>>(
          path,
          data: data,
          options: _buildRequestOptions(
            headers: headers,
            requiresAuth: authenticated,
          ),
        ),
      );
      _logDebug('DELETE Response status: ${response.statusCode}');
      return _normalizeResponse(response);
    } on DioException catch (e) {
      throw _apiExceptionFromDio(e);
    }
  }

  /// Returns the full response body without stripping the `data` wrapper.
  /// Useful for paginated responses that include `pagination` alongside `data`.
  Future<Map<String, dynamic>> getRaw(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool authenticated = true,
  }) async {
    try {
      final headers = await _buildHeaders(includeAuth: authenticated);
      final response = await _sendWithRetry(
        () => _dio.get<Map<String, dynamic>>(
          path,
          queryParameters: queryParameters,
          options: _buildRequestOptions(
            headers: headers,
            requiresAuth: authenticated,
          ),
        ),
        retryOnFailure: true,
      );
      final statusCode = response.statusCode ?? 500;
      final body = response.data ?? <String, dynamic>{};
      if (statusCode >= 400 || body['success'] == false) {
        throw _apiExceptionFromResponse(response, body);
      }
      return body;
    } on DioException catch (e) {
      throw _apiExceptionFromDio(e, fallbackMessage: _extractMessage(e));
    }
  }

  Future<Map<String, String>> _buildHeaders({
    required bool includeAuth,
    bool includeJsonContentType = true,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (includeJsonContentType) {
      headers['Content-Type'] = 'application/json';
    }

    if (includeAuth) {
      final token = await _secureStorage.readToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
        _logDebug('Authorization header attached');
      }
    }
    return headers;
  }

  Map<String, dynamic> _normalizeResponse(
    Response<Map<String, dynamic>> response,
  ) {
    final statusCode = response.statusCode ?? 500;
    final body = response.data ?? <String, dynamic>{};

    if (statusCode >= 400 || body['success'] == false) {
      throw _apiExceptionFromResponse(response, body);
    }

    // Handle the backend's ApiResponse format with 'data' wrapper
    if (body.containsKey('data')) {
      final data = body['data'];
      if (data is Map<String, dynamic>) {
        return data;
      }
      if (data is List) {
        return {'items': data};
      }
      if (data == null) {
        return <String, dynamic>{};
      }
      throw ApiException(
        'Malformed response: unsupported data payload type',
        kind: ApiErrorKind.malformedResponse,
      );
    }

    if (body.isNotEmpty) return body;
    return <String, dynamic>{};
  }

  ApiException _apiExceptionFromDio(DioException e, {String? fallbackMessage}) {
    final response = e.response;
    if (response != null) {
      final body = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{
              if (response.data != null) 'message': response.data.toString(),
            };
      return _apiExceptionFromResponse(response, body);
    }

    final message = fallbackMessage ?? _extractMessage(e);
    final isTimeout =
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout;

    return ApiException(
      _sanitizeServerMessage(message),
      kind: isTimeout ? ApiErrorKind.timeout : ApiErrorKind.network,
      title: isTimeout
          ? AppCopy.text('text.request_timed_out_819ad5')
          : AppCopy.text('text.cannot_reach_vitalink_eaed2779'),
    );
  }

  ApiException _apiExceptionFromResponse(
    Response<dynamic> response,
    Map<String, dynamic> body,
  ) {
    final statusCode = response.statusCode ?? 500;
    final originalMessage = _firstString([
      body['message'],
      body['error'],
      body['detail'],
    ]);
    final details = _safeStructuredDetails(body);
    final serverMessage = AppProperties.instance.language == 'en'
        ? originalMessage
        : switch (details?['code'] ?? body['code']) {
            'INVALID_CREDENTIALS' => AppCopy.label('Invalid login ID or password.'),
            'INVALID_OTP' => AppCopy.label('Invalid verification code.'),
            _ => originalMessage == null ? null : AppCopy.label(originalMessage),
          };
    final isDeprecated = response.headers.value('deprecation') == 'true';
    final sunset = response.headers.value('sunset');
    final apiVersion = response.headers.value('x-api-version');
    final supportedVersions = response.headers.value(
      'x-api-supported-versions',
    );
    final retryAfter = _parseRetryAfter(response.headers.value('retry-after'));
    final hasApiRouteHint =
        body['data'] is Map &&
        ((body['data'] as Map).containsKey('current_base_path') ||
            (body['data'] as Map).containsKey('current_api_version'));

    if (isDeprecated && statusCode < 400) {
      return ApiException(
        AppCopy.label('This app is using an older API path. Please update the app or contact support.'),
        statusCode: statusCode,
        kind: ApiErrorKind.deprecatedApi,
        isDeprecatedApi: true,
        sunset: sunset,
        apiVersion: apiVersion,
        supportedVersions: supportedVersions,
      );
    }

    switch (statusCode) {
      case 400:
        return ApiException(
          _sanitizeServerMessage(
            serverMessage ?? AppCopy.label('The request has invalid or missing details.'),
          ),
          statusCode: statusCode,
          kind: ApiErrorKind.badRequest,
          apiVersion: apiVersion,
          supportedVersions: supportedVersions,
        );
      case 401:
        return ApiException(
          _sanitizeServerMessage(
            serverMessage ?? AppCopy.label('Your session has expired. Please sign in again.'),
          ),
          statusCode: statusCode,
          kind: ApiErrorKind.unauthorized,
          apiVersion: apiVersion,
          supportedVersions: supportedVersions,
          details: _safeStructuredDetails(body),
        );
      case 403:
        final sanitized = _sanitizeServerMessage(
          serverMessage ?? AppCopy.label('You do not have access to this action.'),
        );
        final exception = ApiException(
          sanitized,
          statusCode: statusCode,
          kind: ApiErrorKind.forbidden,
          apiVersion: apiVersion,
          supportedVersions: supportedVersions,
        );
        if (isPasswordChangeRequiredMessage(originalMessage) ||
            isPasswordChangeRequiredMessage(sanitized)) {
          if (!_isPasswordChangeRecoveryPath(response.requestOptions.path)) {
            _notifyPasswordChangeRequired();
          }
          return exception;
        }
        _notifyAuthorizationDenied();
        return exception;
      case 410:
        return ApiException(
          _sanitizeServerMessage(
            serverMessage ??
                AppCopy.label('This sign-in step expired. Return to login and try again.'),
          ),
          statusCode: statusCode,
          kind: ApiErrorKind.gone,
          apiVersion: apiVersion,
          supportedVersions: supportedVersions,
        );
      case 409:
        return ApiConflictException(
          _sanitizeServerMessage(
            serverMessage ??
                AppCopy.label('This record changed after you opened it. Review the latest version and try again.'),
          ),
          statusCode: statusCode,
          apiVersion: apiVersion,
          supportedVersions: supportedVersions,
          details: _safeStructuredDetails(body),
        );
      case 404:
        return ApiException(
          hasApiRouteHint
              ? AppCopy.label('This screen is calling an API route that is not available. Please update the app or contact support.')
              : _sanitizeServerMessage(
                  serverMessage ??
                      AppCopy.label('The requested record or service was not found.'),
                ),
          statusCode: statusCode,
          kind: ApiErrorKind.notFound,
          title: hasApiRouteHint
              ? AppCopy.text('text.api_route_not_found_c07f157f')
              : null,
          apiVersion: apiVersion,
          supportedVersions: supportedVersions,
        );
      case 413:
        return ApiException(
          _sanitizeServerMessage(
            serverMessage ??
                AppCopy.label('The selected file or request is larger than allowed.'),
          ),
          statusCode: statusCode,
          kind: ApiErrorKind.requestTooLarge,
          apiVersion: apiVersion,
          supportedVersions: supportedVersions,
        );
      case 423:
        return ApiException(
          _sanitizeServerMessage(
            serverMessage ??
                AppCopy.label('This account is temporarily locked because of repeated failed login attempts. Try again later or contact an administrator.'),
          ),
          statusCode: statusCode,
          kind: ApiErrorKind.locked,
          retryAfter: retryAfter,
          apiVersion: apiVersion,
          supportedVersions: supportedVersions,
        );
      case 429:
        return ApiException(
          _sanitizeServerMessage(
            serverMessage ??
                AppCopy.label('Too many attempts. Please wait before trying again.'),
          ),
          statusCode: statusCode,
          kind: ApiErrorKind.rateLimited,
          retryAfter: retryAfter,
          apiVersion: apiVersion,
          supportedVersions: supportedVersions,
        );
      default:
        if (statusCode >= 500) {
          return ApiException(
            _sanitizeServerMessage(
              serverMessage ??
                  AppCopy.label('The server could not complete the request. Please try again in a moment.'),
            ),
            statusCode: statusCode,
            kind: ApiErrorKind.server,
            apiVersion: apiVersion,
            supportedVersions: supportedVersions,
          );
        }
        return ApiException(
          _sanitizeServerMessage(serverMessage ?? AppCopy.label('Request failed')),
          statusCode: statusCode,
          kind: ApiErrorKind.unknown,
          apiVersion: apiVersion,
          supportedVersions: supportedVersions,
        );
    }
  }

  Map<String, dynamic>? _safeStructuredDetails(Map<String, dynamic> body) {
    final raw = body['details'] ?? body['data'];
    if (raw is! Map) return null;

    final safe = _copySafeMap(raw, depth: 0);
    return safe.isEmpty ? null : safe;
  }

  Map<String, dynamic> _copySafeMap(
    Map<dynamic, dynamic> source, {
    required int depth,
  }) {
    if (depth >= 5) return <String, dynamic>{};
    final result = <String, dynamic>{};
    for (final entry in source.entries) {
      final key = entry.key.toString();
      if (_isSensitiveDetailKey(key)) continue;
      final value = _copySafeValue(entry.value, depth: depth + 1);
      if (value != null) result[key] = value;
    }
    return result;
  }

  Object? _copySafeValue(Object? value, {required int depth}) {
    if (value == null || value is String || value is num || value is bool) {
      return value;
    }
    if (depth >= 5) return null;
    if (value is Map) return _copySafeMap(value, depth: depth);
    if (value is List) {
      return value
          .take(100)
          .map((item) => _copySafeValue(item, depth: depth + 1))
          .where((item) => item != null)
          .toList(growable: false);
    }
    return null;
  }

  bool _isSensitiveDetailKey(String key) {
    final normalized = key.toLowerCase();
    return normalized.contains('password') ||
        normalized.contains('token') ||
        normalized.contains('secret') ||
        normalized == 'stack' ||
        normalized == 'stack_trace' ||
        normalized == 'stacktrace';
  }

  String _extractMessage(DioException e) {
    final res = e.response;
    _logDebug('API Error - Status Code: ${res?.statusCode}');
    _logDebug('API Error - Response: ${res?.data}');
    _logDebug('API Error - Dio Type: ${e.type}');
    _logDebug('API Error - Dio Message: ${e.message}');

    if (res?.statusCode == 401) {
      _logDebug('Authentication failed - token may be invalid or expired');
    }

    if (res?.data is Map<String, dynamic>) {
      final map = res?.data as Map<String, dynamic>;
      if (map['message'] is String) {
        return _sanitizeServerMessage(map['message'] as String);
      }
      if (map['error'] is String) {
        return _sanitizeServerMessage(map['error'] as String);
      }
    }

    if (_isConnectionFailure(e)) {
      return _sanitizeServerMessage(
        AppCopy.label('Unable to reach the server. Check your internet connection and try again.'),
      );
    }

    return _sanitizeServerMessage(e.message);
  }

  String? _firstString(List<dynamic> values) {
    for (final value in values) {
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return null;
  }

  Duration? _parseRetryAfter(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final seconds = int.tryParse(raw.trim());
    if (seconds != null && seconds >= 0) {
      return Duration(seconds: seconds);
    }
    // RFC 7231 HTTP-date (IMF-fix), web-safe without dart:io HttpDate.
    final date = _parseHttpDate(raw.trim());
    if (date == null) return null;
    final diff = date.toUtc().difference(DateTime.now().toUtc());
    return diff.isNegative ? Duration.zero : diff;
  }

  /// Parses IMF-fix HTTP-date values such as `Sun, 06 Nov 1994 08:49:37 GMT`.
  DateTime? _parseHttpDate(String raw) {
    const months = {
      'jan': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4,
      'may': 5,
      'jun': 6,
      'jul': 7,
      'aug': 8,
      'sep': 9,
      'oct': 10,
      'nov': 11,
      'dec': 12,
    };
    final match = RegExp(
      r'^[A-Za-z]{3}, (\d{2}) ([A-Za-z]{3}) (\d{4}) (\d{2}):(\d{2}):(\d{2}) GMT$',
    ).firstMatch(raw);
    if (match == null) return null;
    final month = months[match.group(2)!.toLowerCase()];
    if (month == null) return null;
    try {
      return DateTime.utc(
        int.parse(match.group(3)!),
        month,
        int.parse(match.group(1)!),
        int.parse(match.group(4)!),
        int.parse(match.group(5)!),
        int.parse(match.group(6)!),
      );
    } catch (_) {
      return null;
    }
  }

  bool _isIncomingMessageQuerySetterError(String message) {
    final lower = message.toLowerCase();
    return lower.contains('cannot set property query') &&
        (lower.contains('incomingmessage') ||
            lower.contains('incommingmessage'));
  }

  String _sanitizeServerMessage(String? raw) {
    final message = (raw == null || raw.trim().isEmpty)
        ? AppCopy.label('Request failed')
        : raw;

    // Flutter Web often wraps CORS/TLS/DNS failures in this XHR onError text.
    if (_isBrowserXhrNetworkError(message)) {
      return AppCopy.text(
        'text.unable_to_reach_the_server_please_try_again_in_a_10ab68bb',
      );
    }

    if (_isIncomingMessageQuerySetterError(message)) {
      return AppCopy.text(
        'text.server_configuration_error_please_contact_suppor_90c935fd',
      );
    }
    return message;
  }

  bool _isConnectionFailure(DioException e) {
    final noResponse = e.response == null;
    final isConnectionType =
        e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout;
    if (isConnectionType && noResponse) return true;

    // Dio on web may surface these failures as unknown with an XHR onError message.
    final message = (e.message ?? '').toLowerCase();
    if (kIsWeb &&
        e.type == DioExceptionType.unknown &&
        (message.contains('xmlhttprequest onerror callback was called') ||
            message.contains('network layer'))) {
      return true;
    }
    return false;
  }

  bool _isPasswordChangeRecoveryPath(String path) {
    return path.contains('/auth/me') ||
        path.contains('/auth/change-password') ||
        path.contains('/auth/logout') ||
        path.contains('/auth/admin/mfa/totp');
  }

  bool _isBrowserXhrNetworkError(String message) {
    final lower = message.toLowerCase();
    return lower.contains('xmlhttprequest onerror callback was called') ||
        lower.contains('error on the network layer');
  }
}
