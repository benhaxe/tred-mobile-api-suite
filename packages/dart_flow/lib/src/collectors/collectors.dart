import 'dart:async';

import 'package:dart_flow/src/collectors/flow_collector.dart';

final class FlowCollectorImpl<T> implements FlowCollector<T> {
  final EventSink<T> _sink;

  FlowCollectorImpl(this._sink);

  @override
  void addError(Object e, [StackTrace? trace]) => _sink.addError(e, trace);

  @override
  void emit(T value) => _sink.add(value);

  @override
  void close() => _sink.close();
}
