import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';

mixin ApiCallMixin {
  Future<Either<Failure, T>> call<T>({
    required Future<Response<dynamic>> computation,
  }) async {
    try {
      final response = await computation;
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        return Right(data);
      } else if ((response.statusCode ?? 500) >= 400 &&
          (response.statusCode ?? 500) < 500) {
        final errorMessage =
            DioExceptionFormatter._extractErrorMessage(response.data) ??
            'Client error occurred: ${response.statusCode}';
        return Left(
          Failure(
            message: errorMessage,
            statusCode: response.statusCode,
            exception: Exception('Client error'),
          ),
        );
      } else if ((response.statusCode ?? 500) >= 500) {
        return Left(
          Failure(
            message: 'Server error occurred: ${response.statusCode}',
            statusCode: response.statusCode,
            exception: Exception('Server error'),
          ),
        );
      } else {
        // Handle unexpected status codes
        return Left(
          Failure(
            message: 'Unexpected response status: ${response.statusCode}',
            statusCode: response.statusCode,
            exception: Exception('Unexpected response'),
          ),
        );
      }
    } on DioException catch (e, s) {
      if ((e.response?.statusCode ?? 500) >= 400 &&
          (e.response?.statusCode ?? 500) < 500) {
        final errorMessage =
            DioExceptionFormatter._extractErrorMessage(e.response?.data) ??
            'Client error occurred: ${e.response?.statusCode}';
        return Left(
          Failure(
            message: errorMessage,
            statusCode: e.response?.statusCode,
            exception: e,
            stackTrace: s,
          ),
        );
      }

      final failure = DioExceptionFormatter.format(e);
      return Left(
        Failure(
          message:
              failure.message.isNotEmpty
                  ? failure.message
                  : 'An error occurred',
          statusCode: failure.statusCode,
          exception: e,
          stackTrace: s,
        ),
      );
    } on Exception catch (e, s) {
      return Left(
        Failure(
          message: 'An unexpected error occurred',
          exception: e,
          stackTrace: s,
        ),
      );
    }
  }
}

class DioExceptionFormatter {
  static Failure format(DioException e) {
    final (message, statusCode) = switch (e.type) {
      // Timeout errors - user-friendly explanations
      DioExceptionType.connectionTimeout => (
        'We\'re having trouble connecting. Please check your internet connection and try again.',
        408,
      ),
      DioExceptionType.sendTimeout => (
        'Your request is taking longer than expected. Please check your connection and try again.',
        408,
      ),
      DioExceptionType.receiveTimeout => (
        'The server is taking too long to respond. Please try again in a moment.',
        408,
      ),

      // Bad response handling with user-friendly messages
      DioExceptionType.badResponse => switch (e.response?.statusCode ?? 0) {
        // Authentication and authorization errors
        final code when code == 401 => (
          'Your session has expired. Please log in again to continue.',
          401,
        ),
        final code when code == 403 => (
          'You don\'t have permission to access this feature. Please contact support if you believe this is an error.',
          403,
        ),

        // Not found errors
        final code when code == 404 => (
          'The information you\'re looking for couldn\'t be found. It may have been moved or deleted.',
          404,
        ),

        // Client errors (400-499)
        final code when code == 400 => (
          _extractErrorMessage(e.response?.data) ??
              'There was an issue with your request. Please check your information and try again.',
          400,
        ),
        final code when code == 409 => (
          _extractErrorMessage(e.response?.data) ??
              'This action conflicts with existing data. Please refresh and try again.',
          409,
        ),
        final code when code == 422 => (
          _extractErrorMessage(e.response?.data) ??
              'Please check your information and make sure all required fields are filled correctly.',
          422,
        ),
        final code when code == 429 => (
          'You\'re making requests too quickly. Please wait a moment and try again.',
          429,
        ),
        final code when code >= 400 && code < 500 => (
          _extractErrorMessage(e.response?.data) ??
              'There was an issue with your request. Please try again or contact support if the problem persists.',
          code,
        ),

        // Server errors (500+)
        final code when code == 500 => (
          'Our servers are experiencing issues. Please try again in a few minutes.',
          500,
        ),
        final code when code == 502 => (
          'Our service is temporarily unavailable. Please try again shortly.',
          502,
        ),
        final code when code == 503 => (
          'Our service is temporarily down for maintenance. Please try again later.',
          503,
        ),
        final code when code == 504 => (
          'Our servers are taking longer than usual to respond. Please try again in a moment.',
          504,
        ),
        final code when code >= 500 => (
          'We\'re experiencing technical difficulties. Please try again later or contact support if the issue persists.',
          code,
        ),

        // Fallback for other status codes
        final code => (
          _extractErrorMessage(e.response?.data) ??
              'Something went wrong. Please try again or contact support if the problem continues.',
          code,
        ),
      },

      // Request cancellation
      DioExceptionType.cancel => (
        'Your request was stopped. Please try again if needed.',
        0,
      ),

      // Network and connection issues
      DioExceptionType.unknown when e.error is SocketException => (
        'No internet connection available. Please check your network settings and try again.',
        0,
      ),
      DioExceptionType.unknown => (
        'An unexpected issue occurred. Please try again or contact support if the problem persists.',
        0,
      ),

      // Security and certificate issues
      DioExceptionType.badCertificate => (
        'There\'s a security issue with the connection. Please try again or contact support if this continues.',
        0,
      ),

      // General connection errors
      DioExceptionType.connectionError => (
        'Unable to connect to our servers. Please check your internet connection and try again.',
        0,
      ),
    };

    return Failure(message: message, statusCode: statusCode, exception: e);
  }

