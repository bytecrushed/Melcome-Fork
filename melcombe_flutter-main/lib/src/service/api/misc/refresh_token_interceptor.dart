import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:melcombe/src/models/login.dart';
import 'package:melcombe/src/service/api/misc/constants.dart';
import 'package:melcombe/src/service/api/misc/interceptor.dart';
import 'package:melcombe/src/service/cache/sdk_shared_preferences_impl.dart';

class RefreshTokenInterceptor extends Interceptor {
  static final RefreshTokenInterceptor _instance =
      RefreshTokenInterceptor._internal();
  factory RefreshTokenInterceptor() => _instance;
  RefreshTokenInterceptor._internal();

  /// Service for handling token refresh logic
  final RefreshTokenService _refreshTokenService = RefreshTokenService();

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _attachAccessToken(options);
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (_isAccessTokenExpiredError(err)) {
      await _handleExpiredAccessToken(err, handler);
      return;
    }

    _handleNetworkErrors(err, handler);
  }

  /// Attaches access token to request headers if available
  void _attachAccessToken(RequestOptions options) {
    final storedLogin = SDKSharedPreferencesImpl().getString('loginModel');
    LoginModel? loginModel;
    if (storedLogin != null) {
      loginModel = LoginModel.fromJson(storedLogin);
    }

    if (loginModel != null) {
      options.headers['Authorization'] = 'Bearer ${loginModel.accessToken}';
    }
  }

  /// Checks if the error is due to an expired access token
  bool _isAccessTokenExpiredError(DioException err) {
    return err.response?.statusCode == 403 &&
        err.response?.data is Map &&
        err.response?.data["detail"] == "Token is invalid or expired";
  }

  /// Handles expired access token by attempting to refresh it
  Future<void> _handleExpiredAccessToken(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    try {
      final refreshResult = await _refreshTokenService.refreshToken();

      if (refreshResult.success) {
        await _retryOriginalRequest(err, handler);
      } else if (refreshResult.isRefreshTokenExpired) {
        await _handleExpiredRefreshToken(handler);
      } else {
        // Refresh failed for other reasons, pass the original error
        handler.next(err);
      }
    } catch (e) {
      // If refresh fails, pass the original error
      handler.next(err);
    }
  }

  /// Retries the original request with new access token
  Future<void> _retryOriginalRequest(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    try {
      final retryRequest = err.requestOptions;
      final storedLogin = SDKSharedPreferencesImpl().getString('loginModel');
      LoginModel? loginModel;
      if (storedLogin != null) {
        loginModel = LoginModel.fromJson(storedLogin);
      }

      if (loginModel == null) {
        handler.next(err);
        return;
      }

      retryRequest.headers['Authorization'] =
          'Bearer ${loginModel.accessToken}';

      // Create a new Dio instance for retry to avoid interceptor loops
      final dio = _createDioForRetry();

      // Use request method to properly handle the request with body
      final response = await dio.request(
        retryRequest.uri.toString(),
        data: retryRequest.data,
        queryParameters: retryRequest.queryParameters,
        options: Options(
          method: retryRequest.method,
          headers: retryRequest.headers,
          responseType: retryRequest.responseType,
          contentType: retryRequest.contentType,
          validateStatus: retryRequest.validateStatus,
          receiveTimeout: retryRequest.receiveTimeout,
          sendTimeout: retryRequest.sendTimeout,
          extra: retryRequest.extra,
        ),
      );

      handler.resolve(response);
    } catch (e) {
      if (e is DioException) {
        handler.next(e);
      } else {
        handler.next(err);
      }
    }
  }

  /// Creates a Dio instance for retry requests
  Dio _createDioForRetry() {
    return Dio()..interceptors.addAll([ApiInterceptor()]);
  }

  /// Handles expired refresh token by logging out the user
  Future<void> _handleExpiredRefreshToken(
    ErrorInterceptorHandler handler,
  ) async {
    // Clear user data and navigate to login
    await SDKSharedPreferencesImpl().remove('loginModel');
    // Optionally, you can navigate to the login screen here
    // Note: We don't call handler here since this is a side effect
  }

  /// Handles other network errors
  void _handleNetworkErrors(DioException err, ErrorInterceptorHandler handler) {
    if (err.error is SocketException) {
      final newError = err.copyWith(message: ApiConstants.internetConnection);
      handler.next(newError);
    } else if (err.error is TimeoutException) {
      final newError = err.copyWith(message: ApiConstants.timeOut);
      handler.next(newError);
    } else if (err.error is FormatException) {
      final newError = err.copyWith(message: ApiConstants.errorOccured);
      handler.next(newError);
    } else {
      handler.next(err);
    }
  }
}

