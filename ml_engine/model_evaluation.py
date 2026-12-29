import numpy as np
import os

from sklearn.metrics import (
    accuracy_score,
    precision_score,
    recall_score,
    f1_score,
    confusion_matrix,
    classification_report
)

# Load actual labels and hybrid predictions
base_path = "datasets/processed"

actual_file = os.path.join(base_path, "y_test.npy")
prediction_file = os.path.join(
    base_path, "hybrid_predictions.npy"
)

if not os.path.exists(actual_file):
    raise FileNotFoundError("Actual labels not found!")

if not os.path.exists(prediction_file):
    raise FileNotFoundError("Hybrid predictions not found!")

y_true = np.load(actual_file)
y_pred = np.load(prediction_file)

# Calculate evaluation metrics
accuracy = accuracy_score(y_true, y_pred)
precision = precision_score(y_true, y_pred, zero_division=0)
recall = recall_score(y_true, y_pred, zero_division=0)
f1 = f1_score(y_true, y_pred, zero_division=0)

tn, fp, fn, tp = confusion_matrix(
    y_true, y_pred, labels=[0, 1]
).ravel()

false_positive_rate = fp / (fp + tn) if (fp + tn) else 0

# Display results
print("\nHYBRID MODEL EVALUATION")
print("--------------------------------")

print("Accuracy:", round(accuracy * 100, 2), "%")
print("Precision:", round(precision * 100, 2), "%")
print("Recall:", round(recall * 100, 2), "%")
print("F1 Score:", round(f1 * 100, 2), "%")
print(
    "False Positive Rate:",
    round(false_positive_rate * 100, 2), "%"
)

print("\nConfusion Matrix:")
print(confusion_matrix(y_true, y_pred, labels=[0, 1]))

print("\nClassification Report:")
print(classification_report(
    y_true, y_pred, zero_division=0
))

# Save evaluation results
results = {
    "Accuracy": accuracy,
    "Precision": precision,
    "Recall": recall,
    "F1_Score": f1,
    "False_Positive_Rate": false_positive_rate,
    "True_Negatives": int(tn),
    "False_Positives": int(fp),
    "False_Negatives": int(fn),
    "True_Positives": int(tp)
}

import pandas as pd

pd.DataFrame([results]).to_csv(
    os.path.join(base_path, "model_evaluation.csv"),
    index=False
)

print("\nEvaluation completed successfully!")
print("Saved: datasets/processed/model_evaluation.csv")