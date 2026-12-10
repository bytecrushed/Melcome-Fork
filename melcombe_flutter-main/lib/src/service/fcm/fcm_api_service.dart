import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/service/api/dio/i_dio_service.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';

// Provider for FCM API Service
final fcmApiServiceProvider = Provider<FCMApiService>((ref) {
  return FCMApiService(appService: ref.read(appServiceProvider));
});

class FCMApiService {
  final AppService appService;

  FCMApiService({required this.appService});

  // Update FCM token on the server
  Future<Either<Failure, void>> updateFCMToken({
    required String userId,
    required String token,
    required String fcmToken,
  }) async {
    try {
      // Endpoint to update FCM token - adjust as needed for your API
      const String endpoint = '/users/update-fcm-token';

      // Make the API call
      await appService.dioService.request(
        endpoint: endpoint,
        method: HttpMethod.post,
        headers: appService.getHeader(token),
        data: {'user_id': userId, 'fcm_token': fcmToken},
      );

      return const Right(null);
    } on DioException catch (e) {
      if (e.error is SocketException) {
        return Left(Failure(message: 'No internet connection'));
      }

      return Left(
        Failure(
          message: e.response?.data?['message'] ?? 'Failed to update FCM token',
        ),
      );
    } catch (e) {
      return Left(Failure(message: 'An unexpected error occurred: $e'));
    }
  }
}
