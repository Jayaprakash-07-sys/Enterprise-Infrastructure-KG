import numpy as np
import pandas as pd
import os

np.random.seed(42)

# Number of infrastructure observations
n = 1000

# Generate telemetry data
data = {
    "timestamp": pd.date_range(
        start="2026-01-01",
        periods=n,
        freq="min"
    ),

    "server_id": np.random.choice(
        ["SERVER_01", "SERVER_02", "SERVER_03"], n
    ),

    "cpu_usage": np.random.normal(45, 12, n),
    "memory_usage": np.random.normal(55, 10, n),
    "disk_usage": np.random.normal(60, 8, n),
    "network_in": np.random.normal(100, 20, n),
    "network_out": np.random.normal(90, 18, n),
    "response_time": np.random.normal(150, 30, n),
    "db_connections": np.random.normal(40, 10, n),
    "error_rate": np.random.normal(2, 0.8, n)
}

df = pd.DataFrame(data)

# Restrict values
for col in ["cpu_usage", "memory_usage",
            "disk_usage", "error_rate"]:
    df[col] = df[col].clip(0, 100)

df["db_connections"] = df["db_connections"].clip(0, 200)

# Mark normal observations
df["anomaly"] = 0

# Generate 80 abnormal observations
indices = np.random.choice(df.index, 80, replace=False)

df.loc[indices, "cpu_usage"] = np.random.uniform(85, 100, 80)
df.loc[indices, "memory_usage"] = np.random.uniform(85, 100, 80)
df.loc[indices, "response_time"] = np.random.uniform(500, 1000, 80)
df.loc[indices, "error_rate"] = np.random.uniform(10, 30, 80)

df.loc[indices, "anomaly"] = 1

# Create dataset directory
os.makedirs("datasets", exist_ok=True)

# Save dataset
df.to_csv(
    "datasets/infrastructure_telemetry.csv",
    index=False
)

print("\n===== DATASET CREATED =====")
print("Total Records:", len(df))
print("Normal Records:", (df["anomaly"] == 0).sum())
print("Abnormal Records:", (df["anomaly"] == 1).sum())

print("\nDataset Preview:")
print(df.head())

print("\nDataset saved successfully!")