import pandas as pd
import numpy as np
import os
import joblib

from sklearn.preprocessing import StandardScaler
from sklearn.model_selection import train_test_split

# Load dataset
df = pd.read_csv("datasets/infrastructure_telemetry.csv")

print("Original Dataset Shape:", df.shape)

# Select numerical features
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

# Replace infinite values
df[features] = df[features].replace(
    [np.inf, -np.inf], np.nan
)

# Handle missing values using column medians
for column in features:
    df[column] = df[column].fillna(df[column].median())

# Separate normal and abnormal observations
normal_data = df[df["anomaly"] == 0].copy()
abnormal_data = df[df["anomaly"] == 1].copy()

print("\nNormal Records:", len(normal_data))
print("Abnormal Records:", len(abnormal_data))

# Split normal observations
train_normal, test_normal = train_test_split(
    normal_data,
    test_size=0.20,
    random_state=42
)

# Combine normal test data and abnormal data
test_data = pd.concat(
    [test_normal, abnormal_data],
    ignore_index=True
)

# Shuffle test data
test_data = test_data.sample(
    frac=1,
    random_state=42
).reset_index(drop=True)

# Extract features and labels
X_train = train_normal[features].values
X_test = test_data[features].values

y_test = test_data["anomaly"].values

# Normalize features
scaler = StandardScaler()

X_train_scaled = scaler.fit_transform(X_train)
X_test_scaled = scaler.transform(X_test)

# Create output directories
os.makedirs("datasets/processed", exist_ok=True)
os.makedirs("models", exist_ok=True)

# Save processed datasets
np.save(
    "datasets/processed/X_train.npy",
    X_train_scaled
)

np.save(
    "datasets/processed/X_test.npy",
    X_test_scaled
)

np.save(
    "datasets/processed/y_test.npy",
    y_test
)

# Save scaler for future predictions
joblib.dump(
    scaler,
    "models/scaler.joblib"
)

# Save feature names
joblib.dump(
    features,
    "models/feature_names.joblib"
)

print("\n========== PREPROCESSING COMPLETED ==========")

print("Training Shape:", X_train_scaled.shape)
print("Testing Shape:", X_test_scaled.shape)

print("Normal Test Records:", (y_test == 0).sum())
print("Abnormal Test Records:", (y_test == 1).sum())

print("\nProcessed datasets saved successfully!")