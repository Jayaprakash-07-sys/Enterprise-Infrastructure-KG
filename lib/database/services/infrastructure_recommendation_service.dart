import 'root_cause_analysis_service.dart';

class InfrastructureRecommendation {
  final String component;
  final String issue;
  final String priority;
  final String recommendation;
  final List<String> actions;

  InfrastructureRecommendation({
    required this.component,
    required this.issue,
    required this.priority,
    required this.recommendation,
    required this.actions,
  });
}

class InfrastructureRecommendationService {

  List<InfrastructureRecommendation> generateRecommendations(
    List<RootCauseFinding> findings,
  ) {
    final List<InfrastructureRecommendation> recommendations = [];

    for (final finding in findings) {
      final component = finding.affectedComponent.toLowerCase();

      if (component.contains('database')) {
        recommendations.add(
          InfrastructureRecommendation(
            component: finding.affectedComponent,
            issue: 'Database performance degradation',
            priority: finding.severity,
            recommendation:
                'Investigate database performance and connectivity.',
            actions: [
              'Check database CPU and memory usage.',
              'Inspect slow database queries.',
              'Monitor active database connections.',
              'Check database response time.',
              'Review database server logs.',
            ],
          ),
        );
      } else if (component.contains('application')) {
        recommendations.add(
          InfrastructureRecommendation(
            component: finding.affectedComponent,
            issue: 'Application server performance issue',
            priority: finding.severity,
            recommendation:
                'Investigate application processing and availability.',
            actions: [
              'Inspect application error logs.',
              'Monitor application CPU and memory.',
              'Check request processing time.',
              'Verify application service availability.',
              'Review recent application changes.',
            ],
          ),
        );
      } else if (component.contains('network')) {
        recommendations.add(
          InfrastructureRecommendation(
            component: finding.affectedComponent,
            issue: 'Network connectivity issue',
            priority: finding.severity,
            recommendation:
                'Investigate network connectivity and performance.',
            actions: [
              'Check network latency.',
              'Inspect packet loss.',
              'Verify network connectivity.',
              'Check network device status.',
              'Review network configuration.',
            ],
          ),
        );
      } else {
        recommendations.add(
          InfrastructureRecommendation(
            component: finding.affectedComponent,
            issue: 'Infrastructure component anomaly',
            priority: finding.severity,
            recommendation: finding.recommendation,
            actions: [
              'Inspect component logs.',
              'Monitor resource utilization.',
              'Check component availability.',
              'Investigate recent configuration changes.',
            ],
          ),
        );
      }
    }

    // Display higher-priority recommendations first.
    const priorityOrder = {
      'CRITICAL': 4,
      'HIGH': 3,
      'MEDIUM': 2,
      'LOW': 1,
    };

    recommendations.sort((a, b) {
      final aPriority =
          priorityOrder[a.priority.toUpperCase()] ?? 0;

      final bPriority =
          priorityOrder[b.priority.toUpperCase()] ?? 0;

      return bPriority.compareTo(aPriority);
    });

    return recommendations;
  }
}