import 'dart:async';

import 'package:dart_flow/flow.dart';

@ExperimentalFlowApi()
class Timeout<T> extends AbstractFlow<T> {
  Timer? timer;
  final completer = Completer();
  final Flow<T> upstreamFlow;
  final Duration duration;
  final Zone _context = Zone.current.parent ?? Zone.root;

  Timeout(this.upstreamFlow, this.duration) : super();

  void registerTimer() {
    if (completer.isCompleted) return;
    _context.run(() {
      timer?.cancel();
      timer = Timer(duration, () {
        completer.completeError(TimeoutCancellationException(duration));
      });
    });
  }

  void _closeTimer() {
    _context.run(() {
      timer?.cancel();
      timer = null;
    });
  }

  @override
  Future<void> invokeSafely(FlowCollector<T> collector) async {
    registerTimer();

    upstreamFlow
        .collectSafely((value) {
          if (!completer.isCompleted) {
            collector.emit(value);
            timer?.cancel();
            registerTimer();
          }
        })
        .collectWith(collector)
        .done(() {
          if (!completer.isCompleted) completer.complete();
        })
        .tryCatch((cause) {
          collector.addError(cause);
        });

    try {
      await Future.wait([completer.future], eagerError: true);
    } catch (e) {
      collector.addError(e);
    } finally {
      _closeTimer();
    }
  }
}
