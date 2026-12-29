import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns
import os

# Load dataset
df = pd.read_csv("datasets/infrastructure_telemetry.csv")

# Create visualization folder
os.makedirs("visualizations", exist_ok=True)

print("\n========== DATASET INFORMATION ==========")

print("\nFirst 5 Records:")
print(df.head())

print("\nDataset Shape:")
print(df.shape)

print("\nDataset Information:")
print(df.info())

# Numerical columns
numerical_cols = [
    "cpu_usage",
    "memory_usage",
    "disk_usage",
    "network_in",
    "network_out",
    "response_time",
    "db_connections",
    "error_rate"
]

print("\n========== SUMMARY STATISTICS ==========")

print(df[numerical_cols].describe())

# Missing values
print("\n========== MISSING VALUES ==========")

print(df.isnull().sum())

# Anomaly distribution
print("\n========== ANOMALY DISTRIBUTION ==========")

print(df["anomaly"].value_counts())

# Correlation matrix
print("\n========== CORRELATION MATRIX ==========")

correlation = df[numerical_cols].corr()

print(correlation)

# Correlation heatmap
plt.figure(figsize=(11, 8))

sns.heatmap(
    correlation,
    annot=True,
    cmap="coolwarm",
    fmt=".2f"
)

plt.title("Infrastructure Telemetry Correlation")

plt.tight_layout()

plt.savefig("visualizations/correlation_heatmap.png")

plt.close()

# CPU distribution
plt.figure(figsize=(8, 5))

sns.histplot(
    df["cpu_usage"],
    kde=True
)

plt.title("CPU Usage Distribution")

plt.savefig("visualizations/cpu_distribution.png")

plt.close()

# Memory distribution
plt.figure(figsize=(8, 5))

sns.histplot(
    df["memory_usage"],
    kde=True
)

plt.title("Memory Usage Distribution")

plt.savefig("visualizations/memory_distribution.png")

plt.close()

# Normal vs abnormal observations
plt.figure(figsize=(7, 5))

sns.countplot(
    data=df,
    x="anomaly"
)

plt.title("Normal vs Abnormal Records")

plt.xticks([0, 1], ["Normal", "Abnormal"])

plt.savefig("visualizations/anomaly_distribution.png")

plt.close()

# Response time comparison
plt.figure(figsize=(8, 5))

sns.boxplot(
    data=df,
    x="anomaly",
    y="response_time"
)

plt.title("Response Time: Normal vs Abnormal")

plt.savefig("visualizations/response_time_comparison.png")

plt.close()

print("\n========== EDA COMPLETED ==========")

print("All visualizations saved successfully!")