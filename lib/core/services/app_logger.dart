import 'package:logger/logger.dart';

/// Application-wide logger instance.
/// Replaces scattered debugPrint calls with structured logging.
final log = Logger(
  printer: PrettyPrinter(
    methodCount: 0,
    errorMethodCount: 5,
    lineLength: 80,
    colors: true,
    printEmojis: true,
    dateTimeFormat: DateTimeFormat.none,
  ),
);

/// A minimal logger for high-frequency operations (e.g. location updates).
/// Uses a shorter format to avoid flooding the console.
final logMinimal = Logger(
  printer: PrettyPrinter(
    methodCount: 0,
    errorMethodCount: 3,
    lineLength: 60,
    colors: true,
    printEmojis: false,
    dateTimeFormat: DateTimeFormat.none,
  ),
  level: Level.info,
);
