import networkx as nx
import json
import os

# Create a directed infrastructure graph
G = nx.DiGraph()

# Step 1: Add infrastructure components
components = [
    ("Network", "Network"),
    ("API_Gateway", "Gateway"),
    ("Application_Server", "Application"),
    ("Database_Server", "Database"),
    ("Storage_Server", "Storage"),
    ("Server_01", "Server"),
    ("Server_02", "Server"),
    ("Server_03", "Server")
]

for node_id, node_type in components:
    G.add_node(node_id, type=node_type)

# Step 2: Add dependency relationships
dependencies = [
    ("API_Gateway", "Network"),
    ("Application_Server", "API_Gateway"),
    ("Database_Server", "Application_Server"),
    ("Storage_Server", "Database_Server"),
    ("Server_01", "Application_Server"),
    ("Server_02", "Database_Server"),
    ("Server_03", "Storage_Server")
]

for source, target in dependencies:
    G.add_edge(source, target, relationship="DEPENDS_ON")

# Step 3: Display graph information
print("\nINFRASTRUCTURE KNOWLEDGE GRAPH")
print("--------------------------------")

print("Total Components:", G.number_of_nodes())
print("Total Relationships:", G.number_of_edges())

print("\nComponents:")
for node, data in G.nodes(data=True):
    print(node, "->", data["type"])

print("\nDependencies:")
for source, target, data in G.edges(data=True):
    print(source, "->", target, ":", data["relationship"])

# Step 4: Find components affected by a failure
failed_component = "Database_Server"

reverse_graph = G.reverse(copy=True)

affected_components = nx.descendants(
    reverse_graph, failed_component
)

print("\nFAILURE IMPACT ANALYSIS")
print("--------------------------------")
print("Failed Component:", failed_component)
print("Potentially Affected Components:")

for component in affected_components:
    print("-", component)

# Step 5: Save graph files
os.makedirs("datasets/processed", exist_ok=True)

graph_data = nx.node_link_data(G)

with open(
    "datasets/processed/infrastructure_graph.json",
    "w"
) as file:
    json.dump(graph_data, file, indent=4)

nx.write_graphml(
    G,
    "datasets/processed/infrastructure_graph.graphml"
)

print("\nKnowledge graph created successfully!")
print("Files saved:")
print("- infrastructure_graph.json")
print("- infrastructure_graph.graphml")
