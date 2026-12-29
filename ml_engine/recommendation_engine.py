import pandas as pd
import os

# Step 1: Load root cause report
input_file = "datasets/processed/root_cause_report.csv"

if not os.path.exists(input_file):
    raise FileNotFoundError(
        "Root cause report not found. Run root_cause_analysis.py first."
    )

root_cause = pd.read_csv(input_file)

# Step 2: Define recommendations
recommendations = {
    "Database_Server": {
        "problem": "Database infrastructure issue",
        "action": "Check database connectivity, query performance and service status.",
        "priority": "Critical"
    },

    "Application_Server": {
        "problem": "Application server issue",
        "action": "Check application logs, running processes and service availability.",
        "priority": "High"
    },

    "API_Gateway": {
        "problem": "API gateway issue",
        "action": "Check API availability, request failures and gateway configuration.",
        "priority": "High"
    },

    "Network": {
        "problem": "Network connectivity issue",
        "action": "Check network connectivity, packet loss and bandwidth utilization.",
        "priority": "High"
    },

    "Storage_Server": {
        "problem": "Storage infrastructure issue",
        "action": "Check disk capacity, storage latency and disk health.",
        "priority": "High"
    },

    "Server_01": {
        "problem": "Server resource issue",
        "action": "Check CPU usage, memory consumption and running processes.",
        "priority": "Medium"
    },

    "Server_02": {
        "problem": "Server resource issue",
        "action": "Check CPU usage, memory consumption and running processes.",
        "priority": "Medium"
    },

    "Server_03": {
        "problem": "Server resource issue",
        "action": "Check CPU usage, memory consumption and running processes.",
        "priority": "Medium"
    }
}

# Step 3: Generate recommendations
results = []

for _, row in root_cause.iterrows():

    component = row["suspected_root_cause"]

    recommendation = recommendations.get(
        component,
        {
            "problem": "Unknown infrastructure issue",
            "action": "Perform manual infrastructure investigation.",
            "priority": "Medium"
        }
    )

    results.append({
        "root_cause": component,
        "affected_component": row["affected_component"],
        "identified_problem": recommendation["problem"],
        "recommended_action": recommendation["action"],
        "priority": recommendation["priority"]
    })

# Step 4: Create recommendation report
result_df = pd.DataFrame(results)

# Step 5: Save results
os.makedirs("datasets/processed", exist_ok=True)

output_file = "datasets/processed/infrastructure_recommendations.csv"

result_df.to_csv(output_file, index=False)

# Step 6: Display recommendations
print("\nINFRASTRUCTURE RECOMMENDATIONS")
print("--------------------------------")

print(result_df.to_string(index=False))

print("\nRecommendation generation completed!")
print("Report saved:", output_file)