  /// Extracts user-friendly error messages from server response data
  static String? _extractErrorMessage(dynamic responseData) {
    if (responseData == null) return null;

    try {
      return switch (responseData) {
        // Handle string responses directly
        String message when message.trim().isNotEmpty => _humanizeMessage(
          message,
        ),

        // Handle map responses with various error message fields
        Map<String, dynamic> map => switch (map) {
          // Primary message fields
          {'message': String message} when message.trim().isNotEmpty =>
            _humanizeMessage(message),
          {'error': String error} when error.trim().isNotEmpty =>
            _humanizeMessage(error),
          {'error_description': String description}
              when description.trim().isNotEmpty =>
            _humanizeMessage(description),

          // Alternative message fields
          {'detail': String detail} when detail.trim().isNotEmpty =>
            _humanizeMessage(detail),
          {'details': String details} when details.trim().isNotEmpty =>
            _humanizeMessage(details),
          {'msg': String msg} when msg.trim().isNotEmpty => _humanizeMessage(
            msg,
          ),
          {'description': String description}
              when description.trim().isNotEmpty =>
            _humanizeMessage(description),

          // Handle nested error objects
          {'error': Map<String, dynamic> errorMap} => switch (errorMap) {
            {'message': String message} when message.trim().isNotEmpty =>
              _humanizeMessage(message),
            {'description': String description}
                when description.trim().isNotEmpty =>
              _humanizeMessage(description),
            _ => null,
          },

          // Handle validation errors array
          {'errors': List<dynamic> errors} when errors.isNotEmpty =>
            _extractFromErrorsList(errors),

          // Handle field-specific validation errors
          {'field_errors': Map<String, dynamic> fieldErrors}
              when fieldErrors.isNotEmpty =>
            _extractFromFieldErrors(fieldErrors),
          _ => null,
        },

        // Handle array responses
        List<dynamic> list when list.isNotEmpty => switch (list.first) {
          String message when message.trim().isNotEmpty => _humanizeMessage(
            message,
          ),
          Map<String, dynamic> errorMap when errorMap['message'] is String =>
            _humanizeMessage(errorMap['message'] as String),
          _ => null,
        },
        _ => null,
      };
    } catch (e) {
      return null;
    }
  }

  /// Converts technical error messages to more user-friendly versions
  static String _humanizeMessage(String message) {
    final lowerMessage = message.toLowerCase();

    // Common technical terms to user-friendly translations
    return switch (lowerMessage) {
      String msg when msg.contains('validation') =>
        'Please check your information and try again.',
      String msg
          when msg.contains('duplicate') || msg.contains('already exists') =>
        'This information is already in use. Please try something different.',
      String msg when msg.contains('not found') =>
        'The requested information couldn\'t be found.',
      String msg when msg.contains('invalid') && msg.contains('token') =>
        'Your session has expired. Please log in again.',
      String msg when msg.contains('invalid') && msg.contains('credentials') =>
        'Invalid login credentials. Please check your email and password.',
      String msg
          when msg.contains('access denied') || msg.contains('forbidden') =>
        'You don\'t have permission to perform this action.',
      String msg when msg.contains('rate limit') =>
        'You\'re making requests too quickly. Please wait a moment and try again.',
      String msg when msg.contains('timeout') =>
        'The request took too long. Please try again.',
      String msg when msg.contains('network') || msg.contains('connection') =>
        'Please check your internet connection and try again.',

      // If no specific pattern matches, return the original message but clean it up
      _ => _cleanMessage(message),
    };
  }

