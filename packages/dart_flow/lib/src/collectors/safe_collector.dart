import 'dart:async';

import 'package:dart_flow/src/collectors/flow_collector.dart';

class SafeCollector {
  FlowCollector<dynamic>? _collector;
  Function()? _onDone;
  Function? _onError;

  void onError(e, [StackTrace? trace]) async {
    if (null != _onError) {
      if (_onError is Function(dynamic, dynamic)) {
        await _onError?.call(e, trace);
      } else if (_onError is Function(dynamic)) {
        await _onError?.call(e);
      }
    } else {
      _collector?.addError(e);
    }
  }

  void onDone() {
    if (null != _onDone) {
      _onDone?.call();
    } else {
      _collector?.close();
    }
  }

  SafeCollector collectWith(FlowCollector<dynamic> collector) {
    _collector = collector;
    return this;
  }

  SafeCollector tryCatch(Function onError) {
    _onError = onError;
    return this;
  }

  SafeCollector done(void Function() onDone) {
    _onDone = onDone;
    return this;
  }

  FutureOr<void> sendError(Object a, [StackTrace? trace]) async {
    return onError(a, trace);
  }

  void destroy() {
    _collector = null;
  }
}
