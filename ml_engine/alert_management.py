import numpy as np
import pandas as pd
import os
from datetime import datetime, timezone

print("Loading hybrid detection results...")

# Load hybrid model results
results = pd.read_csv(
    "datasets/processed/hybrid_results.csv"
)

# Load feature information
features = [
    "cpu_usage",
    "memory_usage",
    "disk_usage",
    "network_in",
    "network_out",
    "response_time",
    "db_connections",
    "error_rate"
]

# Load model thresholds
import joblib

ae_threshold = joblib.load(
    "models/autoencoder_threshold.joblib"
)

mahalanobis_threshold = joblib.load(
    "models/mahalanobis_threshold.joblib"
)

# Calculate normalized anomaly scores
ae_score = (
    results["reconstruction_error"] / max(ae_threshold, 1e-10)
)

mahalanobis_score = (
    results["mahalanobis_distance"] /
    max(mahalanobis_threshold, 1e-10)
)

results["anomaly_score"] = np.maximum(
    ae_score,
    mahalanobis_score
)

# Generate alerts
alerts = []

for index, row in results.iterrows():

    if row["hybrid_prediction"] == 0:
        continue

    score = row["anomaly_score"]

    # Initial severity policy
    if score >= 2.0:
        severity = "CRITICAL"

    elif score >= 1.5:
        severity = "HIGH"

    else:
        severity = "MEDIUM"

    if (
        row["autoencoder"] == 1
        and row["mahalanobis"] == 1
    ):
        detection_method = "Both Models"

    elif row["autoencoder"] == 1:
        detection_method = "Autoencoder"

    else:
        detection_method = "Mahalanobis Distance"

    alerts.append({

        "alert_id": f"ALT-{index + 1:04d}",

        "observation_id": index + 1,

        "severity": severity,

        "anomaly_score": round(float(score), 4),

        "detection_method": detection_method,

        "autoencoder_prediction": int(row["autoencoder"]),

        "mahalanobis_prediction": int(row["mahalanobis"]),

        "status": "OPEN",

        "generated_at": datetime.now(
            timezone.utc
        ).isoformat()

    })

# Convert alerts to DataFrame
alerts_df = pd.DataFrame(alerts)

# Create output directory
os.makedirs("datasets/processed", exist_ok=True)

# Save alerts
alerts_df.to_csv(
    "datasets/processed/infrastructure_alerts.csv",
    index=False
)

# Display results
print("\n========== ALERT MANAGEMENT RESULTS ==========")

print("Total Observations:", len(results))

print("Total Alerts Generated:", len(alerts_df))

if not alerts_df.empty:

    print("\nSeverity Distribution:")

    print(
        alerts_df["severity"].value_counts()
    )

    print("\nDetection Methods:")

    print(
        alerts_df["detection_method"].value_counts()
    )

    print("\nAlert Preview:")

    print(alerts_df.head())

else:
    print("No anomalies detected.")

print("\n================================")
print("ALERT MANAGEMENT COMPLETED")
print("================================")

print("Alerts saved successfully!")