  /// Cleans up technical messages to be more readable
  static String _cleanMessage(String message) {
    // Remove common technical prefixes/suffixes
    final cleaned =
        message
            .replaceAll(RegExp(r'^error:\s*', caseSensitive: false), '')
            .replaceAll(RegExp(r'^exception:\s*', caseSensitive: false), '')
            .trim();

    // Ensure proper sentence case
    if (cleaned.isNotEmpty) {
      return cleaned[0].toUpperCase() + cleaned.substring(1);
    }

    return cleaned;
  }

  /// Extracts user-friendly message from errors list
  static String? _extractFromErrorsList(List<dynamic> errors) {
    for (final error in errors) {
      switch (error) {
        case String message when message.trim().isNotEmpty:
          return _humanizeMessage(message);
        case Map<String, dynamic> errorMap:
          final message =
              errorMap['message'] ?? errorMap['error'] ?? errorMap['detail'];
          if (message is String && message.trim().isNotEmpty) {
            return _humanizeMessage(message);
          }
      }
    }
    return null;
  }

  /// Extracts user-friendly message from field-specific errors
  static String? _extractFromFieldErrors(Map<String, dynamic> fieldErrors) {
    final firstError = fieldErrors.values.first;
    switch (firstError) {
      case String message when message.trim().isNotEmpty:
        return _humanizeMessage(message);
      case List<dynamic> errors when errors.isNotEmpty:
        return _extractFromErrorsList(errors);
      default:
        return 'Please check your information and correct any errors.';
    }
  }
}

// import 'dart:io';
// import 'dart:convert';
// import 'dart:async';

// import 'package:dartz/dartz.dart';
// import 'package:dio/dio.dart';
// import 'package:twikkie/toolkit/foundation/failure.dart';

// /// Enhanced mixin for handling API calls with comprehensive error handling
// mixin ApiCallMixin {
//   /// Makes an API call with robust error handling and response validation
//   ///
//   /// Parameters:
//   /// - [computation]: The API call to execute
//   /// - [validateResponse]: Optional custom response validator
//   /// - [parseData]: Optional custom data parser
//   /// - [retryCount]: Number of retry attempts for transient failures
//   /// - [retryDelay]: Delay between retry attempts
//   ///
//   /// Returns:
//   /// - [Right<T>]: Success with parsed data
//   /// - [Left<Failure>]: Failure with detailed error information
//   Future<Either<Failure, T>> call<T>({
//     required Future<Response<dynamic>> computation,
//     bool Function(Response<dynamic>)? validateResponse,
//     T Function(dynamic)? parseData,
//     int retryCount = 0,
//     Duration retryDelay = const Duration(seconds: 1),
//   }) async {
//     int attempts = 0;
//     const maxAttempts = 3;

//     while (attempts <= retryCount && attempts < maxAttempts) {
//       attempts++;

//       try {
//         final response = await computation;

//         // Validate response using custom validator or default
//         final isValid =
//             validateResponse?.call(response) ?? _isValidResponse(response);

//         if (isValid) {
//           try {
//             // Parse data using custom parser or return as-is
//             final data = parseData?.call(response.data) ?? response.data as T;
//             return Right(data);
//           } catch (parseError, stackTrace) {
//             return Left(
//               Failure(
//                 message: 'Failed to parse response data',
//                 statusCode: response.statusCode ?? 0,
//                 exception: parseError,
//                 stackTrace: stackTrace,
//                 details: {
//                   'responseType': response.data.runtimeType.toString(),
//                   'responseData': _safeStringify(response.data),
//                 },
//               ),
//             );
//           }
//         } else {
//           return Left(
//             Failure(
//               message: 'Invalid response received',
//               statusCode: response.statusCode ?? 0,
//               details: {
//                 'statusCode': response.statusCode,
//                 'statusMessage': response.statusMessage,
//                 'responseData': _safeStringify(response.data),
//               },
//             ),
//           );
//         }
//       } on DioException catch (e, stackTrace) {
//         final failure = DioExceptionFormatter.format(e, stackTrace);

//         // Check if this is a retryable error
//         if (_isRetryableError(failure) && attempts <= retryCount) {
//           if (attempts <= retryCount) {
//             await Future.delayed(retryDelay * attempts); // Exponential backoff
//             continue;
//           }
//         }

