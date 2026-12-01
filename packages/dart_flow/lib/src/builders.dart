import 'dart:async';

import 'package:dart_flow/src/collectors/flow_collector.dart';
import 'package:dart_flow/src/flowimpl.dart';

Flow<T> flow<T>(FutureOr<void> Function(FlowCollector<T> collector) action) {
  return SafeFlow<T>(action);
}

Flow<T> flowOf<T>(Iterable<T> elements) => flow((collector) {
  for (var element in elements) {
    collector.emit(element);
  }
});
