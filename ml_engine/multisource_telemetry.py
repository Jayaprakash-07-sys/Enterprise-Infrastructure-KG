import pandas as pd
import os

# Step 1: Load existing telemetry
input_file = "datasets/infrastructure_telemetry.csv"

if not os.path.exists(input_file):
    raise FileNotFoundError("Original telemetry dataset not found!")

df = pd.read_csv(input_file)

# Step 2: Define telemetry sources
sources = {
    "system_metrics": [
        "timestamp", "server_id",
        "cpu_usage", "memory_usage", "disk_usage"
    ],

    "application_logs": [
        "timestamp", "server_id",
        "response_time", "error_rate"
    ],

    "network_metrics": [
        "timestamp", "server_id",
        "network_in", "network_out"
    ],

    "database_metrics": [
        "timestamp", "server_id",
        "db_connections"
    ]
}

# Step 3: Create source-specific datasets
output_folder = "datasets/multisource"

os.makedirs(output_folder, exist_ok=True)

print("\nMULTI-SOURCE TELEMETRY INTEGRATION")
print("--------------------------------")

for source_name, columns in sources.items():

    missing = [col for col in columns if col not in df.columns]

    if missing:
        raise ValueError(
            f"Missing columns in {source_name}: {missing}"
        )

    source_df = df[columns].copy()

    output_file = os.path.join(
        output_folder,
        source_name + ".csv"
    )

    source_df.to_csv(output_file, index=False)

    print(source_name, ":", len(source_df), "records saved")

# Step 4: Combine all sources into one unified dataset
unified_df = df.copy()

unified_file = os.path.join(
    output_folder,
    "unified_telemetry.csv"
)

unified_df.to_csv(unified_file, index=False)

# Step 5: Display integration summary
print("\nINTEGRATION SUMMARY")
print("--------------------------------")

print("System Metrics:", len(
    pd.read_csv(os.path.join(output_folder, "system_metrics.csv"))
))

print("Application Logs:", len(
    pd.read_csv(os.path.join(output_folder, "application_logs.csv"))
))

print("Network Metrics:", len(
    pd.read_csv(os.path.join(output_folder, "network_metrics.csv"))
))

print("Database Metrics:", len(
    pd.read_csv(os.path.join(output_folder, "database_metrics.csv"))
))

print("\nUnified Dataset:", len(unified_df))

print("\nMulti-source integration completed!")
print("Output folder:", output_folder)
