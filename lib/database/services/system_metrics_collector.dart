import '../../models/telemetry_record.dart';

class SystemMetricsCollector {
  final List<TelemetryRecord> _records = [];

  List<TelemetryRecord> get records =>
      List.unmodifiable(_records);

  void addMetrics({
    required String serverId,
    required double cpuUsage,
    required double memoryUsage,
    required double diskUsage,
  }) {
    _validatePercentage('CPU usage', cpuUsage);
    _validatePercentage('Memory usage', memoryUsage);
    _validatePercentage('Disk usage', diskUsage);

    _records.add(
      TelemetryRecord(
        serverId: serverId,
        source: TelemetrySource.systemMetrics,
        timestamp: DateTime.now(),
        cpuUsage: cpuUsage,
        memoryUsage: memoryUsage,
        diskUsage: diskUsage,
      ),
    );
  }

  void _validatePercentage(String name, double value) {
    if (!value.isFinite || value < 0 || value > 100) {
      throw ArgumentError(
        '$name must be between 0 and 100.',
      );
    }
  }

  double get averageCpuUsage =>
      _average(_records.map((r) => r.cpuUsage!));

  double get averageMemoryUsage =>
      _average(_records.map((r) => r.memoryUsage!));

  double get averageDiskUsage =>
      _average(_records.map((r) => r.diskUsage!));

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