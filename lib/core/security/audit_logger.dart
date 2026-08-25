import 'dart:developer' as dev;

enum AuditEventType {
  userLogin,
  userLogout,
  saleCreated,
  saleRefunded,
  priceModified,
  inventoryAdjusted,
  settingsChanged,
  securityWarning,
}

class AuditLogger {
  static void logEvent({
    required AuditEventType type,
    required String userId,
    required String message,
    Map<String, dynamic>? metadata,
  }) {
    final timestamp = DateTime.now().toUtc().toIso8601String();
    final logEntry = {
      'timestamp': timestamp,
      'eventType': type.name,
      'userId': userId,
      'message': message,
      'metadata': metadata ?? {},
    };

    // Log to console / structured logging stream
    dev.log(
      '[${type.name.toUpperCase()}] $message',
      time: DateTime.now(),
      name: 'OpenPOS.Audit',
      error: logEntry,
    );
  }
}
