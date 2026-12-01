import 'dart:async';
import 'dart:math';

import 'package:dart_flow/flow.dart';
import 'package:dart_flow/src/collectors/safe_collector.dart';
import 'package:dart_flow/src/exceptions/flow_exception.dart';
import 'package:dart_flow/src/task_pool_executor.dart';

abstract class CacheFlow<T> implements Flow<T> {
  final int _invocationId = Random().nextInt(10000000);

  @override
  FutureOr<void> collect(FutureOr<void> Function(T value) collector) async {
    final completer = Completer();
    currentTaskPool()?.registerTask(Task(ExecutionType.signalCollection));
    collectSafely(collector).tryCatch((a) => completer.completeError(a)).done(
      () {
        if (!completer.isCompleted) completer.complete();
      },
    );
    return completer.future;
  }

  Future<void> write(T data);

  FutureOr<T?> read();

  FutureOr<Duration> cacheAge() => const Duration(days: 30);

  @override
  SafeCollector collectSafely(
    FutureOr<void> Function(T value) collector, [
    String? name,
  ]) {
    final safeCollector = SafeCollector();
    final int id = _invocationId + hashCode;

    void collectAsync() async {
      try {
        currentTaskPool()?.registerTask(
          Task(ExecutionType.signalInvocation, invocationId: id),
        );
        final value = await read();
        if (value != null) collector(value);
      } catch (e) {
        safeCollector.onError(e);
      } finally {
        currentTaskPool()?.registerTask(
          Task(ExecutionType.signalClosure, invocationId: id),
        );
        safeCollector.onDone();
      }
    }

    collectAsync();
    return safeCollector;
  }
}

abstract interface class CacheStrategy<T> {
  FutureOr<void> handle(
    CacheFlow<T> cacheFlow,
    Flow<T> originalFlow,
    FlowCollector<T> collector,
  );
}

class FetchOrElseCache<T> implements CacheStrategy<T> {
  const FetchOrElseCache({this.maxAge = const Duration(days: 30)});

  final Duration maxAge;

  @override
  FutureOr<void> handle(
    CacheFlow<T> cacheFlow,
    Flow<T> originalFlow,
    FlowCollector<T> collector,
  ) async {
    final combinedFlowException = CombinedFlowException([]);

    readFromCache([Object? e]) async {
      final cacheAge = await cacheFlow.cacheAge();
      final cacheHasExpired = cacheAge.inMilliseconds > maxAge.inMilliseconds;

      if (cacheHasExpired && null != e) {
        throw combinedFlowException;
      } else if (cacheHasExpired) {
        return;
      }

      await cacheFlow
          .catchError((cause, _) {
            combinedFlowException.add(cause);
            throw combinedFlowException;
          })
          .onEmpty((_) {
            if (null != e) throw e;
          })
          .collect(collector.emit);
    }

    try {
      await originalFlow.onEmpty((_) => readFromCache()).collect((value) async {
        collector.emit(value);
        cacheFlow.write(value);
      });
    } catch (e) {
      combinedFlowException.add(e.toException());
      await readFromCache(e);
    }
  }
}

class CacheOrElseFetch<T> implements CacheStrategy<T> {
  const CacheOrElseFetch({this.maxAge = const Duration(days: 30)});

  final Duration maxAge;

  @override
  FutureOr<void> handle(
    CacheFlow<T> cacheFlow,
    Flow<T> originalFlow,
    FlowCollector<T> collector,
  ) async {
    final combinedFlowException = CombinedFlowException([]);

    readFromOriginal([Object? e]) async {
      await originalFlow
          .catchError((cause, _) {
            combinedFlowException.add(cause);
            throw combinedFlowException;
          })
          .onEmpty((_) {
            if (null != e) throw e;
          })
          .collect((value) {
            collector.emit(value);
            cacheFlow.write(value);
          });
    }

    if (await cacheFlow.hasExpired(maxAge)) {
      await readFromOriginal();
      return;
    }

    try {
      await cacheFlow
          .onEmpty((_) async => await readFromOriginal())
          .collect(collector.emit);
    } catch (e) {
      combinedFlowException.add(e.toException());
      await readFromOriginal(e);
    }
  }
}

class CacheThenFetch<T> implements CacheStrategy<T> {
  const CacheThenFetch({this.maxAge = const Duration(days: 30)});

  final Duration maxAge;

  @override
  FutureOr<void> handle(
    CacheFlow<T> cacheFlow,
    Flow<T> originalFlow,
    FlowCollector<T> collector,
  ) async {
    final combinedFlowException = CombinedFlowException([]);

    try {
      if (!await cacheFlow.hasExpired(maxAge)) {
        await cacheFlow
            .catchError((cause, _) => combinedFlowException.add(cause))
            .collect(collector.emit);
      }
      await originalFlow.collect(cacheFlow.write);
    } catch (e) {
      combinedFlowException.add(e.toException());
      rethrow;
    }
  }
}

class CacheAndFetch<T> implements CacheStrategy<T> {
  const CacheAndFetch({this.maxAge = const Duration(days: 30)});

  final Duration maxAge;

  @override
  FutureOr<void> handle(
    CacheFlow<T> cacheFlow,
    Flow<T> originalFlow,
    FlowCollector<T> collector,
  ) async {
    final combinedFlowException = CombinedFlowException([]);

    try {
      if (!await cacheFlow.hasExpired(maxAge)) {
        await cacheFlow
            .catchError((cause, _) => combinedFlowException.add(cause))
            .collect(collector.emit);
      }

      await originalFlow.collect((value) async {
        collector.emit(value);
        await cacheFlow.write(value);
      });
    } catch (e) {
      combinedFlowException.add(e.toException());
      throw combinedFlowException;
    }
  }
}

class CacheOrStaleCacheOnFetchError<T> implements CacheStrategy<T> {
  const CacheOrStaleCacheOnFetchError({this.maxAge = const Duration(days: 30)});

  final Duration maxAge;

  @override
  FutureOr<void> handle(
    CacheFlow<T> cacheFlow,
    Flow<T> originalFlow,
    FlowCollector<T> collector,
  ) async {
    try {
      final cacheOrElseFetch = CacheOrElseFetch(maxAge: maxAge);
      await cacheOrElseFetch.handle(cacheFlow, originalFlow, collector);
    } catch (e) {
      if (e is CombinedFlowException && e.errors.length == 1) {
        await cacheFlow.collect(collector.emit);
        return;
      }
      rethrow;
    }
  }
}

extension _CacheFlowX<T> on CacheFlow<T> {
  Future<bool> hasExpired(Duration maxAge) async {
    try {
      final cacheAge = await this.cacheAge();
      return cacheAge.inMilliseconds > maxAge.inMilliseconds;
    } catch (e) {
      return true;
    }
  }
}
