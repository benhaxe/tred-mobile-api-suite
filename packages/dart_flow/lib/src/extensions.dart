import 'dart:async';

import 'package:dart_flow/src/collectors/safe_collector.dart';
import 'package:dart_flow/src/operators/cache.dart';
import 'package:dart_flow/src/exceptions/flow_exception.dart';
import 'package:dart_flow/src/operators/timeout.dart';
import 'package:dart_flow/src/retries.dart';
import 'package:dart_flow/src/operators/distinct.dart';
import 'package:dart_flow/src/flowimpl.dart';
import 'package:dart_flow/src/collectors/flow_collector.dart';
import 'package:dart_flow/src/builders.dart';

extension FlowX<T> on Flow<T> {
  Stream<T> asStream() => _FlowToStream(this);

  Future<T> asFuture() => _flowToFuture(this);

  Future<T> get last => _flowToFutureLast(this);

  Flow<U> map<U>(FutureOr<U> Function(T value) transform) {
    return flow((collector) async {
      collectSafely(
        (value) async => collector.emit(await transform(value)),
      ).collectWith(collector);
    });
  }

  Flow<U> mapNotNull<U>(FutureOr<U> Function(T value) transform) =>
      flow((collector) async {
        await collect((value) async {
          final result = await transform(value);
          if (result != null) collector.emit(result);
        });
      });

  Flow<U> flatMap<U>(Flow<U> Function(T value) action) =>
      flow((collector) async {
        collectSafely((value) async {
          action(value).collectSafely(collector.emit).collectWith(collector);
        }).collectWith(collector).done(() {});
      });

  Flow<T> filter(FutureOr<bool> Function(T value) action) =>
      flow<T>((collector) async {
        collectSafely((value) async {
          if (await action(value)) collector.emit(value);
        }).collectWith(collector);
      });

  Flow<T> filterNotNull() => filter((value) => value != null);

  Flow<T> catchError(
    FutureOr<void> Function(dynamic, FlowCollector<T>) action,
  ) {
    return flow<T>((collector) async {
      collectSafely(collector.emit).collectWith(collector).tryCatch((e) async {
        try {
          await action(e, collector);
        } catch (e) {
          collector.addError(e);
        }
      });
    });
  }

  Flow<T> onStart(FutureOr<void> Function(FlowCollector<T>) action) =>
      flow((collector) async {
        try {
          await action(collector);
        } catch (e) {
          collector.addError(e);
        }
        collectSafely(collector.emit).collectWith(collector);
      });

  Flow<T> onEach(FutureOr<void> Function(T value) action) =>
      flow<T>((collector) {
        collectSafely((value) async {
          try {
            await action(value);
            collector.emit(value);
          } catch (e) {
            collector.addError(e);
          }
        }).collectWith(collector);
      });

  Flow<T> distinctUntilChanged({
    bool Function(T? previousKey, T? nextKey)? areEquivalent,
  }) => Distinct(upstreamFlow: this, equivalenceMethod: areEquivalent).call();

  Flow<T> distinctUntilChangedBy<K>(K Function(T value) keySelector) =>
      Distinct<K, T>(upstreamFlow: this, keySelector: keySelector).call();

  Flow<T> onEmpty(FutureOr<void> Function(FlowCollector<T>) action) {
    return flow<T>((collector) async {
      bool isEmpty = true;
      collectSafely((value) {
            isEmpty = false;
            collector.emit(value);
          })
          .collectWith(collector)
          .tryCatch((e) {
            isEmpty = false;
            collector.addError(e);
          })
          .done(() async {
            if (isEmpty) await action.call(collector);
            collector.close();
          });
    });
  }

  Flow<T> onCompletion(
    FutureOr<void> Function(Exception?, FlowCollector<T>) action,
  ) {
    return flow<T>((collector) async {
      collectSafely(collector.emit).collectWith(collector).done(() {
        try {
          action(null, collector);
          collector.close();
        } finally {}
      });
    });
  }

  Flow<T> timeout(Duration duration) => Timeout<T>(this, duration);

