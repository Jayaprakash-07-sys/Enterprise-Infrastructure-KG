import subprocess
import sys
import os

# All modules in execution order
pipeline_steps = [
    ("Telemetry Generation", "generate_telemetry.py"),
    ("Exploratory Data Analysis", "eda_analysis.py"),
    ("Data Preprocessing", "preprocess_data.py"),
    ("Autoencoder Training", "autoencoder_model.py"),
    ("Mahalanobis Detection", "mahalanobis_detection.py"),
    ("Hybrid Anomaly Detection", "hybrid_detection.py"),
    ("Alert Management", "alert_management.py"),
    ("Alert Correlation", "alert_correlation.py"),
    ("Root Cause Analysis", "root_cause_analysis.py"),
    ("Recommendation Engine", "recommendation_engine.py")
]

print("\n======================================")
print(" ENTERPRISE INFRASTRUCTURE PIPELINE")
print("======================================")

for step_name, script in pipeline_steps:

    print("\n--------------------------------------")
    print("Running:", step_name)
    print("--------------------------------------")

    if not os.path.exists(script):
        print("ERROR: File not found:", script)
        sys.exit(1)

    # Root cause analysis currently requires manual input.
    if script == "root_cause_analysis.py":
        result = subprocess.run(
            [sys.executable, script],
            input="Database_Server\n",
            text=True
        )
    else:
        result = subprocess.run(
            [sys.executable, script]
        )

    if result.returncode != 0:
        print("\nPIPELINE STOPPED!")
        print("Failed module:", script)
        sys.exit(result.returncode)

    print("Completed:", step_name)

print("\n======================================")
print(" ALL PIPELINE STEPS COMPLETED!")
print("======================================")
