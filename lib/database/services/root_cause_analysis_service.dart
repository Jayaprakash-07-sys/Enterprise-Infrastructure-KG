import '../../models/infrastructure_alert.dart';
import 'knowledge_graph_service.dart';

class RootCauseFinding {
  final String rootCause;
  final String affectedComponent;
  final String severity;
  final int alertCount;
  final double riskScore;
  final List<String> evidence;
  final List<String> affectedComponents;
  final String recommendation;

  RootCauseFinding({
    required this.rootCause,
    required this.affectedComponent,
    required this.severity,
    required this.alertCount,
    required this.riskScore,
    required this.evidence,
    required this.affectedComponents,
    required this.recommendation,
  });
}

class RootCauseAnalysisService {
  static const Map<String, double> _severityWeights = {
    'critical': 10,
    'high': 7,
    'medium': 4,
    'low': 1,
  };

  String _normalize(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  double _calculateRisk(List<InfrastructureAlert> alerts) {
    double score = 0;

    for (final alert in alerts) {
      final severity = alert.severity.trim().toLowerCase();
      score += _severityWeights[severity] ?? 1;
    }

    return score;
  }

  String _getSeverity(double score) {
    if (score >= 20) return 'CRITICAL';
    if (score >= 10) return 'HIGH';
    if (score >= 5) return 'MEDIUM';
    return 'LOW';
  }

  String _getRecommendation(String component) {
    final name = component.toLowerCase();

    if (name.contains('database')) {
      return 'Check database connections, query performance, '
          'connection limits and database server resources.';
    }

    if (name.contains('application')) {
      return 'Inspect application logs, request processing, '
          'service availability and application resource usage.';
    }

    if (name.contains('network')) {
      return 'Check network connectivity, latency, packet loss '
          'and network device configuration.';
    }

    return 'Inspect component logs, resource usage, '
        'connectivity and recent configuration changes.';
  }

  List<RootCauseFinding> analyze(
    List<InfrastructureAlert> alerts,
    KnowledgeGraphService graph,
  ) {
    if (alerts.isEmpty) {
      return [];
    }

    final Map<String, List<InfrastructureAlert>> groupedAlerts = {};

    // Group alerts using normalized infrastructure component names.
    for (final alert in alerts) {
      final componentId = _normalize(alert.component);

      groupedAlerts.putIfAbsent(
        componentId,
        () => [],
      );

      groupedAlerts[componentId]!.add(alert);
    }

    final List<RootCauseFinding> findings = [];

    for (final entry in groupedAlerts.entries) {
      final componentAlerts = entry.value;
      final originalComponent = componentAlerts.first.component;

      // Match the alert component with the knowledge graph.
      final componentNode = graph.findComponent(originalComponent);

      final componentId =
          componentNode?.id ?? entry.key;

      final componentName =
          componentNode?.name ?? originalComponent;

      // Calculate the component's risk score.
      final riskScore = _calculateRisk(componentAlerts);

      // Collect unique evidence from the alerts.
      final evidence = componentAlerts
          .map(
            (alert) =>
                '${alert.severity.toUpperCase()}: '
                '${alert.description}',
          )
          .toSet()
          .toList();

      // Add timestamps to make the evidence traceable.
      for (final alert in componentAlerts) {
        final timestamp = alert.createdAt.toIso8601String();

        final evidenceItem =
            'Alert recorded at: $timestamp';

        if (!evidence.contains(evidenceItem)) {
          evidence.add(evidenceItem);
        }
      }

      final Set<String> affectedComponents = {};

      // Identify components that depend on the affected component.
      for (final edge in graph.edges) {
        if (edge.targetId == componentId &&
            edge.relationship == 'DEPENDS_ON') {
          final dependentNode = graph.nodes
              .where((node) => node.id == edge.sourceId)
              .firstOrNull;

          if (dependentNode != null) {
            affectedComponents.add(dependentNode.name);
          }
        }
      }

      findings.add(
        RootCauseFinding(
          rootCause: componentName,
          affectedComponent: componentName,
          severity: _getSeverity(riskScore),
          alertCount: componentAlerts.length,
          riskScore: riskScore,
          evidence: evidence,
          affectedComponents: affectedComponents.toList(),
          recommendation: _getRecommendation(componentName),
        ),
      );
    }

    // Sort findings from highest risk to lowest risk.
    findings.sort(
      (a, b) => b.riskScore.compareTo(a.riskScore),
    );

    return findings;
  }
}