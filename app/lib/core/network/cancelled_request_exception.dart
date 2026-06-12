/// Thrown when a [CancelToken] aborts an in-flight request (e.g. superseded search).
class CancelledRequestException implements Exception {
  const CancelledRequestException();
}
