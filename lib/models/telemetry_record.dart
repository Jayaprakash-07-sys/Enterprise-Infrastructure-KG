enum TelemetrySource {
  applicationLogs,
  systemMetrics,
  network,
  database,
}

class TelemetryRecord {
  final String serverId;
  final TelemetrySource source;
  final DateTime timestamp;

  // System metrics
  final double? cpuUsage;
  final double? memoryUsage;
  final double? diskUsage;

  // Network metrics
  final double? networkIn;
  final double? networkOut;

  // Application and database metrics
  final double? responseTime;
  final double? dbConnections;
  final double? errorRate;

  const TelemetryRecord({
    required this.serverId,
    required this.source,
    required this.timestamp,
    this.cpuUsage,
    this.memoryUsage,
    this.diskUsage,
    this.networkIn,
    this.networkOut,
    this.responseTime,
    this.dbConnections,
    this.errorRate,
  });

  /// Checks whether all eight AI model features are available.
  bool get isComplete {
    return cpuUsage != null &&
        memoryUsage != null &&
        diskUsage != null &&
        networkIn != null &&
        networkOut != null &&
        responseTime != null &&
        dbConnections != null &&
        errorRate != null;
  }

  /// Converts telemetry into the exact input order
  /// expected by the existing TensorFlow Lite model.
  List<double> toAiFeatureVector() {
    if (!isComplete) {
      throw StateError(
        'Telemetry record is incomplete. '
        'All eight AI features are required.',
      );
    }

    return [
      cpuUsage!,
      memoryUsage!,
      diskUsage!,
      networkIn!,
      networkOut!,
      responseTime!,
      dbConnections!,
      errorRate!,
    ];
  }

  /// Converts the telemetry record into a Map.
  Map<String, dynamic> toMap() {
    return {
      'serverId': serverId,
      'source': source.name,
      'timestamp': timestamp.toIso8601String(),
      'cpuUsage': cpuUsage,
      'memoryUsage': memoryUsage,
      'diskUsage': diskUsage,
      'networkIn': networkIn,
      'networkOut': networkOut,
      'responseTime': responseTime,
      'dbConnections': dbConnections,
      'errorRate': errorRate,
    };
  }

  /// Creates a telemetry record from a Map.
  factory TelemetryRecord.fromMap(Map<String, dynamic> map) {
    return TelemetryRecord(
      serverId: map['serverId'] as String,
      source: TelemetrySource.values.firstWhere(
        (value) => value.name == map['source'],
      ),
      timestamp: DateTime.parse(map['timestamp'] as String),
      cpuUsage: (map['cpuUsage'] as num?)?.toDouble(),
      memoryUsage: (map['memoryUsage'] as num?)?.toDouble(),
      diskUsage: (map['diskUsage'] as num?)?.toDouble(),
      networkIn: (map['networkIn'] as num?)?.toDouble(),
      networkOut: (map['networkOut'] as num?)?.toDouble(),
      responseTime: (map['responseTime'] as num?)?.toDouble(),
      dbConnections: (map['dbConnections'] as num?)?.toDouble(),
      errorRate: (map['errorRate'] as num?)?.toDouble(),
    );
  }
}