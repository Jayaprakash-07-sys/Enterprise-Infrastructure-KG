import '../../models/telemetry_record.dart';
class ApplicationLogEntry {
  final String serverId;
  final String message;
  final String level;
  final DateTime timestamp;
  final double responseTime;

  const ApplicationLogEntry({
    required this.serverId,
    required this.message,
    required this.level,
    required this.timestamp,
    required this.responseTime,
  });

  Map<String, dynamic> toMap() {
    return {
      'serverId': serverId,
      'message': message,
      'level': level,
      'timestamp': timestamp.toIso8601String(),
      'responseTime': responseTime,
    };
  }
}

class ApplicationLogCollector {
  final List<ApplicationLogEntry> _logs = [];

  List<ApplicationLogEntry> get logs =>
      List.unmodifiable(_logs);

  void addLog({
    required String serverId,
    required String message,
    required String level,
    required double responseTime,
  }) {
    _logs.add(
      ApplicationLogEntry(
        serverId: serverId,
        message: message,
        level: level.toUpperCase(),
        timestamp: DateTime.now(),
        responseTime: responseTime,
      ),
    );
  }

  int get totalLogs => _logs.length;

  int get errorCount =>
      _logs.where((log) =>
          log.level == 'ERROR' ||
          log.level == 'CRITICAL').length;

  int get warningCount =>
      _logs.where((log) => log.level == 'WARNING').length;

  double get averageResponseTime {
    if (_logs.isEmpty) return 0;

    final total = _logs.fold<double>(
      0,
      (sum, log) => sum + log.responseTime,
    );

    return total / _logs.length;
  }

  double get errorRate {
    if (_logs.isEmpty) return 0;

    return errorCount / _logs.length;
  }

  TelemetryRecord? generateTelemetry() {
    if (_logs.isEmpty) return null;

    return TelemetryRecord(
      serverId: _logs.last.serverId,
      source: TelemetrySource.applicationLogs,
      timestamp: DateTime.now(),
      responseTime: averageResponseTime,
      errorRate: errorRate,
    );
  }

  void clearLogs() {
    _logs.clear();
  }
}