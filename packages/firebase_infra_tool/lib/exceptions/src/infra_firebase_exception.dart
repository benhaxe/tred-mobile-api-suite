import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:tred_mobile_api_suite/tred_mobile_api_suite.dart';

sealed class InfraFirebaseException extends ApiException {
  const InfraFirebaseException({required super.message, super.statusCode, super.cause});

  static InfraFirebaseException from(Object exception) => switch (exception) {
        FirebaseAuthException e =>
          AppFirebaseAuthException(message: e.message ?? '', code: e.code),
        FirebaseException e =>
          AppFirebaseException(message: e.message ?? '', code: e.code),
        SocketException _ => const FirebaseNoInternetException(),
        _ => FirebaseUnHandledException(exception.toString()),
      };
}

final class AppFirebaseAuthException extends InfraFirebaseException {
  const AppFirebaseAuthException({required super.message, this.code});
  final String? code;
}

final class AppFirebaseException extends InfraFirebaseException {
  const AppFirebaseException({required super.message, this.code});
  final String? code;
}

final class FirebaseNoInternetException extends InfraFirebaseException {
  const FirebaseNoInternetException() : super(message: 'No internet connection');
}

final class FirebaseUnHandledException extends InfraFirebaseException {
  const FirebaseUnHandledException([String? msg]) : super(message: msg ?? 'Something went wrong');
}
