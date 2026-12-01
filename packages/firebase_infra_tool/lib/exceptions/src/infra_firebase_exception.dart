import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_infra_tool/models/models.dart';

sealed class InfraFirebaseException {
  const InfraFirebaseException();

  static InfraFirebaseException from(Object exception) => switch (exception) {
        FirebaseAuthException e =>
          AppFirebaseAuthException(message: e.message, code: e.code),
        FirebaseException e =>
          AppFirebaseException(message: e.message, code: e.code),
        SocketException _ => const NoInternetException(),
        _ => UnHandledException(exception.toString()),
      };

  AppErrorModel toErrorModel() => switch (this) {
        AppFirebaseAuthException(:final message, :final code) =>
          AppErrorModel(code: code, message: message),
        AppFirebaseException(:final message, :final code) =>
          AppErrorModel(code: code, message: message),
        NoInternetException() =>
          const AppErrorModel(code: 'noInternetConnection', message: 'No internet connection'),
        UnHandledException(:final message) =>
          AppErrorModel(code: 'unhandled', message: message),
      };
}

final class AppFirebaseAuthException extends InfraFirebaseException {
  const AppFirebaseAuthException({this.message, this.code});
  final String? message;
  final String? code;
}

final class AppFirebaseException extends InfraFirebaseException {
  const AppFirebaseException({this.message, this.code});
  final String? message;
  final String? code;
}

final class NoInternetException extends InfraFirebaseException {
  const NoInternetException();
}

final class UnHandledException extends InfraFirebaseException {
  const UnHandledException([this.message]);
  final String? message;
}
