import 'package:supabase_infra_tool/exceptions/exceptions.dart';

sealed class AppSupabaseResult<T> {
  const AppSupabaseResult();

  R when<R>({
    required R Function(T data) onSuccess,
    required R Function(InfraSupabaseException error) onFailure,
  }) =>
      switch (this) {
        SupabaseSuccess<T>(:final data) => onSuccess(data),
        SupabaseFailure<T>(:final error) => onFailure(error),
      };
}

final class SupabaseSuccess<T> extends AppSupabaseResult<T> {
  const SupabaseSuccess({required this.data});
  final T data;
}

final class SupabaseFailure<T> extends AppSupabaseResult<T> {
  const SupabaseFailure({required this.error});
  final InfraSupabaseException error;
}
