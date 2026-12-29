import pandas as pd
import numpy as np
import os

# Step 1: Load hybrid detection results
input_file = "datasets/processed/hybrid_results.csv"

if not os.path.exists(input_file):
    raise FileNotFoundError("Hybrid results not found!")

df = pd.read_csv(input_file)

# Step 2: Validate required columns
required_columns = [
    "actual",
    "autoencoder",
    "mahalanobis",
    "hybrid_prediction",
    "reconstruction_error",
    "mahalanobis_distance"
]

for column in required_columns:
    if column not in df.columns:
        raise ValueError(f"Missing column: {column}")

# Step 3: Identify normal historical observations
normal_data = df[df["actual"] == 0]

if len(normal_data) < 10:
    raise ValueError("Insufficient normal observations for calibration!")

# Step 4: Calculate adaptive thresholds
ae_threshold = normal_data["reconstruction_error"].quantile(0.99)

maha_threshold = normal_data["mahalanobis_distance"].quantile(0.99)

print("\nADAPTIVE THRESHOLD CALIBRATION")
print("--------------------------------")
print("Autoencoder threshold:", round(ae_threshold, 4))
print("Mahalanobis threshold:", round(maha_threshold, 4))

# Step 5: Calculate normalized anomaly scores
df["ae_score_ratio"] = (
    df["reconstruction_error"] / max(ae_threshold, 1e-10)
)

df["maha_score_ratio"] = (
    df["mahalanobis_distance"] / max(maha_threshold, 1e-10)
)

df["adaptive_anomaly_score"] = df[
    ["ae_score_ratio", "maha_score_ratio"]
].max(axis=1)

# Step 6: Adaptive severity classification
def classify_severity(row):

    if row["hybrid_prediction"] == 0:
        return "Normal"

    score = row["adaptive_anomaly_score"]

    if score >= 2.0:
        return "Critical"

    elif score >= 1.5:
        return "High"

    else:
        return "Medium"


df["severity"] = df.apply(classify_severity, axis=1)

# Step 7: Identify detection methods
def detection_method(row):

    methods = []

    if row["autoencoder"] == 1:
        methods.append("Autoencoder")

    if row["mahalanobis"] == 1:
        methods.append("Mahalanobis")

    return " + ".join(methods) if methods else "Normal"


df["detection_method"] = df.apply(
    detection_method, axis=1
)

# Step 8: Generate alert records
alerts = df[df["hybrid_prediction"] == 1].copy()

alerts["alert_id"] = [
    f"ADP-{i:04d}" for i in range(1, len(alerts) + 1)
]

alerts["observation_id"] = alerts.index

alerts["status"] = "OPEN"

alerts["generated_at"] = pd.Timestamp.now()

# Step 9: Arrange output columns
output_columns = [
    "alert_id",
    "observation_id",
    "severity",
    "adaptive_anomaly_score",
    "reconstruction_error",
    "mahalanobis_distance",
    "detection_method",
    "status",
    "generated_at"
]

alerts = alerts[output_columns]

# Step 10: Save adaptive alerts
output_folder = "datasets/processed"

os.makedirs(output_folder, exist_ok=True)

output_file = os.path.join(
    output_folder,
    "adaptive_infrastructure_alerts.csv"
)

alerts.to_csv(output_file, index=False)

# Step 11: Display results
print("\nADAPTIVE ALERT MANAGEMENT")
print("--------------------------------")

print("Total observations:", len(df))
print("Total alerts:", len(alerts))

print("\nSeverity Summary:")

print(
    alerts["severity"].value_counts().to_string()
)

print("\nDetection Method Summary:")

print(
    alerts["detection_method"].value_counts().to_string()
)

print("\nAdaptive alert management completed!")
print("Saved:", output_file)
