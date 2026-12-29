import '../../models/telemetry_record.dart';

class DatabaseMetricsCollector {
  final List<TelemetryRecord> _records = [];

  List<TelemetryRecord> get records =>
      List.unmodifiable(_records);

  // Existing method: manually add database metrics.
  void addDatabaseMetrics({
    required String serverId,
    required double connections,
    required double responseTime,
    required double errorRate,
  }) {
    _validateValue('Database connections', connections);
    _validateValue('Response time', responseTime);

    if (!errorRate.isFinite ||
        errorRate < 0 ||
        errorRate > 1) {
      throw ArgumentError(
        'Error rate must be between 0 and 1.',
      );
    }

    _records.add(
      TelemetryRecord(
        serverId: serverId,
        source: TelemetrySource.database,
        timestamp: DateTime.now(),
        dbConnections: connections,
        responseTime: responseTime,
        errorRate: errorRate,
      ),
    );
  }

  // New method: accept metrics collected by SQLiteMonitor.
  void addSQLiteMetrics({
    required String serverId,
    required double activeConnections,
    required double averageResponseTime,
    required int totalQueries,
    required int errorCount,
  }) {
    if (totalQueries < 0 || errorCount < 0) {
      throw ArgumentError(
        'Query counts cannot be negative.',
      );
    }

    if (errorCount > totalQueries) {
      throw ArgumentError(
        'Error count cannot exceed total queries.',
      );
    }

    final errorRate = totalQueries == 0
        ? 0.0
        : errorCount / totalQueries;

    addDatabaseMetrics(
      serverId: serverId,
      connections: activeConnections,
      responseTime: averageResponseTime,
      errorRate: errorRate,
    );
  }

  void _validateValue(String name, double value) {
    if (!value.isFinite || value < 0) {
      throw ArgumentError(
        '$name must be a non-negative finite number.',
      );
    }
  }

  double get averageConnections =>
      _average(_records.map((r) => r.dbConnections!));

  double get averageResponseTime =>
      _average(_records.map((r) => r.responseTime!));

  double get averageErrorRate =>
      _average(_records.map((r) => r.errorRate!));

  double _average(Iterable<double> values) {
    if (values.isEmpty) return 0;

    final list = values.toList();

    return list.reduce((a, b) => a + b) / list.length;
  }

  TelemetryRecord? getLatestMetrics() {
    if (_records.isEmpty) return null;

    return _records.last;
  }

  void clearMetrics() {
    _records.clear();
  }
}