/// Custom exception hierarchy for predictable domain error handling.
abstract class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

class InvalidOrderException extends AppException {
  const InvalidOrderException(super.message);
}

class InsufficientBalanceException extends AppException {
  const InsufficientBalanceException(super.message);
}

class InsufficientHoldingsException extends AppException {
  const InsufficientHoldingsException(super.message);
}

class StorageException extends AppException {
  const StorageException(super.message);
}

class WatchlistValidationException extends AppException {
  const WatchlistValidationException(super.message);
}
