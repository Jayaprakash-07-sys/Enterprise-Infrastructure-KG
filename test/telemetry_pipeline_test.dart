import 'package:flutter_test/flutter_test.dart';

import 'package:enterprise_infrastructure_kg/database/services/unified_telemetry_service.dart';
import 'package:enterprise_infrastructure_kg/services/anomaly_detection_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Complete telemetry collection and combination test', () {
    // Create AI service without initializing native TFLite.
    final aiService = AnomalyDetectionService();

    final telemetryService = UnifiedTelemetryService(
      aiService: aiService,
    );

    // 1. System metrics
    telemetryService.systemMetrics.addMetrics(
      serverId: 'SERVER-01',
      cpuUsage: 45,
      memoryUsage: 60,
      diskUsage: 55,
    );

    // 2. Network metrics
    telemetryService.networkMetrics.addNetworkMetrics(
      serverId: 'SERVER-01',
      networkIn: 250,
      networkOut: 200,
      latency: 40,
    );

    // 3. Application logs
    telemetryService.applicationLogs.addLog(
      serverId: 'SERVER-01',
      message: 'Application running normally',
      level: 'INFO',
      responseTime: 120,
    );

    // 4. Database metrics
    telemetryService.databaseMetrics.addDatabaseMetrics(
      serverId: 'SERVER-01',
      connections: 25,
      responseTime: 120,
      errorRate: 0.01,
    );

    // 5. Combine all telemetry
    final combined = telemetryService.combineLatestMetrics(
      serverId: 'SERVER-01',
    );

    // 6. Verify combined data
    expect(combined, isNotNull);
    expect(combined!.isComplete, isTrue);

    // 7. Verify AI feature vector
    final features = combined.toAiFeatureVector();

    expect(features.length, 8);

    expect(features, [
      45.0,
      60.0,
      55.0,
      250.0,
      200.0,
      120.0,
      25.0,
      0.01,
    ]);
  });
}