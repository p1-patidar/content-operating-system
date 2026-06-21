class AppError {
  final String message; // The user-facing friendly message
  final String code;    // The technical error code (e.g., GEMINI_403)
  final String? details; // Underlying exception details (for logs)
  final bool isUserSafe; // Whether 'message' is safe to show directly to the user
  final DateTime timestamp;

  AppError({
    required this.message,
    required this.code,
    this.details,
    this.isUserSafe = true,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  @override
  String toString() => '[$code] $message';

  /// Creates an error from a generic exception
  factory AppError.fromException(dynamic e, [StackTrace? s]) {
    final str = e.toString();
    if (str.contains("SocketException") || str.contains("Network")) {
      return AppError(
        message: "Network connection lost. Please check your internet.",
        code: "NET_ERR",
        details: "$str\n$s",
      );
    }
    return AppError(
      message: "An unexpected error occurred.",
      code: "UNKNOWN_ERR",
      details: "$str\n$s",
      isUserSafe: false,
    );
  }
}
