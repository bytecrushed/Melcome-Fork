import 'package:dio/dio.dart';
import 'package:melcombe/src/service/api/dio/i_dio_service.dart';
import 'package:melcombe/src/service/api/misc/constants.dart';
import 'package:melcombe/src/service/api/misc/interceptor.dart';
import 'package:melcombe/src/service/api/misc/refresh_token_interceptor.dart';
import 'package:melcombe/src/service/app_service/app_endpoints.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final dioServiceProviderImpl = Provider<IDioService>((ref) {
  return DioService();
});

class DioService implements IDioService {
  late Dio dio;

  static final DioService _instance = DioService._internal();

  factory DioService() {
    return _instance;
  }

  DioService._internal() {
    initializeDio();
  }

  void initializeDio() {
    final baseOptions = BaseOptions(
      baseUrl: AppEndpoints.baseUrl,
      connectTimeout: Duration(seconds: ApiConstants.timeoutSeconds),
      receiveTimeout: Duration(seconds: ApiConstants.timeoutSeconds),
      sendTimeout: Duration(seconds: ApiConstants.timeoutSeconds),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );
    dio = Dio(baseOptions)
      ..interceptors.addAll([ApiInterceptor(), RefreshTokenInterceptor()]);
  }

  @override
  Future<Response> request<T>({
    required String endpoint,
    required HttpMethod method,
    Map<String, dynamic>? queryParameters,

    dynamic data,
    Map<String, String>? headers,
    CancelToken? cancelToken,
    bool? encrypt = true,
  }) {
    final options = Options(
      method: method.name.toUpperCase(),
      headers: headers,
      responseType: ResponseType.json,
    );

    return dio
        .request<T>(
          endpoint,
          queryParameters: queryParameters,
          data: data,
          options: options,
          cancelToken: cancelToken,
        )
        .catchError((error) {
          throw error;
        });
  }
}
