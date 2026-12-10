import 'package:dio/dio.dart';

enum HttpMethod { get, post, put, patch, delete }

abstract class IDioService {
  Future<Response<dynamic>> request<T>({
    required String endpoint,
    required HttpMethod method,
    Map<String, dynamic>? queryParameters,
    dynamic data,
    Map<String, String>? headers,
    CancelToken? cancelToken,
  });
  
}
