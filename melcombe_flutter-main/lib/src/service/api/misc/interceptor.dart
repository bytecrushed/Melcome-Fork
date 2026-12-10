import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:melcombe/main.dart';

class ApiInterceptor implements Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    talker.error(
      '\n'
      '------------------- METHOD: ${err.requestOptions.method}\n'
      '------------------- ENDPOINT: ${err.requestOptions.uri}\n'
      '------------------- STATUSCODE: ${err.response?.statusCode} \n'
      '------------------- MESSAGE: \n ${jsonEncode(err.response?.data ?? err.message ?? err.error.toString())}\n',
    );
    if (err.response != null) {}
    handler.next(err);
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    talker.info(
      '\n'
      '''===================================================================\n\n'''
      '>>>>>>>>>>>>>>>>>>>> METHOD: ${options.method}\n'
      '>>>>>>>>>>>>>>>>>>>> ENDPOINT: ${options.uri}\n'
      '''>>>>>>>>>>>>>>>>>>>> REQUEST DATA:\n'''
      '''${options.data ?? options.queryParameters}\n'''
      '''===================================================================\n\n''',
    );

    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    talker.info(
      '\n'
      '''===================================================================\n\n'''
      '<<<<<<<<<<<<<< METHOD: ${response.requestOptions.method}\n'
      '<<<<<<<<<<<<<< ENDPOINT: ${response.requestOptions.uri}\n'
      '<<<<<<<<<<<<<< STATUSCODE: ${response.statusCode}\n'
      '''<<<<<<<<<<<<<< RESPONSE DATA:\n '''
      '''${(response.data)}\n'''
      '''===================================================================\n\n''',
    );
    handler.next(response);
  }
}