//         return Left(failure);
//       } on TimeoutException catch (e, stackTrace) {
//         if (attempts <= retryCount) {
//           await Future.delayed(retryDelay * attempts);
//           continue;
//         }

//         return Left(
//           Failure(
//             message: 'Request timeout after multiple attempts',
//             statusCode: 408,
//             exception: e,
//             stackTrace: stackTrace,
//             details: {'attempts': attempts, 'timeout': e.duration?.toString()},
//           ),
//         );
//       } on SocketException catch (e, stackTrace) {
//         if (attempts <= retryCount) {
//           await Future.delayed(retryDelay * attempts);
//           continue;
//         }

//         return Left(
//           Failure(
//             message: 'Network connection failed',
//             statusCode: 0,
//             exception: e,
//             stackTrace: stackTrace,
//             details: {
//               'attempts': attempts,
//               'address': e.address?.toString(),
//               'port': e.port?.toString(),
//             },
//           ),
//         );
//       } on FormatException catch (e, stackTrace) {
//         return Left(
//           Failure(
//             message: 'Invalid data format received',
//             statusCode: 0,
//             exception: e,
//             stackTrace: stackTrace,
//             details: {'source': e.source, 'offset': e.offset},
//           ),
//         );
//       } on Exception catch (e, stackTrace) {
//         return Left(
//           Failure(
//             message: 'An unexpected error occurred: ${e.toString()}',
//             statusCode: 0,
//             exception: e,
//             stackTrace: stackTrace,
//             details: {'errorType': e.runtimeType.toString()},
//           ),
//         );
//       } catch ( e, stackTrace) {
//         return Left(
//           Failure(
//             message: 'An unknown error occurred',
//             statusCode: 0,
//             exception: e,
//             stackTrace: stackTrace,
//             details: {'errorType': e.runtimeType.toString()},
//           ),
//         );
//       }
//     }

//     return Left(
//       Failure(
//         message: 'Maximum retry attempts exceeded',
//         statusCode: 0,
//         details: {'attempts': attempts, 'maxRetries': retryCount},
//       ),
//     );
//   }

//   /// Validates if a response is considered successful
//   bool _isValidResponse(Response<dynamic> response) {
//     return switch (response.statusCode) {
//       >= 200 && < 300 => true,
//       _ => false,
//     };
//   }

//   /// Checks if an error is retryable (network issues, timeouts, 5xx errors)
//   bool _isRetryableError(Failure failure) {
//     return switch (failure.statusCode) {
//       408 || 429 || >= 500 => true, // Timeout, rate limit, server errors
//       0 => true, // Network issues
//       _ => false,
//     };
//   }

//   /// Safely converts data to string for logging/debugging
//   String _safeStringify(dynamic data) {
//     try {
//       if (data == null) return 'null';
//       if (data is String)
//         return data.length > 500 ? '${data.substring(0, 500)}...' : data;
//       if (data is Map || data is List) {
//         final jsonString = jsonEncode(data);
//         return jsonString.length > 500
//             ? '${jsonString.substring(0, 500)}...'
//             : jsonString;
//       }
//       return data.toString();
//     } catch (e) {
//       return 'Unable to stringify data: ${e.toString()}';
//     }
//   }
// }

// /// Enhanced DioException formatter using Dart 3 pattern matching
// class DioExceptionFormatter {
//   /// Formats DioException into a structured Failure object
//   static Failure format(DioException e, [StackTrace? stackTrace]) {
//     final (message, statusCode, details) = switch (e.type) {
//       // Connection and timeout errors
//       DioExceptionType.connectionTimeout => (
//           'Connection timeout - please check your internet connection',
//           408,
//           {'timeout': 'connection', 'duration': e.connectionTimeout?.toString()}
//         ),
//       DioExceptionType.sendTimeout => (
//           'Send timeout - request took too long to send',
//           408,
//           {'timeout': 'send', 'duration': e.sendTimeout?.toString()}
//         ),
//       DioExceptionType.receiveTimeout => (
//           'Receive timeout - server took too long to respond',
//           408,
//           {'timeout': 'receive', 'duration': e.receiveTimeout?.toString()}
//         ),

//       // Bad response handling with detailed status code analysis
//       DioExceptionType.badResponse => _handleBadResponse(e),

//       // Request cancellation
//       DioExceptionType.cancel => (
//           'Request was cancelled',
//           0,
//           {'reason': 'user_cancelled'}
//         ),

