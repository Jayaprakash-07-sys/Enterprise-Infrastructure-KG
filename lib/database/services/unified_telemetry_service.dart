import '../../models/telemetry_record.dart';
import '../../services/anomaly_detection_service.dart';
import 'application_log_collector.dart';
import 'system_metrics_collector.dart';
import 'network_metrics_collector.dart';
import 'database_metrics_collector.dart';

class UnifiedTelemetryService {
  final ApplicationLogCollector applicationLogs =
      ApplicationLogCollector();

  final SystemMetricsCollector systemMetrics =
      SystemMetricsCollector();

  final NetworkMetricsCollector networkMetrics =
      NetworkMetricsCollector();

  final DatabaseMetricsCollector databaseMetrics =
      DatabaseMetricsCollector();

  final AnomalyDetectionService aiService;

  UnifiedTelemetryService({
    required this.aiService,
  });

  // Combine the latest metrics from all collectors.
  TelemetryRecord? combineLatestMetrics({
    required String serverId,
  }) {
    final system = systemMetrics.getLatestMetrics();
    final network = networkMetrics.getLatestMetrics();
    final database = databaseMetrics.getLatestMetrics();

    if (system == null || network == null || database == null) {
      return null;
    }

    final combined = TelemetryRecord(
      serverId: serverId,
      source: TelemetrySource.systemMetrics,
      timestamp: DateTime.now(),
      cpuUsage: system.cpuUsage,
      memoryUsage: system.memoryUsage,
      diskUsage: system.diskUsage,
      networkIn: network.networkIn,
      networkOut: network.networkOut,
      responseTime: database.responseTime,
      dbConnections: database.dbConnections,
      errorRate: database.errorRate,
    );

    return combined.isComplete ? combined : null;
  }

  // Analyze directly supplied telemetry.
  Future<Map<String, dynamic>> analyzeTelemetryRecord({
    required TelemetryRecord telemetry,
  }) {
    if (!telemetry.isComplete) {
      throw StateError(
        'Live telemetry is incomplete. '
        'All eight AI features are required.',
      );
    }

    final features = telemetry.toAiFeatureVector();

    // Use the synchronous method currently resolved
    // by Flutter's analyzer.
    final Map<String, dynamic> result =
        aiService.detectAnomaly(features);

    return Future.value({
      ...result,
      'serverId': telemetry.serverId,
      'timestamp': telemetry.timestamp.toIso8601String(),
      'telemetry': telemetry.toMap(),
    });
  }

  // Analyze metrics from existing collectors.
  Future<Map<String, dynamic>> analyzeLatestTelemetry({
    required String serverId,
  }) {
    final telemetry = combineLatestMetrics(
      serverId: serverId,
    );

    if (telemetry == null) {
      throw StateError(
        'Incomplete telemetry. '
        'Collect system, network and database metrics first.',
      );
    }

    return analyzeTelemetryRecord(
      telemetry: telemetry,
    );
  }
}