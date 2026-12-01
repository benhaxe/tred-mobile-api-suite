abstract class FlowCollector<T> {
  void addError(Object e, [StackTrace? trace]);

  void close();

  void emit(T value);
}
