import json
import joblib
from pathlib import Path

# Locate the project folders
ML_DIR = Path(__file__).resolve().parent
PROJECT_DIR = ML_DIR.parent

MODEL_DIR = ML_DIR / "models"
OUTPUT_DIR = PROJECT_DIR / "assets" / "models"

OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

# Load the trained preprocessing and model parameters
scaler = joblib.load(MODEL_DIR / "scaler.joblib")
threshold = joblib.load(MODEL_DIR / "autoencoder_threshold.joblib")
feature_names = joblib.load(MODEL_DIR / "feature_names.joblib")

# Prepare parameters for Flutter
parameters = {
    "feature_names": [str(name) for name in feature_names],
    "scaler_mean": scaler.mean_.tolist(),
    "scaler_scale": scaler.scale_.tolist(),
    "anomaly_threshold": float(threshold)
}

# Export as JSON
output_file = OUTPUT_DIR / "model_parameters.json"

with open(output_file, "w", encoding="utf-8") as file:
    json.dump(parameters, file, indent=4)

print("Model parameters exported successfully!")
print(f"Saved at: {output_file}")
print("Features:", feature_names)
print("Anomaly threshold:", threshold)