//       // Connection and unknown errors
//       DioExceptionType.connectionError => _handleConnectionError(e),
//       DioExceptionType.badCertificate => (
//           'SSL certificate verification failed',
//           0,
//           {'reason': 'bad_certificate', 'message': e.message}
//         ),
//       DioExceptionType.unknown => _handleUnknownError(e),

//       // Fallback for any other cases
//       _ => (
//           'An unexpected network error occurred',
//           0,
//           {'type': e.type.toString(), 'message': e.message}
//         ),
//     };

//     return Failure(
//       message: message,
//       statusCode: statusCode,
//       exception: e,
//       stackTrace: stackTrace,
//       details: {
//         ...details,
//         'requestPath': e.requestOptions.path,
//         'requestMethod': e.requestOptions.method,
//         'requestHeaders': _sanitizeHeaders(e.requestOptions.headers),
//         'responseHeaders': e.response?.headers.map,
//       },
//     );
//   }

//   /// Handles bad response errors with detailed status code analysis
//   static (String, int, Map<String, dynamic>) _handleBadResponse(
//       DioException e) {
//     final statusCode = e.response?.statusCode ?? 0;
//     final responseData = e.response?.data;

//     final (message, details) = switch (statusCode) {
//       // Client errors (4xx)
//       400 => (
//           _extractErrorMessage(responseData) ??
//               'Bad request - invalid data sent',
//           {'category': 'client_error', 'type': 'bad_request'}
//         ),
//       401 => (
//           _extractErrorMessage(responseData) ??
//               'Unauthorized - please login again',
//           {'category': 'client_error', 'type': 'unauthorized'}
//         ),
//       403 => (
//           _extractErrorMessage(responseData) ?? 'Forbidden - access denied',
//           {'category': 'client_error', 'type': 'forbidden'}
//         ),
//       404 => (
//           _extractErrorMessage(responseData) ?? 'Resource not found',
//           {'category': 'client_error', 'type': 'not_found'}
//         ),
//       409 => (
//           _extractErrorMessage(responseData) ??
//               'Conflict - resource already exists',
//           {'category': 'client_error', 'type': 'conflict'}
//         ),
//       422 => (
//           _extractErrorMessage(responseData) ?? 'Validation failed',
//           {'category': 'client_error', 'type': 'validation_error'}
//         ),
//       429 => (
//           'Rate limit exceeded - please try again later',
//           {'category': 'client_error', 'type': 'rate_limit'}
//         ),

//       // Server errors (5xx)
//       500 => (
//           'Internal server error - please try again later',
//           {'category': 'server_error', 'type': 'internal_error'}
//         ),
//       502 => (
//           'Bad gateway - server is temporarily unavailable',
//           {'category': 'server_error', 'type': 'bad_gateway'}
//         ),
//       503 => (
//           'Service unavailable - server is temporarily down',
//           {'category': 'server_error', 'type': 'service_unavailable'}
//         ),
//       504 => (
//           'Gateway timeout - server took too long to respond',
//           {'category': 'server_error', 'type': 'gateway_timeout'}
//         ),

//       // Other status codes
//       >= 400 && < 500 => (
//           _extractErrorMessage(responseData) ?? 'Client error occurred',
//           {'category': 'client_error', 'type': 'unknown_client_error'}
//         ),
//       >= 500 => (
//           'Server error occurred - please try again later',
//           {'category': 'server_error', 'type': 'unknown_server_error'}
//         ),
//       _ => (
//           _extractErrorMessage(responseData) ?? 'Unexpected response received',
//           {'category': 'unknown', 'type': 'unexpected_status'}
//         ),
//     };

//     return (
//       message,
//       statusCode,
//       {
//         ...details,
//         'responseData': _safeStringify(responseData),
//         'statusMessage': e.response?.statusMessage,
//       }
//     );
//   }

//   /// Handles connection errors
//   static (String, int, Map<String, dynamic>) _handleConnectionError(
//       DioException e) {
//     return switch (e.error) {
//       SocketException socketException => (
//           'No internet connection available',
//           0,
//           {
//             'reason': 'socket_exception',
//             'address': socketException.address?.toString(),
//             'port': socketException.port?.toString(),
//             'osError': socketException.osError?.toString(),
//           }
//         ),
//       HandshakeException handshakeException => (
//           'SSL/TLS handshake failed',
//           0,
//           {
//             'reason': 'handshake_exception',
//             'message': handshakeException.message,
//           }
//         ),
//       _ => (
//           'Connection failed - please check your network',
//           0,
//           {
//             'reason': 'connection_error',
//             'errorType': e.error?.runtimeType.toString(),
//             'message': e.error?.toString(),
//           }
//         ),
//     };
//   }

