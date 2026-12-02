import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tred_mobile_api_suite/tred_mobile_api_suite.dart';

sealed class InfraSupabaseException extends ApiException {
  const InfraSupabaseException({required super.message, super.statusCode, super.cause});

  static InfraSupabaseException from(Object exception) => switch (exception) {
        AuthException e => AppSupabaseAuthException(message: e.message, code: e.code),
        PostgrestException e => AppPostgresException(message: e.message, code: e.code),
        StorageException e => AppStorageException(message: e.message, code: e.statusCode),
        SocketException _ => const NoInternetException(),
        _ => UnHandledException(exception.toString()),
      };
}

final class AppSupabaseAuthException extends InfraSupabaseException {
  const AppSupabaseAuthException({required super.message, this.code});
  final String? code;
}

final class AppPostgresException extends InfraSupabaseException {
  const AppPostgresException({required super.message, this.code});
  final String? code;
}

final class AppStorageException extends InfraSupabaseException {
  const AppStorageException({required super.message, this.code});
  final String? code;
}

final class NoInternetException extends InfraSupabaseException {
  const NoInternetException() : super(message: 'No internet connection');
}

final class UnHandledException extends InfraSupabaseException {
  const UnHandledException([String? msg]) : super(message: msg ?? 'Something went wrong');
}
