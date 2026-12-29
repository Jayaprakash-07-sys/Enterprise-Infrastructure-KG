import '../../models/infrastructure_alert.dart';
import 'knowledge_graph_service.dart';

class AlertCorrelationService {
  static List<AlertCorrelationGroup> correlateAlerts(
    List<InfrastructureAlert> alerts, {
    Duration timeWindow = const Duration(minutes: 30),
    KnowledgeGraphService? graph,
  }) {
    final sortedAlerts = List<InfrastructureAlert>.from(alerts)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final visited = <int>{};
    final groups = <AlertCorrelationGroup>[];

    for (int i = 0; i < sortedAlerts.length; i++) {
      if (visited.contains(i)) continue;

      final seed = sortedAlerts[i];
      final group = <InfrastructureAlert>[seed];

      visited.add(i);

      for (int j = i + 1; j < sortedAlerts.length; j++) {
        if (visited.contains(j)) continue;

        final candidate = sortedAlerts[j];

        final withinTimeWindow =
            candidate.createdAt.difference(seed.createdAt) <=
                timeWindow;

        if (!withinTimeWindow) break;

        final sameComponent =
            _normalize(seed.component) ==
            _normalize(candidate.component);

        final relatedComponent = graph != null &&
            graph.areComponentsRelated(
              seed.component,
              candidate.component,
            );

        if (sameComponent || relatedComponent) {
          group.add(candidate);
          visited.add(j);
        }
      }

      if (group.length >= 2) {
        groups.add(
          AlertCorrelationGroup(
            component: seed.component,
            alerts: group,
            highestSeverity: _getHighestSeverity(group),
          ),
        );
      }
    }

    return groups;
  }

  static String _normalize(String value) {
    return value.trim().toLowerCase();
  }

  static String _getHighestSeverity(
    List<InfrastructureAlert> alerts,
  ) {
    const severityOrder = {
      'critical': 4,
      'high': 3,
      'medium': 2,
      'low': 1,
    };

    String highest = 'Low';
    int highestValue = 0;

    for (final alert in alerts) {
      final severity =
          severityOrder[alert.severity.trim().toLowerCase()] ?? 0;

      if (severity > highestValue) {
        highestValue = severity;
        highest = alert.severity;
      }
    }

    return highest;
  }
}

class AlertCorrelationGroup {
  final String component;
  final List<InfrastructureAlert> alerts;
  final String highestSeverity;

  AlertCorrelationGroup({
    required this.component,
    required this.alerts,
    required this.highestSeverity,
  });

  int get alertCount => alerts.length;

  DateTime get firstAlertTime => alerts.first.createdAt;

  DateTime get lastAlertTime => alerts.last.createdAt;
}