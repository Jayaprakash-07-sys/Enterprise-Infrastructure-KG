import networkx as nx
import pandas as pd
import os

# Step 1: Load the infrastructure knowledge graph
graph_file = "datasets/processed/infrastructure_graph.graphml"

if not os.path.exists(graph_file):
    raise FileNotFoundError("Knowledge graph not found!")

G = nx.read_graphml(graph_file)

# Step 2: Display available infrastructure components
print("\nROOT CAUSE ANALYSIS")
print("--------------------------------")

print("\nAvailable Components:")

for node in G.nodes():
    print("-", node)

# Step 3: Get the suspected failed component
failed_component = input(
    "\nEnter the suspected failed component: "
).strip()

if failed_component not in G:
    raise ValueError("Invalid component name!")

# Step 4: Identify dependent components
reverse_graph = G.reverse(copy=True)

affected_components = list(
    nx.descendants(reverse_graph, failed_component)
)

# Step 5: Calculate component importance
centrality = nx.degree_centrality(G)

print("\nROOT CAUSE REPORT")
print("--------------------------------")

print("Suspected Root Cause:", failed_component)

print("\nPotentially Affected Components:")

if affected_components:
    for component in affected_components:
        print(
            component,
            "| Dependency Importance:",
            round(centrality[component], 3)
        )
else:
    print("No dependent components identified.")

# Step 6: Display graph connectivity
print("\nCOMPONENT CONNECTIVITY")
print("--------------------------------")

for component in G.nodes():
    print(
        component,
        "-> Connected Components:",
        list(G.neighbors(component))
    )

# Step 7: Save root cause report
os.makedirs("datasets/processed", exist_ok=True)

if affected_components:
    report = pd.DataFrame([
        {
            "suspected_root_cause": failed_component,
            "affected_component": component
        }
        for component in affected_components
    ])
else:
    report = pd.DataFrame([{
        "suspected_root_cause": failed_component,
        "affected_component": "None"
    }])

output_file = "datasets/processed/root_cause_report.csv"

report.to_csv(output_file, index=False)

print("\nRoot Cause Analysis completed!")
print("Report saved:", output_file)