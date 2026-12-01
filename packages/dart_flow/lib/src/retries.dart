import 'dart:async';
import 'dart:math';

abstract class RetryPolicy {
  FutureOr<bool> retry<T>(int attempts);

  factory RetryPolicy.exponentialBackOff({
    Duration baseDelay,
    int maxAttempts,
    int multiplier,
    Duration maxDelay,
  }) = _ExponentialBackOff;

  factory RetryPolicy.randomisedBackoff({
    Duration baseDelay,
    Duration maxDelay,
    int maxAttempts,
  }) = _RandomisedBackoff;

  factory RetryPolicy.linearBackoff({
    Duration baseDelay,
    Duration maxDelay,
    int maxAttempts,
    int multiplier,
  }) = _LinearBackoff;

  factory RetryPolicy.circuitBreaker({
    int failureThreshold,
    int maxAttempts,
    Duration resetTimeout,
    int halfOpenThreshold,
    ({Duration start, Duration end}) coolDownTime,
  }) = _CircuitBreakerRetryPolicy;

  factory RetryPolicy.noRetry() = _NoRetryPolicy;

  factory RetryPolicy.fixedInterval({Duration delay, int maxAttempts}) =
      _FixedIntervalRetryPolicy;

  factory RetryPolicy.decorrelatedJitter({
    Duration baseDelay,
    int maxAttempts,
    int multiplier,
    Duration maxDelay,
    double jitterFactor,
  }) = _DecorrelatedJitterRetryPolicy;
}

final class _NoRetryPolicy implements RetryPolicy {
  @override
  FutureOr<bool> retry<T>(int attempts) => false;
}

final class _ExponentialBackOff implements RetryPolicy {
  final Duration baseDelay;
  final int multiplier;
  final int maxAttempts;
  final Duration maxDelay;

  _ExponentialBackOff({
    this.baseDelay = const Duration(milliseconds: 2000),
    this.maxAttempts = 20,
    this.multiplier = 2,
    this.maxDelay = const Duration(milliseconds: 400000),
  });

  @override
  FutureOr<bool> retry<T>(int attempts) async {
    int delay = baseDelay.inMilliseconds * (multiplier ^ (attempts - 1));
    delay = delay.clamp(0, maxDelay.inMilliseconds);
    await Future.delayed(Duration(milliseconds: delay));
    return attempts < maxAttempts;
  }
}

enum _CircuitState { closed, open, halfOpen }

class _CircuitBreakerRetryPolicy implements RetryPolicy {
  final int failureThreshold;
  final int maxAttempts;
  final Duration resetTimeout;
  final int halfOpenThreshold;
  final ({Duration start, Duration end}) coolDownTime;

  _CircuitState state = _CircuitState.closed;
  int halfOpenAttempts = 0;

  _CircuitBreakerRetryPolicy({
    this.failureThreshold = 4,
    this.maxAttempts = 20,
    this.resetTimeout = const Duration(milliseconds: 10000),
    this.halfOpenThreshold = 2,
    this.coolDownTime = const (
      start: Duration(milliseconds: 1000),
      end: Duration(milliseconds: 2000),
    ),
  });

  @override
  FutureOr<bool> retry<T>(int attempts) async {
    if (attempts >= maxAttempts) {
      state = _CircuitState.closed;
      halfOpenAttempts = 0;
      return false;
    }
    return await _transitionState(attempts);
  }

  Future<bool> _transitionState(int attempts) async {
    switch (state) {
      case _CircuitState.closed:
        if (attempts >= failureThreshold) {
          state = _CircuitState.open;
          return _transitionState(attempts);
        }
        return true;
      case _CircuitState.open:
        await Future.delayed(resetTimeout);
        state = _CircuitState.halfOpen;
        halfOpenAttempts = 0;
        return _transitionState(attempts);
      case _CircuitState.halfOpen:
        if (attempts == 0) {
          state = _CircuitState.closed;
        } else if (halfOpenAttempts < halfOpenThreshold) {
          halfOpenAttempts++;
          if (halfOpenAttempts == halfOpenThreshold) {
            final coolDownPeriod = Random()
                .nextInt(coolDownTime.end.inMilliseconds)
                .clamp(
                  coolDownTime.start.inMilliseconds,
                  coolDownTime.end.inMilliseconds,
                );
            await Future.delayed(Duration(milliseconds: coolDownPeriod));
            state = _CircuitState.open;
          }
        }
        return true;
    }
  }
}

final class _FixedIntervalRetryPolicy implements RetryPolicy {
  final Duration delay;
  final int maxAttempts;

  _FixedIntervalRetryPolicy({
    this.delay = const Duration(milliseconds: 2000),
    this.maxAttempts = 20,
  });

  @override
  FutureOr<bool> retry<T>(int attempts) async {
    await Future.delayed(delay);
    return attempts < maxAttempts;
  }
}

final class _DecorrelatedJitterRetryPolicy implements RetryPolicy {
  final Duration baseDelay;
  final int multiplier;
  final int maxAttempts;
  final Duration maxDelay;
  final double jitterFactor;

  _DecorrelatedJitterRetryPolicy({
    this.baseDelay = const Duration(milliseconds: 2000),
    this.maxAttempts = 20,
    this.multiplier = 2,
    this.maxDelay = const Duration(milliseconds: 400000),
    this.jitterFactor = 0.5,
  });

  @override
  FutureOr<bool> retry<T>(int attempts) async {
    int delay = baseDelay.inMilliseconds * (multiplier ^ (attempts - 1));
    final jitterAmount = (Random().nextDouble() * delay * jitterFactor).toInt();
    delay = (delay + jitterAmount).clamp(0, maxDelay.inMilliseconds);
    await Future.delayed(Duration(milliseconds: delay));
    return attempts < maxAttempts;
  }
}

final class _RandomisedBackoff implements RetryPolicy {
  final Duration baseDelay;
  final Duration maxDelay;
  final int maxAttempts;

  _RandomisedBackoff({
    this.baseDelay = const Duration(milliseconds: 2000),
    this.maxDelay = const Duration(milliseconds: 400000),
    this.maxAttempts = 20,
  }) : assert(baseDelay <= maxDelay);

  @override
  FutureOr<bool> retry<T>(int attempts) async {
    final int delay =
        Random().nextInt(maxDelay.inMilliseconds - baseDelay.inMilliseconds) +
        baseDelay.inMilliseconds;
    await Future.delayed(Duration(milliseconds: delay));
    return attempts < maxAttempts;
  }
}

final class _LinearBackoff implements RetryPolicy {
  final Duration baseDelay;
  final Duration maxDelay;
  final int maxAttempts;
  final int multiplier;

  _LinearBackoff({
    this.baseDelay = const Duration(milliseconds: 2000),
    this.maxDelay = const Duration(milliseconds: 400000),
    this.maxAttempts = 20,
    this.multiplier = 1,
  }) : assert(baseDelay <= maxDelay);

  @override
  FutureOr<bool> retry<T>(int attempts) async {
    int delay = baseDelay.inMilliseconds * (multiplier * attempts);
    delay = delay.clamp(0, maxDelay.inMilliseconds);
    await Future.delayed(Duration(milliseconds: delay));
    return attempts < maxAttempts;
  }
}
