import pandas as pd
import os

# Step 1: Load generated infrastructure alerts
input_file = "datasets/processed/infrastructure_alerts.csv"

if not os.path.exists(input_file):
    raise FileNotFoundError(
        "infrastructure_alerts.csv not found. "
        "Run alert_management.py first."
    )

alerts = pd.read_csv(input_file)

if alerts.empty:
    print("No alerts available for correlation.")
    exit()

# Step 2: Sort alerts by observation ID
alerts = alerts.sort_values("observation_id").reset_index(drop=True)

# Step 3: Group nearby observations
CORRELATION_WINDOW = 5

incidents = []
current_group = []
previous_id = None

for _, alert in alerts.iterrows():

    observation_id = int(alert["observation_id"])

    if (
        previous_id is not None
        and observation_id - previous_id > CORRELATION_WINDOW
    ):
        incidents.append(current_group)
        current_group = []

    current_group.append(alert)
    previous_id = observation_id

if current_group:
    incidents.append(current_group)

# Step 4: Generate correlated incidents
correlated_incidents = []

severity_priority = {
    "Medium": 1,
    "High": 2,
    "Critical": 3
}

for index, group in enumerate(incidents, start=1):

    group_df = pd.DataFrame(group)

    highest_severity = max(
        group_df["severity"],
        key=lambda x: severity_priority.get(x, 0)
    )

    methods = sorted(
        set(group_df["detection_method"].dropna())
    )

    correlated_incidents.append({
        "incident_id": f"INC-{index:03d}",
        "total_alerts": len(group_df),
        "highest_severity": highest_severity,
        "average_anomaly_score": round(
            group_df["anomaly_score"].mean(), 3
        ),
        "detection_methods": ", ".join(methods),
        "observation_ids": ", ".join(
            group_df["observation_id"].astype(str)
        ),
        "status": "OPEN"
    })

# Step 5: Save incident report
output_file = "datasets/processed/correlated_incidents.csv"

result = pd.DataFrame(correlated_incidents)
result.to_csv(output_file, index=False)

# Step 6: Display results
print("\nINTELLIGENT ALERT CORRELATION")
print("--------------------------------")

print("Total Alerts:", len(alerts))
print("Correlated Incidents:", len(result))

print("\nIncident Summary:")
print(result.to_string(index=False))

print("\nCorrelation completed successfully!")
print("Saved:", output_file)
