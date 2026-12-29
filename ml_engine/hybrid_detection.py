import numpy as np
import tensorflow as tf
import joblib
import pandas as pd
import os

from sklearn.metrics import (
    confusion_matrix,
    classification_report,
    accuracy_score,
    precision_score,
    recall_score,
    f1_score
)

print("\nLoading infrastructure data...")

# Load testing data
X_test = np.load("datasets/processed/X_test.npy")
y_test = np.load("datasets/processed/y_test.npy")

# ==================================
# 1. AUTOENCODER DETECTION
# ==================================

print("\nRunning Autoencoder...")

autoencoder = tf.keras.models.load_model(
    "models/autoencoder_model.h5"
)

ae_threshold = joblib.load(
    "models/autoencoder_threshold.joblib"
)

ae_predictions = autoencoder.predict(
    X_test,
    verbose=0
)

ae_errors = np.mean(
    np.square(X_test - ae_predictions),
    axis=1
)

ae_result = (ae_errors > ae_threshold).astype(int)

# ==================================
# 2. MAHALANOBIS DETECTION
# ==================================

print("Running Mahalanobis Distance...")

mean_vector = joblib.load(
    "models/mahalanobis_mean.joblib"
)

inverse_covariance = joblib.load(
    "models/mahalanobis_inverse_covariance.joblib"
)

mahalanobis_threshold = joblib.load(
    "models/mahalanobis_threshold.joblib"
)

difference = X_test - mean_vector

distances_squared = np.einsum(
    "ij,jk,ik->i",
    difference,
    inverse_covariance,
    difference
)

mahalanobis_distances = np.sqrt(
    np.maximum(distances_squared, 0)
)

mahalanobis_result = (
    mahalanobis_distances > mahalanobis_threshold
).astype(int)

# ==================================
# 3. HYBRID DETECTION
# ==================================

print("\nCombining both models...")

hybrid_predictions = np.logical_or(
    ae_result,
    mahalanobis_result
).astype(int)

# ==================================
# 4. EVALUATION
# ==================================

print("\n========== HYBRID MODEL RESULTS ==========")

print("\nAutoencoder Results:")
print(confusion_matrix(y_test, ae_result))

print("\nMahalanobis Results:")
print(confusion_matrix(y_test, mahalanobis_result))

print("\nHybrid Results:")
print(confusion_matrix(y_test, hybrid_predictions))

print("\nHybrid Classification Report:")

print(
    classification_report(
        y_test,
        hybrid_predictions,
        target_names=["Normal", "Abnormal"],
        zero_division=0
    )
)

print("\n========== PERFORMANCE METRICS ==========")

print(
    "Accuracy:",
    accuracy_score(y_test, hybrid_predictions)
)

print(
    "Precision:",
    precision_score(y_test, hybrid_predictions, zero_division=0)
)

print(
    "Recall:",
    recall_score(y_test, hybrid_predictions, zero_division=0)
)

print(
    "F1 Score:",
    f1_score(y_test, hybrid_predictions, zero_division=0)
)

# ==================================
# 5. SAVE RESULTS
# ==================================

os.makedirs("datasets/processed", exist_ok=True)

results = pd.DataFrame({
    "actual": y_test,
    "autoencoder": ae_result,
    "mahalanobis": mahalanobis_result,
    "hybrid_prediction": hybrid_predictions,
    "reconstruction_error": ae_errors,
    "mahalanobis_distance": mahalanobis_distances
})

results.to_csv(
    "datasets/processed/hybrid_results.csv",
    index=False
)

np.save(
    "datasets/processed/hybrid_predictions.npy",
    hybrid_predictions
)

print("\n================================")
print("HYBRID DETECTION COMPLETED")
print("================================")

print("Results saved successfully!")