/// Service responsible for refreshing tokens
class RefreshTokenService {
  /// Prevents multiple simultaneous refresh attempts
  static Completer<RefreshTokenResult>? _refreshCompleter;

  /// Refreshes the access token using the refresh token
  Future<RefreshTokenResult> refreshToken() async {
    // If a refresh is already in progress, wait for it
    if (_refreshCompleter != null && !_refreshCompleter!.isCompleted) {
      return await _refreshCompleter!.future;
    }

    // Create new completer for this refresh attempt
    _refreshCompleter = Completer<RefreshTokenResult>();

    try {
      final result = await _performTokenRefresh();
      _refreshCompleter!.complete(result);
      return result;
    } catch (e) {
      final errorResult = RefreshTokenResult(
        success: false,
        error: e.toString(),
      );
      _refreshCompleter!.complete(errorResult);
      return errorResult;
    } finally {
      // Reset completer after a delay to allow for subsequent refreshes
      Future.delayed(const Duration(seconds: 1), () {
        _refreshCompleter = null;
      });
    }
  }

  /// Performs the actual token refresh API call
  Future<RefreshTokenResult> _performTokenRefresh() async {
    final storedLogin = SDKSharedPreferencesImpl().getString('loginModel');
    LoginModel? loginModel;
    if (storedLogin != null) {
      loginModel = LoginModel.fromJson(storedLogin);
    }

    final refreshToken = loginModel?.refreshToken;
    final accessToken = loginModel?.accessToken;

    if (refreshToken == null || accessToken == null) {
      return RefreshTokenResult(success: false, error: "Missing tokens");
    }

    try {
      final dio = _createDioForRefresh();
      final response = await dio.post(
        "https://melcombe-security.co.uk/users/refresh",
        data: {'refresh_token': refreshToken},
        options: Options(
          headers: {
            'Content-Type': 'application/json; charset=UTF-8',
            'Authorization': 'Bearer $accessToken',
          },
        ),
      );

      if (response.statusCode == 200) {
        await _saveNewTokens(response.data);
        return RefreshTokenResult(success: true);
      }

      // Check if refresh token is expired
      if (response.data is Map &&
          response.data['isRefreshTokenExpired'] == true) {
        return RefreshTokenResult(
          success: false,
          isRefreshTokenExpired: true,
          error: "Refresh token expired",
        );
      }

      return RefreshTokenResult(success: false, error: "Token refresh failed");
    } on DioException catch (e) {
      // Handle 404 error specifically
      if (e.response?.statusCode == 404) {
        return RefreshTokenResult(
          success: false,
          isRefreshTokenExpired: true,
          error: "Refresh endpoint not found",
        );
      }

      // Check if the error indicates expired refresh token
      if (e.response?.data is Map &&
          e.response?.data['isRefreshTokenExpired'] == true) {
        return RefreshTokenResult(
          success: false,
          isRefreshTokenExpired: true,
          error: "Refresh token expired",
        );
      }

      return RefreshTokenResult(
        success: false,
        error: e.message ?? "Unknown error",
      );
    } catch (e) {
      return RefreshTokenResult(success: false, error: e.toString());
    }
  }

  /// Creates a Dio instance specifically for token refresh
  Dio _createDioForRefresh() {
    return Dio()..interceptors.addAll([ApiInterceptor()]);
  }

  /// Saves the new tokens to storage
  Future<void> _saveNewTokens(Map<String, dynamic> responseData) async {
    final data = responseData['access_token'];

    final storedLogin = SDKSharedPreferencesImpl().getString('loginModel');
    LoginModel? loginModel;
    if (storedLogin != null) {
      loginModel = LoginModel.fromJson(storedLogin);
      loginModel = loginModel.copyWith(accessToken: data);
    }

    if (data != null && loginModel != null) {
      await SDKSharedPreferencesImpl().setString(
        'loginModel',
        loginModel.toJson(),
      );
    } else {
      throw Exception("Invalid response data for token refresh");
    }
  }
}

/// Result class for token refresh operations
class RefreshTokenResult {
  final bool success;
  final bool isRefreshTokenExpired;
  final String? error;

  RefreshTokenResult({
    required this.success,
    this.isRefreshTokenExpired = false,
    this.error,
  });
}