//   /// Handles unknown errors
//   static (String, int, Map<String, dynamic>) _handleUnknownError(
//       DioException e) {
//     return switch (e.error) {
//       SocketException() => (
//           'No internet connection',
//           0,
//           {'reason': 'socket_exception', 'type': 'network_unavailable'}
//         ),
//       FormatException formatException => (
//           'Invalid response format received',
//           0,
//           {
//             'reason': 'format_exception',
//             'source': formatException.source,
//             'offset': formatException.offset,
//           }
//         ),
//       TypeError typeError => (
//           'Data type mismatch in response',
//           0,
//           {'reason': 'type_error', 'message': typeError.toString()}
//         ),
//       _ => (
//           'An unexpected error occurred',
//           0,
//           {
//             'reason': 'unknown_error',
//             'errorType': e.error?.runtimeType.toString(),
//             'message': e.error?.toString(),
//           }
//         ),
//     };
//   }

//   /// Extracts error message from various response data formats
//   static String? _extractErrorMessage(dynamic responseData) {
//     if (responseData == null) return null;

//     try {
//       return switch (responseData) {
//         String message when message.isNotEmpty => message,
//         Map<String, dynamic> map => switch (map) {
//             {'message': String message} => message,
//             {'error': String error} => error,
//             {'error_description': String description} => description,
//             {'detail': String detail} => detail,
//             {'details': String details} => details,
//             {'msg': String msg} => msg,
//             {'description': String description} => description,

//             // Handle nested error objects
//             {'error': Map<String, dynamic> errorMap} => switch (errorMap) {
//                 {'message': String message} => message,
//                 {'description': String description} => description,
//                 _ => null,
//               },

//             // Handle arrays of errors
//             {'errors': List errors} when errors.isNotEmpty => switch (
//                   errors.first) {
//                 String errorString => errorString,
//                 Map<String, dynamic> errorMap
//                     when errorMap['message'] is String =>
//                   errorMap['message'] as String,
//                 _ => null,
//               },
//             _ => null,
//           },
//         List<dynamic> list when list.isNotEmpty => switch (list.first) {
//             String message => message,
//             Map<String, dynamic> map when map['message'] is String =>
//               map['message'] as String,
//             _ => null,
//           },
//         _ => null,
//       };
//     } catch (e) {
//       return null;
//     }
//   }

//   /// Safely converts response data to string for logging
//   static String _safeStringify(dynamic data) {
//     try {
//       if (data == null) return 'null';
//       if (data is String)
//         return data.length > 1000 ? '${data.substring(0, 1000)}...' : data;
//       if (data is Map || data is List) {
//         final jsonString = jsonEncode(data);
//         return jsonString.length > 1000
//             ? '${jsonString.substring(0, 1000)}...'
//             : jsonString;
//       }
//       return data.toString();
//     } catch (e) {
//       return 'Unable to stringify: ${e.toString()}';
//     }
//   }

//   /// Sanitizes headers by removing sensitive information
//   static Map<String, dynamic> _sanitizeHeaders(Map<String, dynamic> headers) {
//     final sanitized = Map<String, dynamic>.from(headers);

//     // Remove or mask sensitive headers
//     const sensitiveHeaders = [
//       'authorization',
//       'cookie',
//       'set-cookie',
//       'x-api-key',
//       'x-auth-token',
//     ];

//     for (final header in sensitiveHeaders) {
//       if (sanitized.containsKey(header)) {
//         sanitized[header] = '***';
//       }
//       if (sanitized.containsKey(header.toLowerCase())) {
//         sanitized[header.toLowerCase()] = '***';
//       }
//     }

//     return sanitized;
//   }
// }

// /// Enhanced Failure class with additional details
// class FailureDetails {
//   final String message;
//   final int statusCode;
//   final String? category;
//   final String? type;
//   final Map<String, dynamic>? metadata;

//   const FailureDetails({
//     required this.message,
//     required this.statusCode,
//     this.category,
//     this.type,
//     this.metadata,
//   });

//   bool get isNetworkError => statusCode == 0;
//   bool get isClientError => statusCode >= 400 && statusCode < 500;
//   bool get isServerError => statusCode >= 500;
//   bool get isRetryable =>
//       statusCode == 0 ||
//       statusCode >= 500 ||
//       statusCode == 408 ||
//       statusCode == 429;
// }
