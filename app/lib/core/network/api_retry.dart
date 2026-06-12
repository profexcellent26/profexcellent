import 'dart:async';

/// Retries a transient failure (network / 5xx). Does not retry 4xx business errors.
Future<T> withApiRetry<T>(
  Future<T> Function() run, {
  int maxAttempts = 3,
  Duration initialDelay = const Duration(milliseconds: 400),
}) async {
  Object? last;
  for (var attempt = 0; attempt < maxAttempts; attempt++) {
    try {
      return await run();
    } catch (e, st) {
      last = e;
      if (attempt >= maxAttempts - 1) {
        Error.throwWithStackTrace(e, st);
      }
      await Future<void>.delayed(initialDelay * (attempt + 1));
    }
  }
  throw last ?? StateError('withApiRetry');
}
