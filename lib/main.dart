import 'dart:async';

import 'package:flutter/material.dart';

import 'screens/login_screen.dart';
import 'database/isar_service.dart';
import 'database/services/alert_correlation_service.dart';
import 'database/services/knowledge_graph_service.dart';
import 'database/services/root_cause_analysis_service.dart';
import 'database/services/infrastructure_recommendation_service.dart';
import 'database/services/unified_telemetry_service.dart';
import 'database/services/live_telemetry_service.dart';
import 'database/services/aws_status_service.dart';
import 'models/infrastructure_alert.dart';
import 'models/telemetry_record.dart';
import 'services/anomaly_detection_service.dart';
import 'services/auth_service.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await IsarService.initialize();

  final authService = AuthService();
  bool isLoggedIn = false;

  try {
    isLoggedIn = await authService.validateSession();
  } catch (error) {
    debugPrint('Session verification failed: $error');
  }

  runApp(InfrastructureApp(isLoggedIn: isLoggedIn));
}
class InfrastructureApp extends StatelessWidget {
  final bool isLoggedIn;

  const InfrastructureApp({
    super.key,
    required this.isLoggedIn,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Enterprise Infrastructure KG',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF111426),
        primaryColor: Colors.blue,
        useMaterial3: true,
      ),
      home: isLoggedIn ? const DashboardPage() : Builder(
        builder: (context) {
          return LoginScreen(
            onLogin: (email, password, rememberMe) async {
  try {
    await AuthService().login(email, password);

    if (!context.mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const DashboardPage(),
      ),
    );
  } catch (error) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error.toString()),
        backgroundColor: Colors.red,
      ),
    );
  }
},
          );
        },
      ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  // DATABASE AND ALERT VARIABLES

  List<InfrastructureAlert> alerts = [];
  List<AlertCorrelationGroup> correlatedGroups = [];

  // AI SERVICES

  final AnomalyDetectionService _aiService = AnomalyDetectionService();

  late final UnifiedTelemetryService _telemetryService;

  bool _aiReady = false;
  String? _aiError;
  bool _predictionRunning = false;

  String _predictionMessage = 'Not tested yet';

  bool? _isAnomaly;
  double? _anomalyScore;
  double? _threshold;

  // LIVE TELEMETRY SERVICES

  final LiveTelemetryService _liveTelemetryService = LiveTelemetryService();
  // AWS MONITORING

  final AwsStatusService _awsStatusService = AwsStatusService();

  Map<String, dynamic>? _awsStatus;

  bool _awsRequestInProgress = false;

  String? _awsError;

  DateTime? _lastAwsUpdate;

  Timer? _telemetryTimer;

  bool _telemetryRequestInProgress = false;

  // Live system metrics

  double? _liveCpuUsage;
  double? _liveMemoryUsage;
  double? _liveDiskUsage;

  // Live network metrics

  double? _liveNetworkIn;
  double? _liveNetworkOut;

  // Live database metrics

  double? _liveResponseTime;
  double? _liveDbConnections;
  double? _liveErrorRate;

  // Additional database statistics

  int? _liveTotalQueries;
  int? _liveDbErrorCount;

  String? _databaseType;
  String? _liveServerId;

  DateTime? _lastTelemetryUpdate;

  String? _telemetryError;

  // KNOWLEDGE GRAPH

  final KnowledgeGraphService _knowledgeGraph = KnowledgeGraphService();

  Map<String, int> _graphStatistics = {
    'totalNodes': 0,
    'totalRelationships': 0,
    'components': 0,
    'alerts': 0,
  };

  // ROOT CAUSE ANALYSIS

  final RootCauseAnalysisService _rootCauseService = RootCauseAnalysisService();

  List<RootCauseFinding> _rootCauseFindings = [];

  // INFRASTRUCTURE RECOMMENDATIONS

  final InfrastructureRecommendationService _recommendationService =
      InfrastructureRecommendationService();

  List<InfrastructureRecommendation> _recommendations = [];

  // INITIALIZATION

  @override
  void initState() {
    super.initState();

    loadAlerts();

    initializeAI();

    fetchLiveTelemetry();
    fetchAwsStatus();
    _telemetryTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => fetchLiveTelemetry(),
    );
  }

  // LIVE SYSTEM TELEMETRY

  Future<void> fetchLiveTelemetry() async {
    if (_telemetryRequestInProgress) return;

    _telemetryRequestInProgress = true;

    try {
      final data = await _liveTelemetryService.fetchTelemetry();

      final cpuUsage = (data['cpu_usage'] as num).toDouble();

      final memoryUsage = (data['memory_usage'] as num).toDouble();

      final diskUsage = (data['disk_usage'] as num).toDouble();

      final networkIn = (data['network_in'] as num).toDouble();

      final networkOut = (data['network_out'] as num).toDouble();

      final responseTime = (data['response_time'] as num).toDouble();

      final dbConnections = (data['db_connections'] as num).toDouble();

      final errorRate = (data['error_rate'] as num).toDouble();

      final totalQueries = (data['total_queries'] as num).toInt();

      final dbErrorCount = (data['db_error_count'] as num).toInt();

      final databaseType = data['database_type']?.toString() ?? 'Unknown';

      final serverId = data['server_id']?.toString() ?? 'LOCAL-SERVER';

      if (!mounted) return;

      setState(() {
        _liveCpuUsage = cpuUsage;
        _liveMemoryUsage = memoryUsage;
        _liveDiskUsage = diskUsage;

        _liveNetworkIn = networkIn;
        _liveNetworkOut = networkOut;

        _liveResponseTime = responseTime;
        _liveDbConnections = dbConnections;
        _liveErrorRate = errorRate;

        _liveTotalQueries = totalQueries;
        _liveDbErrorCount = dbErrorCount;

        _databaseType = databaseType;
        _liveServerId = serverId;

        _lastTelemetryUpdate = DateTime.now();
        _telemetryError = null;
      });

      debugPrint('LIVE TELEMETRY UPDATED');
      debugPrint('Server: $serverId');

      debugPrint('CPU: $cpuUsage% | Memory: $memoryUsage% | Disk: $diskUsage%');

      debugPrint(
        'Network In: $networkIn bytes/s | Network Out: $networkOut bytes/s',
      );

      debugPrint('DB Response Time: $responseTime ms');

      debugPrint('DB Connections: $dbConnections | Error Rate: $errorRate');

      debugPrint('DB Queries: $totalQueries | DB Errors: $dbErrorCount');

      debugPrint('Database Type: $databaseType');
    } catch (error, stackTrace) {
      debugPrint('LIVE TELEMETRY ERROR: $error');

      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _telemetryError = error.toString();
      });
    } finally {
      _telemetryRequestInProgress = false;
    }
  }
  // AWS STATUS FETCHING

  Future<void> fetchAwsStatus() async {
    if (_awsRequestInProgress) return;

    _awsRequestInProgress = true;

    try {
      final data = await _awsStatusService.fetchAwsStatus();

      if (!mounted) return;

      setState(() {
        _awsStatus = data;
        _awsError = null;
        _lastAwsUpdate = DateTime.now();
      });

      debugPrint('AWS STATUS UPDATED');
      debugPrint('AWS Connection: ${data['aws_connection']}');
      debugPrint('CloudWatch: ${data['cloudwatch']}');
      debugPrint('EC2: ${data['ec2']}');
    } catch (error) {
      debugPrint('AWS STATUS ERROR: $error');

      if (!mounted) return;

      setState(() {
        _awsError = error.toString();
      });
    } finally {
      _awsRequestInProgress = false;
    }
  }
  // AI INITIALIZATION

  Future<void> initializeAI() async {
    try {
      await _aiService.initialize();

      _telemetryService = UnifiedTelemetryService(aiService: _aiService);

      if (!mounted) return;

      setState(() {
        _aiReady = _aiService.isInitialized;
        _aiError = null;
      });

      debugPrint('AI MODEL INITIALIZED SUCCESSFULLY!');
    } catch (error, stackTrace) {
      debugPrint('AI MODEL ERROR: $error');

      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _aiReady = false;
        _aiError = error.toString();
      });
    }
  }

  // LOAD ALERTS, CORRELATION AND KNOWLEDGE GRAPH

  Future<void> loadAlerts() async {
    try {
      final data = await IsarService.getAlerts();

      // Step 1: Update the knowledge graph with current alerts.
      _knowledgeGraph.buildGraphFromAlerts(data);

      // Step 2: Correlate alerts using the knowledge graph.
      final groups = AlertCorrelationService.correlateAlerts(
        data,
        timeWindow: const Duration(minutes: 30),
        graph: _knowledgeGraph,
      );

      // Step 3: Get knowledge graph statistics.
      final graphStats = _knowledgeGraph.getGraphStatistics();

      // Step 4: Perform root cause analysis.
      final rootCauseFindings = _rootCauseService.analyze(
        data,
        _knowledgeGraph,
      );

      // Step 5: Generate recommendations.
      final recommendations = _recommendationService.generateRecommendations(
        rootCauseFindings,
      );

      if (!mounted) return;

      setState(() {
        alerts = data;
        correlatedGroups = groups;
        _graphStatistics = graphStats;
        _rootCauseFindings = rootCauseFindings;
        _recommendations = recommendations;
      });

      debugPrint('ISAR: Loaded ${data.length} alerts');

      debugPrint('CORRELATION: ${groups.length} groups found');

      debugPrint('KNOWLEDGE GRAPH: ${graphStats['totalNodes']} nodes');

      debugPrint('ROOT CAUSE: ${rootCauseFindings.length} findings');

      debugPrint('RECOMMENDATIONS: ${recommendations.length} generated');
    } catch (error, stackTrace) {
      debugPrint('ISAR LOAD ERROR: $error');

      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to load alerts: $error')));
    }
  }

  // AI ANOMALY PREDICTION USING LIVE TELEMETRY

  Future<void> testAIPrediction() async {
    if (!_aiService.isInitialized) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('AI model is not initialized!')),
      );

      return;
    }

    if (_liveCpuUsage == null ||
        _liveMemoryUsage == null ||
        _liveDiskUsage == null ||
        _liveNetworkIn == null ||
        _liveNetworkOut == null ||
        _liveResponseTime == null ||
        _liveDbConnections == null ||
        _liveErrorRate == null) {
      await fetchLiveTelemetry();

      if (!mounted) return;

      if (_liveCpuUsage == null ||
          _liveMemoryUsage == null ||
          _liveDiskUsage == null ||
          _liveNetworkIn == null ||
          _liveNetworkOut == null ||
          _liveResponseTime == null ||
          _liveDbConnections == null ||
          _liveErrorRate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _telemetryError == null
                  ? 'Live telemetry is not ready. Please try again.'
                  : 'Cannot run prediction: $_telemetryError',
            ),
          ),
        );

        return;
      }
    }

    setState(() {
      _predictionRunning = true;
      _predictionMessage = 'Analyzing live infrastructure telemetry...';
      _isAnomaly = null;
    });

    try {
      final telemetry = TelemetryRecord(
        serverId: _liveServerId ?? 'LOCAL-SERVER',
        source: TelemetrySource.systemMetrics,
        timestamp: _lastTelemetryUpdate ?? DateTime.now(),
        cpuUsage: _liveCpuUsage,
        memoryUsage: _liveMemoryUsage,
        diskUsage: _liveDiskUsage,
        networkIn: _liveNetworkIn,
        networkOut: _liveNetworkOut,
        responseTime: _liveResponseTime,
        dbConnections: _liveDbConnections,
        errorRate: _liveErrorRate,
      );

      if (!telemetry.isComplete) {
        throw StateError(
          'Live telemetry is incomplete. '
          'All eight AI features are required.',
        );
      }

      if (mounted) {
        setState(() {
          _predictionMessage = 'Running AI anomaly detection...';
        });
      }

      final result = await _telemetryService.analyzeTelemetryRecord(
        telemetry: telemetry,
      );

      final bool anomaly = result['isAnomaly'] == true;

      final double score = (result['anomalyScore'] as num).toDouble();

      final double threshold = (result['threshold'] as num).toDouble();

      debugPrint('LIVE AI TELEMETRY: ${telemetry.toMap()}');

      debugPrint('LIVE AI PREDICTION: $result');

      if (anomaly) {
        final alert = InfrastructureAlert()
          ..alertId = 'AI-${DateTime.now().millisecondsSinceEpoch}'
          ..severity = 'High'
          ..component = 'Infrastructure System'
          ..description =
              'AI detected abnormal live infrastructure behaviour. '
              'Server: ${telemetry.serverId}. '
              'Anomaly Score: ${score.toStringAsFixed(6)}. '
              'Threshold: ${threshold.toStringAsFixed(6)}.'
          ..status = 'OPEN'
          ..createdAt = DateTime.now();

        await IsarService.saveAlert(alert);

        await loadAlerts();
      }

      if (!mounted) return;

      setState(() {
        _isAnomaly = anomaly;
        _anomalyScore = score;
        _threshold = threshold;

        _predictionMessage = anomaly ? 'ANOMALY DETECTED' : 'NORMAL';

        _predictionRunning = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            anomaly
                ? 'Anomaly detected from live telemetry and saved!'
                : 'Live infrastructure status: Normal',
          ),
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('LIVE AI PREDICTION ERROR: $error');

      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _predictionRunning = false;
        _isAnomaly = null;
        _predictionMessage = 'Prediction failed: $error';
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Prediction failed: $error')));
    }
  }

  // ADD DEMONSTRATION ALERT

  Future<void> addDemoAlert() async {
    try {
      final alert = InfrastructureAlert()
        ..alertId = 'ALT-${DateTime.now().millisecondsSinceEpoch}'
        ..severity = 'High'
        ..component = 'Database Server'
        ..description = 'High database response time detected'
        ..status = 'OPEN'
        ..createdAt = DateTime.now();

      await IsarService.saveAlert(alert);

      await loadAlerts();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test alert saved successfully in local database!'),
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('DEMO ALERT ERROR: $error');

      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to save alert: $error')));
    }
  }

  // SEVERITY COLORS

  Color severityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical':
        return Colors.redAccent;
      case 'high':
        return Colors.orangeAccent;
      case 'medium':
        return Colors.amber;
      case 'low':
        return Colors.greenAccent;
      default:
        return Colors.blueGrey;
    }
  }

  // METRIC CARD

  Widget buildMetricCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      color: const Color(0xFF1D293B),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  // DETAIL ROW

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: Colors.white70)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  // MODULE CARD

  Widget buildModuleCard(String title, IconData icon) {
    return Card(
      color: const Color(0xFF1D293B),
      child: ListTile(
        leading: Icon(icon, color: Colors.blueAccent),
        title: Text(title),
        trailing: const Icon(Icons.arrow_forward_ios, size: 15),
      ),
    );
  }
  // AWS MONITORING CARD

  Widget buildAwsStatusCard() {
   final connection = _awsStatus?['connection'] as Map<String, dynamic>?;

    final cloudwatch = _awsStatus?['cloudwatch'] as Map<String, dynamic>?;

    final ec2 = _awsStatus?['ec2'] as Map<String, dynamic>?;

    String getStatus(Map<String, dynamic>? data) {
      if (data == null) return 'Waiting...';

      if (data['status'] == 'connected' || data['status'] == 'success') {
        return 'Connected';
      }

      final message = data['message']?.toString() ?? '';

      if (message.contains('explicit deny')) {
        return 'Restricted by AWS Organization';
      }

      return 'Unavailable';
    }

    return Card(
      color: const Color(0xFF1D293B),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.cloud, color: Colors.orangeAccent),
                SizedBox(width: 10),
                Text(
                  'AWS Cloud Monitoring',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 14),

            _buildDetailRow('AWS Connection', getStatus(connection)),

            _buildDetailRow(
              'Region',
              connection?['region']?.toString() ?? 'Unknown',
            ),

            _buildDetailRow('CloudWatch', getStatus(cloudwatch)),

            _buildDetailRow('EC2 Instances', getStatus(ec2)),

            if (_awsError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Connection error: $_awsError',
                  style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                ),
              ),

            if (_lastAwsUpdate != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Last updated: '
                  '${_lastAwsUpdate!.toLocal().toString().substring(11, 19)}',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _awsRequestInProgress ? null : fetchAwsStatus,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh AWS Status'),
              ),
            ),
          ],
        ),
      ),
    );
  }
  // AI STATUS CARD

  Widget buildAIStatusCard() {
    final Color statusColor = _aiReady
        ? Colors.greenAccent
        : _aiError != null
        ? Colors.redAccent
        : Colors.orangeAccent;

    final String statusText = _aiReady
        ? 'TensorFlow Lite model loaded'
        : _aiError != null
        ? 'AI model initialization failed: $_aiError'
        : 'Loading AI model...';

    return Card(
      color: const Color(0xFF1D293B),
      child: ListTile(
        leading: Icon(Icons.psychology, color: statusColor, size: 30),
        title: const Text(
          'AI Anomaly Detection',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          statusText,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Icon(
          _aiReady ? Icons.check_circle : Icons.info_outline,
          color: statusColor,
        ),
      ),
    );
  }

  // AI PREDICTION RESULT

  Widget buildPredictionCard() {
    final Color resultColor = _isAnomaly == null
        ? Colors.white70
        : _isAnomaly!
        ? Colors.redAccent
        : Colors.greenAccent;

    return Card(
      color: const Color(0xFF1D293B),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.analytics, color: resultColor),
                const SizedBox(width: 10),
                const Text(
                  'AI Prediction Result',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              _predictionMessage,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: resultColor,
              ),
            ),
            if (_anomalyScore != null) ...[
              const SizedBox(height: 12),
              Text(
                'Anomaly Score: '
                '${_anomalyScore!.toStringAsFixed(6)}',
              ),
              const SizedBox(height: 6),
              Text(
                'Threshold: '
                '${_threshold!.toStringAsFixed(6)}',
              ),
            ],
            const SizedBox(height: 10),
            const Text(
              'Prediction uses the latest live CPU, memory, disk, '
              'network and SQLite telemetry received from the Python agent.',
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  // KNOWLEDGE GRAPH STATISTICS

  Widget buildGraphStat(String title, int value, IconData icon, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 25),
        const SizedBox(height: 6),
        Text(
          '$value',
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }

  // KNOWLEDGE GRAPH SECTION

  Widget buildKnowledgeGraphSection() {
    final List<KnowledgeGraphNode> graphNodes = _knowledgeGraph.nodes
        .where((node) => node.type == 'COMPONENT')
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Infrastructure Knowledge Graph',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Card(
          color: const Color(0xFF1D293B),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: buildGraphStat(
                        'Nodes',
                        _graphStatistics['totalNodes'] ?? 0,
                        Icons.hub,
                        Colors.blueAccent,
                      ),
                    ),
                    Expanded(
                      child: buildGraphStat(
                        'Relationships',
                        _graphStatistics['totalRelationships'] ?? 0,
                        Icons.account_tree,
                        Colors.greenAccent,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: buildGraphStat(
                        'Components',
                        _graphStatistics['components'] ?? 0,
                        Icons.dns,
                        Colors.orangeAccent,
                      ),
                    ),
                    Expanded(
                      child: buildGraphStat(
                        'Graph Alerts',
                        _graphStatistics['alerts'] ?? 0,
                        Icons.warning_amber,
                        Colors.redAccent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (graphNodes.isEmpty)
          const Card(
            color: Color(0xFF1D293B),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No graph relationships available yet. '
                'Save an alert to build the graph.',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ),
        ...graphNodes.map((node) {
          final List<KnowledgeGraphNode> relatedAlerts = _knowledgeGraph
              .getRelatedAlerts(node.id);

          return Card(
            color: const Color(0xFF1D293B),
            child: ExpansionTile(
              leading: const Icon(Icons.dns, color: Colors.blueAccent),
              title: Text(
                node.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('${relatedAlerts.length} connected alerts'),
              children: [
                if (relatedAlerts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'No connected alerts.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                ...relatedAlerts.map((alertNode) {
                  return ListTile(
                    dense: true,
                    leading: const Icon(
                      Icons.warning_amber,
                      color: Colors.orangeAccent,
                    ),
                    title: Text(alertNode.name),
                    subtitle: Text(alertNode.description),
                  );
                }),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ROOT CAUSE ANALYSIS SECTION

  Widget buildRootCauseAnalysisSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Root Cause Analysis',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        if (_rootCauseFindings.isEmpty)
          const Card(
            color: Color(0xFF1D293B),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No root-cause findings available. '
                'Save infrastructure alerts to generate an analysis.',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ),
        ..._rootCauseFindings.map((finding) {
          return Card(
            color: const Color(0xFF1D293B),
            child: ExpansionTile(
              leading: Icon(
                Icons.troubleshoot,
                color: severityColor(finding.severity),
              ),
              title: Text(
                finding.rootCause,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${finding.severity} risk • '
                '${finding.alertCount} alerts • '
                'Risk score: '
                '${finding.riskScore.toStringAsFixed(1)}',
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Analysis evidence',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      ...finding.evidence.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text(
                            '• $item',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Potentially affected dependent components',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        finding.affectedComponents.isEmpty
                            ? 'No dependent components identified in the graph.'
                            : finding.affectedComponents.join(', '),
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Recommended investigation',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        finding.recommendation,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'This is a rule-based probable cause, '
                        'not a confirmed root cause.',
                        style: TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // INFRASTRUCTURE RECOMMENDATIONS

  Widget buildRecommendationsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Intelligent Infrastructure Recommendations',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        if (_recommendations.isEmpty)
          const Card(
            color: Color(0xFF1D293B),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No recommendations available. '
                'Save infrastructure alerts to generate recommendations.',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ),
        ..._recommendations.map((recommendation) {
          return Card(
            color: const Color(0xFF1D293B),
            child: ExpansionTile(
              leading: Icon(
                Icons.lightbulb_outline,
                color: severityColor(recommendation.priority),
              ),
              title: Text(
                recommendation.component,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                'Priority: ${recommendation.priority} • '
                '${recommendation.issue}',
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recommendation',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        recommendation.recommendation,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Suggested Corrective Actions',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      ...recommendation.actions.map(
                        (action) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.check_circle_outline,
                                color: Colors.greenAccent,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  action,
                                  style: const TextStyle(color: Colors.white70),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'These are rule-based suggestions. '
                        'They do not automatically change infrastructure settings.',
                        style: TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ALERT CORRELATION SECTION

  Widget buildCorrelationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Intelligent Alert Correlation',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        if (correlatedGroups.isEmpty)
          const Card(
            color: Color(0xFF1D293B),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No related alert groups detected yet.',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ),
        ...correlatedGroups.map((group) {
          return Card(
            color: const Color(0xFF1D293B),
            child: ExpansionTile(
              leading: const Icon(Icons.link, color: Colors.blueAccent),
              title: Text(
                group.component,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('${group.alertCount} related alerts'),
              trailing: Icon(
                Icons.circle,
                color: severityColor(group.highestSeverity),
                size: 14,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Highest Severity: '
                        '${group.highestSeverity}',
                        style: TextStyle(
                          color: severityColor(group.highestSeverity),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...group.alerts.map((alert) {
                        return ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.warning_amber,
                            color: Colors.orangeAccent,
                          ),
                          title: Text(alert.description),
                          subtitle: Text(
                            'Severity: ${alert.severity} | '
                            'Status: ${alert.status}',
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // INFRASTRUCTURE ALERTS

  Widget buildAlertsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Infrastructure Alerts',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text('${alerts.length} saved'),
          ],
        ),
        const SizedBox(height: 10),
        if (alerts.isEmpty)
          const Card(
            color: Color(0xFF1D293B),
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: Text('No alerts stored locally yet.')),
            ),
          ),
        ...alerts.map((alert) {
          return Card(
            color: const Color(0xFF1D293B),
            child: ListTile(
              leading: Icon(
                Icons.warning,
                color: severityColor(alert.severity),
              ),
              title: Text(alert.component),
              subtitle: Text(
                '${alert.description}\n'
                'Severity: ${alert.severity} | '
                'Status: ${alert.status}',
              ),
              isThreeLine: true,
            ),
          );
        }),
      ],
    );
  }
  // LOGOUT FUNCTION

Future<void> _logout() async {
  await AuthService().logout();

  if (!mounted) return;

  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(
      builder: (loginContext) {
        return LoginScreen(
          onLogin: (email, password, rememberMe) async {
            try {
              await AuthService().login(email, password);

              if (!loginContext.mounted) return;

              Navigator.of(loginContext).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => const DashboardPage(),
                ),
              );
            } catch (error) {
              if (!loginContext.mounted) return;

              ScaffoldMessenger.of(loginContext).showSnackBar(
                SnackBar(
                  content: Text(error.toString()),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
        );
      },
    ),
    (route) => false,
  );
}
  // DISPOSE

  @override
  void dispose() {
    _telemetryTimer?.cancel();
    super.dispose();
  }

  // MAIN DASHBOARD

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF172337),
        title: const Text(
          'Infrastructure Monitor',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: loadAlerts,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh alerts',
          ),
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadAlerts,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Enterprise Infrastructure',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Intelligent Troubleshooting Dashboard',
              style: TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 22),
            const Text(
              'Infrastructure Overview',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // LIVE INFRASTRUCTURE METRICS
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.5,
              children: [
                buildMetricCard(
                  'CPU Usage',
                  _liveCpuUsage == null
                      ? 'Connecting...'
                      : '${_liveCpuUsage!.toStringAsFixed(1)}%',
                  Icons.memory,
                  Colors.blue,
                ),
                buildMetricCard(
                  'Memory Usage',
                  _liveMemoryUsage == null
                      ? 'Connecting...'
                      : '${_liveMemoryUsage!.toStringAsFixed(1)}%',
                  Icons.storage,
                  Colors.green,
                ),
                buildMetricCard(
                  'Disk Usage',
                  _liveDiskUsage == null
                      ? 'Connecting...'
                      : '${_liveDiskUsage!.toStringAsFixed(1)}%',
                  Icons.disc_full,
                  Colors.orange,
                ),
                buildMetricCard(
                  'Active Alerts',
                  '${alerts.length}',
                  Icons.warning_amber,
                  Colors.redAccent,
                ),
              ],
            ),

            const SizedBox(height: 8),

            // LIVE TELEMETRY CONNECTION STATUS
            Card(
              color: const Color(0xFF1D293B),
              child: ListTile(
                leading: Icon(
                  _lastTelemetryUpdate != null && _telemetryError == null
                      ? Icons.cloud_done
                      : Icons.cloud_off,
                  color: _lastTelemetryUpdate != null && _telemetryError == null
                      ? Colors.greenAccent
                      : Colors.orangeAccent,
                ),
                title: const Text('Live Telemetry Connection'),
                subtitle: Text(
                  _telemetryError != null
                      ? 'Connection error: $_telemetryError'
                      : _lastTelemetryUpdate == null
                      ? 'Connecting to Python monitoring agent...'
                      : 'Connected • Last update: '
                            '${_lastTelemetryUpdate!.toLocal().toString().substring(11, 19)}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: fetchLiveTelemetry,
                  tooltip: 'Refresh telemetry',
                ),
              ),
            ),

            const SizedBox(height: 8),
            // AWS CLOUD MONITORING

            buildAwsStatusCard(),

            const SizedBox(height: 22),
            // LIVE NETWORK AND DATABASE METRICS

            Card(
              color: const Color(0xFF1D293B),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Live Network & Database Metrics',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    _buildDetailRow(
                      'Network In',
                      _liveNetworkIn == null
                          ? 'Waiting...'
                          : '${_liveNetworkIn!.toStringAsFixed(2)} bytes/s',
                    ),
                    _buildDetailRow(
                      'Network Out',
                      _liveNetworkOut == null
                          ? 'Waiting...'
                          : '${_liveNetworkOut!.toStringAsFixed(2)} bytes/s',
                    ),
                    _buildDetailRow(
                      'DB Response Time',
                      _liveResponseTime == null
                          ? 'Waiting...'
                          : '${_liveResponseTime!.toStringAsFixed(3)} ms',
                    ),
                    _buildDetailRow(
                      'DB Connections',
                      _liveDbConnections == null
                          ? 'Waiting...'
                          : _liveDbConnections!.toStringAsFixed(0),
                    ),
                    _buildDetailRow(
                      'DB Error Rate',
                      _liveErrorRate == null
                          ? 'Waiting...'
                          : '${(_liveErrorRate! * 100).toStringAsFixed(2)}%',
                    ),
                    _buildDetailRow(
                      'Total Monitored Queries',
                      _liveTotalQueries?.toString() ?? 'Waiting...',
                    ),
                    _buildDetailRow(
                      'Database Errors',
                      _liveDbErrorCount?.toString() ?? 'Waiting...',
                    ),
                    _buildDetailRow(
                      'Database Type',
                      _databaseType ?? 'Waiting...',
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 22),

            const Text(
              'AI Model Status',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            buildAIStatusCard(),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _aiReady && !_predictionRunning
                    ? testAIPrediction
                    : null,
                icon: _predictionRunning
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.psychology),
                label: Text(
                  _predictionRunning
                      ? 'Analyzing...'
                      : 'Test AI Anomaly Detection',
                ),
              ),
            ),

            const SizedBox(height: 10),

            buildPredictionCard(),

            const SizedBox(height: 22),

            const Text(
              'Intelligent Modules',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            buildModuleCard('Hybrid Anomaly Detection', Icons.analytics),

            buildModuleCard(
              'Infrastructure Knowledge Graph',
              Icons.account_tree,
            ),

            buildModuleCard(
              'Intelligent Alert Correlation',
              Icons.notifications_active,
            ),

            buildModuleCard('Root Cause Analysis', Icons.troubleshoot),

            buildModuleCard(
              'Infrastructure Recommendations',
              Icons.lightbulb_outline,
            ),

            const SizedBox(height: 22),

            buildKnowledgeGraphSection(),

            const SizedBox(height: 22),

            buildRootCauseAnalysisSection(),

            const SizedBox(height: 22),

            buildRecommendationsSection(),

            const SizedBox(height: 22),

            buildCorrelationSection(),

            const SizedBox(height: 22),

            buildAlertsSection(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addDemoAlert,
        icon: const Icon(Icons.add_alert),
        label: const Text('Test Alert'),
      ),
    );
  }
}