  Flow<T> retryWhen(FutureOr<bool> Function(Exception, int) action) {
    return flow<T>((collector) async {
      int attempts = 0;
      FutureOr<void> internalRetry() async {
        try {
          await collect(collector.emit);
        } catch (e) {
          if (await action(e.toException(), attempts)) {
            attempts++;
            await internalRetry();
          } else {
            collector.addError(e);
          }
        }
        collector.close();
      }

      await internalRetry();
    });
  }

  Flow<T> retryWith(RetryPolicy Function(Exception cause) action) {
    RetryPolicy? retryPolicy;
    Exception? previousException;
    return retryWhen((cause, attempts) async {
      if (null != retryPolicy && previousException.isIdenticalWith(cause)) {
        return await retryPolicy?.retry(attempts) ?? false;
      } else {
        retryPolicy = action(cause);
        previousException = cause;
        return await retryPolicy?.retry(attempts) ?? false;
      }
    });
  }

  Flow<T> cache(CacheFlow<T> cacheFlow, CacheStrategy<T> strategy) {
    return flow<T>((collector) async {
      await strategy.handle(cacheFlow, this, collector);
    });
  }

  Flow<T> mergeWith(Iterable<Flow<T>> flows) {
    return MergeFlow<T>([this, ...flows]);
  }

  Flow<R> combineLatestWith<R>(Iterable<Flow> flows, Combiner<R> combiner) {
    return CombineLatestFlow<R>([this, ...flows], combiner);
  }

  Flow<T> raceWith(Iterable<Flow<T>> flows) {
    return RaceFlow<T>([this, ...flows]);
  }

  Flow<T> startWith(T value) {
    return flow<T>((collector) async {
      collector.emit(value);
      await collect(collector.emit);
    });
  }
}

class _FlowToStream<T> extends Stream<T> {
  final Flow<T> _flow;
  StreamSubscription<T>? _subscription;

  late final _testStreamController = StreamController<T>(
    onListen: _onListen,
    onPause: () => _subscription!.pause(),
    onResume: () => _subscription!.resume(),
    onCancel: () => _subscription!.cancel(),
  );

  _FlowToStream(this._flow);

  void _onListen() async {
    await _flow
        .catchError((p0, p1) async {
          _testStreamController.addError(p0);
        })
        .onCompletion((p0, emitter) {
          _testStreamController.close();
        })
        .collect((value) {
          _testStreamController.add(value);
        });
  }

  @override
  StreamSubscription<T> listen(
    void Function(T event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    _subscription = _testStreamController.stream.listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
    return _subscription!;
  }
}

Future<T> _flowToFuture<T>(Flow<T> flow) async {
  final completer = Completer<T>();
  SafeCollector? collector;
  collector = flow.collectSafely((a) {
    completer.complete(a);
    collector?.onDone();
  })..tryCatch((e) => completer.completeError(e));
  return completer.future;
}

Future<T> _flowToFutureLast<T>(Flow<T> flow) async {
  final completer = Completer<T>();
  T? lastValue;
  bool hadValue = false;
  flow
      .collectSafely((value) {
        lastValue = value;
        hadValue = true;
      })
      .tryCatch((e) {
        if (!completer.isCompleted) completer.completeError(e);
      })
      .done(() {
        if (completer.isCompleted) return;
        if (hadValue) {
          completer.complete(lastValue as T);
        } else {
          completer.completeError(StateError('Flow was empty'));
        }
      });
  return completer.future;
}

extension StreamX<T> on Stream<T> {
  Flow<T> asFlow() {
    return flow((collector) async {
      await for (var value in this) {
        collector.emit(value);
      }
    });
  }
}

extension FutureX<T> on Future<T> {
  Flow<T> asFlow() {
    return flow((collector) async {
      collector.emit(await this);
    });
  }
}

extension DurationX on num {
  Duration get microseconds => Duration(microseconds: toInt());
  Duration get milliseconds => Duration(milliseconds: toInt());
  Duration get seconds => Duration(seconds: toInt());
  Duration get minutes => Duration(minutes: toInt());
  Duration get hours => Duration(hours: toInt());
  Duration get days => Duration(days: toInt());
}
