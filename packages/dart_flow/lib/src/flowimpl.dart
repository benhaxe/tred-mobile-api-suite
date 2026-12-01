import 'dart:async';

import 'package:dart_flow/flow.dart';
import 'package:dart_flow/src/collectors/collectors.dart';
import 'package:dart_flow/src/collectors/safe_collector.dart';
import 'package:dart_flow/src/task_pool_executor.dart';

class ExperimentalFlowApi {
  const ExperimentalFlowApi();
}

@ExperimentalFlowApi()
abstract interface class Flow<T> {
  Flow();

  factory Flow.empty() => flow((_) => null);

  FutureOr<void> collect(FutureOr<void> Function(T value) collector) => ();

  SafeCollector collectSafely(FutureOr<void> Function(T value) collector) =>
      SafeCollector();

  static Flow<T> merge<T>(List<Flow<T>> flows) => MergeFlow<T>(flows);

  static Flow<T> combineLatest<T>(
    List<Flow<dynamic>> flows,
    Combiner<T> combiner,
  ) => CombineLatestFlow<T>(flows, combiner);

  static Flow<T> race<T>(List<Flow<T>> flows) => RaceFlow<T>(flows);
}

abstract class AbstractFlow<T> extends Flow<T> {
  AbstractFlow({StreamController<T>? controller}) {
    _controller = controller ?? StreamController.broadcast(sync: false);
    _flowCollector = FlowCollectorImpl(_controller!.sink);
    _controller?.onListen = onListen;
  }

  FlowCollector<T>? _flowCollector;
  StreamController<T>? _controller;
  StreamSubscription<T>? _subscription;

  void onListen() async {
    final taskPool = currentTaskPool();
    try {
      taskPool?.registerTask(
        Task(
          ExecutionType.signalInvocation,
          close: _dispose,
          invocationId: _controller.hashCode,
        ),
      );
      await invokeSafely(_flowCollector!);
    } catch (e) {
      _controller?.addError(e);
    } finally {
      taskPool?.registerTask(
        Task(ExecutionType.signalClosure, invocationId: _controller.hashCode),
      );
    }
  }

  @override
  FutureOr<void> collect(FutureOr<void> Function(T value) collector) async {
    final context = currentTaskPool() ?? TaskPoolExecutor();

    return runZoned(
      () {
        final completer = Completer();
        context.registerTask(Task(ExecutionType.signalCollection));

        collectSafely(collector)
            .collectWith(_flowCollector!)
            .tryCatch((e) => completer.completeError(e))
            .done(() {
              _flowCollector!.close();
              if (!completer.isCompleted) completer.complete();
            });

        return completer.future;
      },
      zoneSpecification: context.config,
      zoneValues: {#flow.context: context},
    );
  }

  @override
  SafeCollector collectSafely(FutureOr<void> Function(T value) collector) {
    _closeSubscription();
    _ensureActive();

    int pendingCollection = 0;
    bool hasSignaledDoneEvent = false;

    final safeCollector = SafeCollector();

    void scheduleTask(FutureOr<void> action) async {
      try {
        pendingCollection++;
        await action;
      } catch (e, s) {
        safeCollector.sendError(e, s);
      } finally {
        pendingCollection--;
        if (hasSignaledDoneEvent && pendingCollection == 0) {
          safeCollector.onDone();
          _closeSubscription();
        }
      }
    }

    _subscription = _controller?.stream.listen(
      (value) => scheduleTask(collector(value)),
      cancelOnError: false,
      onError: (e, s) => scheduleTask(safeCollector.sendError(e, s)),
      onDone: () {
        hasSignaledDoneEvent = true;
        if (pendingCollection == 0) {
          safeCollector.onDone();
          _closeSubscription();
        }
      },
    );

    return safeCollector;
  }

  void _ensureActive() {
    if (null == _controller || true == _controller?.isClosed) {
      _controller = StreamController.broadcast(sync: false);
      _flowCollector = FlowCollectorImpl(_controller!.sink);
      _controller!.onListen = onListen;
    }
  }

  void _dispose() {
    _controller?.close();
    _controller = null;
  }

  void _closeSubscription() {
    _subscription?.cancel();
    _subscription = null;
  }

  Future<void> invokeSafely(FlowCollector<T> collector);
}

final class SafeFlow<T> extends AbstractFlow<T> {
  final FutureOr<void> Function(FlowCollector<T>) block;

  SafeFlow(this.block) : super();

  @override
  Future<void> invokeSafely(FlowCollector<T> collector) async {
    return block.call(collector);
  }
}

class MergeFlow<T> extends AbstractFlow<T> {
  final List<Flow<T>> flows;

  MergeFlow(this.flows);

  @override
  Future<void> invokeSafely(FlowCollector<T> collector) async {
    if (flows.isEmpty) return;

    bool hasError = false;

    final futures = flows.map((flow) async {
      try {
        await flow.collect((value) {
          if (hasError) return;
          collector.emit(value);
        });
      } catch (e, st) {
        if (!hasError) {
          hasError = true;
          collector.addError(e, st);
        }
      }
    });

    await Future.wait(futures);
  }
}

typedef Combiner<T> = T Function(List<dynamic> values);

class CombineLatestFlow<T> extends AbstractFlow<T> {
  final List<Flow<dynamic>> flows;
  final Combiner<T> combiner;

  CombineLatestFlow(this.flows, this.combiner);

  @override
  Future<void> invokeSafely(FlowCollector<T> collector) async {
    if (flows.isEmpty) return;

    final collectedValues = List<dynamic>.filled(flows.length, null);
    final isValueCollected = List<bool>.filled(flows.length, false);
    bool hasError = false;

    final futures = flows.asMap().entries.map((entry) async {
      if (hasError) return;

      final index = entry.key;
      final flow = entry.value;

      try {
        await flow.collect((value) {
          if (hasError) return;

          collectedValues[index] = value;
          isValueCollected[index] = true;

          if (isValueCollected.every((collected) => collected)) {
            try {
              final values = List<dynamic>.from(collectedValues);
              collector.emit(combiner(values));
            } catch (e, st) {
              hasError = true;
              collector.addError(e, st);
            }
          }
        });
      } catch (e, st) {
        if (!hasError) {
          hasError = true;
          collector.addError(e, st);
        }
      }
    });

    await Future.wait(futures);
  }
}

class RaceFlow<T> extends AbstractFlow<T> {
  final List<Flow<T>> flows;

  RaceFlow(this.flows);

  @override
  Future<void> invokeSafely(FlowCollector<T> collector) async {
    if (flows.isEmpty) return;

    bool hasWinner = false;
    bool hasError = false;
    int? winnerIndex;

    final futures = flows.asMap().entries.map((entry) async {
      final index = entry.key;

      if (hasError || (hasWinner && index != winnerIndex)) return;

      try {
        await entry.value.collect((value) {
          if (!hasError && !hasWinner) {
            hasWinner = true;
            winnerIndex = index;
            collector.emit(value);
          } else if (index == winnerIndex && !hasError) {
            collector.emit(value);
          }
        });
      } catch (e, st) {
        if (!hasWinner) {
          hasError = true;
          collector.addError(e, st);
        }
      }
    });

    await Future.wait(futures);
  }
}
