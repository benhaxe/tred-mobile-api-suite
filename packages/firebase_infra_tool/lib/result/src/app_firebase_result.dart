import 'package:firebase_infra_tool/exceptions/exceptions.dart';

sealed class AppFirebaseResult<T> {
  const AppFirebaseResult();

  R when<R>({
    required R Function(T data) onSuccess,
    required R Function(InfraFirebaseException error) onFailure,
  }) =>
      switch (this) {
        FirebaseSuccess<T>(:final data) => onSuccess(data),
        FirebaseFailure<T>(:final error) => onFailure(error),
      };
}

final class FirebaseSuccess<T> extends AppFirebaseResult<T> {
  const FirebaseSuccess({required this.data});
  final T data;
}

final class FirebaseFailure<T> extends AppFirebaseResult<T> {
  const FirebaseFailure({required this.error});
  final InfraFirebaseException error;
}
