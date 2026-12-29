import '../../models/infrastructure_alert.dart';

class KnowledgeGraphNode {
  final String id;
  final String name;
  final String type;
  final String description;

  KnowledgeGraphNode({
    required this.id,
    required this.name,
    required this.type,
    required this.description,
  });
}

class KnowledgeGraphEdge {
  final String sourceId;
  final String targetId;
  final String relationship;

  KnowledgeGraphEdge({
    required this.sourceId,
    required this.targetId,
    required this.relationship,
  });
}

class KnowledgeGraphService {
  final Map<String, KnowledgeGraphNode> _nodes = {};
  final List<KnowledgeGraphEdge> _edges = [];

  List<KnowledgeGraphNode> get nodes =>
      List.unmodifiable(_nodes.values);

  List<KnowledgeGraphEdge> get edges =>
      List.unmodifiable(_edges);

  void addNode(KnowledgeGraphNode node) {
    _nodes[node.id] = node;
  }

  void addRelationship(
    String sourceId,
    String targetId,
    String relationship,
  ) {
    if (!_nodes.containsKey(sourceId) ||
        !_nodes.containsKey(targetId)) {
      return;
    }

    final exists = _edges.any(
      (edge) =>
          edge.sourceId == sourceId &&
          edge.targetId == targetId &&
          edge.relationship == relationship,
    );

    if (!exists) {
      _edges.add(
        KnowledgeGraphEdge(
          sourceId: sourceId,
          targetId: targetId,
          relationship: relationship,
        ),
      );
    }
  }

  // Build the default enterprise infrastructure topology.
  void buildInfrastructureTopology() {
    addNode(
      KnowledgeGraphNode(
        id: 'infrastructure',
        name: 'Enterprise Infrastructure',
        type: 'ROOT',
        description: 'Main infrastructure system',
      ),
    );

    addNode(
      KnowledgeGraphNode(
        id: 'application_server',
        name: 'Application Server',
        type: 'COMPONENT',
        description: 'Processes application requests',
      ),
    );

    addNode(
      KnowledgeGraphNode(
        id: 'database_server',
        name: 'Database Server',
        type: 'COMPONENT',
        description: 'Handles database operations',
      ),
    );

    addNode(
      KnowledgeGraphNode(
        id: 'network',
        name: 'Network',
        type: 'COMPONENT',
        description: 'Provides network connectivity',
      ),
    );

    addNode(
      KnowledgeGraphNode(
        id: 'database',
        name: 'Database',
        type: 'RESOURCE',
        description: 'Stores application data',
      ),
    );

    addRelationship(
      'infrastructure',
      'application_server',
      'CONTAINS',
    );

    addRelationship(
      'infrastructure',
      'network',
      'CONTAINS',
    );

    addRelationship(
      'application_server',
      'database_server',
      'DEPENDS_ON',
    );

    addRelationship(
      'application_server',
      'network',
      'CONNECTS_TO',
    );

    addRelationship(
      'database_server',
      'database',
      'CONTAINS',
    );
  }

  // Normalize component names into graph IDs.
  String normalizeComponentId(String component) {
    return component
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }

  // Find an existing component using its name or ID.
  KnowledgeGraphNode? findComponent(String component) {
    final normalized = normalizeComponentId(component);

    for (final node in _nodes.values) {
      if (normalizeComponentId(node.id) == normalized ||
          normalizeComponentId(node.name) == normalized) {
        return node;
      }
    }

    return null;
  }

  // Add alerts without deleting the existing topology.
  void buildGraphFromAlerts(
    List<InfrastructureAlert> alerts,
  ) {
    if (_nodes.isEmpty) {
      buildInfrastructureTopology();
    }

    // Remove previously generated alert nodes and edges only.
    final oldAlertIds = _nodes.values
        .where((node) => node.type == 'ALERT')
        .map((node) => node.id)
        .toSet();

    _nodes.removeWhere((id, node) => node.type == 'ALERT');

    _edges.removeWhere(
      (edge) =>
          oldAlertIds.contains(edge.sourceId) ||
          oldAlertIds.contains(edge.targetId),
    );

    for (final alert in alerts) {
      final componentName = alert.component.trim();

      if (componentName.isEmpty) continue;

      final componentId = normalizeComponentId(componentName);

      // Preserve known infrastructure components.
      if (findComponent(componentName) == null) {
        addNode(
          KnowledgeGraphNode(
            id: componentId,
            name: componentName,
            type: 'COMPONENT',
            description: 'Infrastructure component',
          ),
        );

        addRelationship(
          'infrastructure',
          componentId,
          'CONTAINS',
        );
      }

      final alertNodeId = 'alert_${alert.alertId}';

      addNode(
        KnowledgeGraphNode(
          id: alertNodeId,
          name: alert.alertId,
          type: 'ALERT',
          description: alert.description,
        ),
      );

      addRelationship(
        componentId,
        alertNodeId,
        'GENERATED',
      );
    }
  }

  // Get alerts generated by a component.
  List<KnowledgeGraphNode> getRelatedAlerts(
    String componentId,
  ) {
    final component = findComponent(componentId);

    if (component == null) return [];

    final alertIds = _edges
        .where(
          (edge) =>
              edge.sourceId == component.id &&
              edge.relationship == 'GENERATED',
        )
        .map((edge) => edge.targetId)
        .toSet();

    return alertIds
        .map((id) => _nodes[id])
        .whereType<KnowledgeGraphNode>()
        .toList();
  }

  // Get direct dependencies of a component.
  List<KnowledgeGraphNode> getDependencies(
    String componentId,
  ) {
    final component = findComponent(componentId);

    if (component == null) return [];

    final dependencyIds = _edges
        .where(
          (edge) =>
              edge.sourceId == component.id &&
              edge.relationship == 'DEPENDS_ON',
        )
        .map((edge) => edge.targetId)
        .toSet();

    return dependencyIds
        .map((id) => _nodes[id])
        .whereType<KnowledgeGraphNode>()
        .toList();
  }

  // Get components directly connected to a component.
  List<KnowledgeGraphNode> getConnectedComponents(
    String componentId,
  ) {
    final component = findComponent(componentId);

    if (component == null) return [];

    final connectedIds = <String>{};

    for (final edge in _edges) {
      final isComponentRelationship =
          edge.relationship == 'DEPENDS_ON' ||
          edge.relationship == 'CONNECTS_TO';

      if (!isComponentRelationship) continue;

      if (edge.sourceId == component.id) {
        connectedIds.add(edge.targetId);
      }

      if (edge.targetId == component.id) {
        connectedIds.add(edge.sourceId);
      }
    }

    return connectedIds
        .map((id) => _nodes[id])
        .whereType<KnowledgeGraphNode>()
        .where((node) => node.type == 'COMPONENT')
        .toList();
  }

  // Check whether two infrastructure components are connected.
  bool areComponentsRelated(
    String firstComponent,
    String secondComponent,
  ) {
    final first = findComponent(firstComponent);
    final second = findComponent(secondComponent);

    if (first == null || second == null) return false;

    if (first.id == second.id) return true;

    return getConnectedComponents(first.id)
        .any((node) => node.id == second.id);
  }

  // Return graph statistics.
  Map<String, int> getGraphStatistics() {
    return {
      'totalNodes': _nodes.length,
      'totalRelationships': _edges.length,
      'components': _nodes.values
          .where((node) => node.type == 'COMPONENT')
          .length,
      'alerts': _nodes.values
          .where((node) => node.type == 'ALERT')
          .length,
      'dependencies': _edges
          .where((edge) => edge.relationship == 'DEPENDS_ON')
          .length,
    };
  }
}