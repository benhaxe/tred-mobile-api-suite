import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:supabase_infra_tool/models/models.dart';

sealed class InfraSupabaseException {
  const InfraSupabaseException();

  static InfraSupabaseException from(Object exception) => switch (exception) {
        AuthException e => AppSupabaseAuthException(message: e.message, code: e.code),
        PostgrestException e => AppPostgresException(message: e.message, code: e.code),
        StorageException e => AppStorageException(message: e.message, code: e.statusCode),
        SocketException _ => const NoInternetException(),
        _ => UnHandledException(exception.toString()),
      };

  AppErrorModel toErrorModel() => switch (this) {
        AppSupabaseAuthException(:final message, :final code) =>
          AppErrorModel(code: code, message: message),
        AppPostgresException(:final message, :final code) =>
          AppErrorModel(code: code, message: message),
        AppStorageException(:final message, :final code) =>
          AppErrorModel(code: code, message: message),
        NoInternetException() =>
          const AppErrorModel(code: 'noInternetConnection', message: 'No internet connection'),
        UnHandledException(:final message) =>
          AppErrorModel(code: 'unhandled', message: message),
      };
}

final class AppSupabaseAuthException extends InfraSupabaseException {
  const AppSupabaseAuthException({this.message, this.code});
  final String? message;
  final String? code;
}

final class AppPostgresException extends InfraSupabaseException {
  const AppPostgresException({this.message, this.code});
  final String? message;
  final String? code;
}

final class AppStorageException extends InfraSupabaseException {
  const AppStorageException({this.message, this.code});
  final String? message;
  final String? code;
}

final class NoInternetException extends InfraSupabaseException {
  const NoInternetException();
}

final class UnHandledException extends InfraSupabaseException {
  const UnHandledException([this.message]);
  final String? message;
}
