import '../../models/telemetry_record.dart';

class NetworkMetricsCollector {
  final List<TelemetryRecord> _records = [];

  List<TelemetryRecord> get records =>
      List.unmodifiable(_records);

  void addNetworkMetrics({
    required String serverId,
    required double networkIn,
    required double networkOut,
    required double latency,
  }) {
    _validateValue('Network input', networkIn);
    _validateValue('Network output', networkOut);
    _validateValue('Latency', latency);

    _records.add(
      TelemetryRecord(
        serverId: serverId,
        source: TelemetrySource.network,
        timestamp: DateTime.now(),
        networkIn: networkIn,
        networkOut: networkOut,
        responseTime: latency,
      ),
    );
  }

  void _validateValue(String name, double value) {
    if (!value.isFinite || value < 0) {
      throw ArgumentError(
        '$name must be a non-negative finite number.',
      );
    }
  }

  double get averageNetworkIn =>
      _average(_records.map((r) => r.networkIn!));

  double get averageNetworkOut =>
      _average(_records.map((r) => r.networkOut!));

  double get averageLatency =>
      _average(_records.map((r) => r.responseTime!));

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