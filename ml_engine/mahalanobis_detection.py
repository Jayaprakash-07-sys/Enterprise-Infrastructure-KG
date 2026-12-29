import numpy as np
import joblib
import os

from sklearn.metrics import classification_report, confusion_matrix

print("Loading infrastructure datasets...")

# Load processed datasets
X_train = np.load("datasets/processed/X_train.npy")
X_test = np.load("datasets/processed/X_test.npy")
y_test = np.load("datasets/processed/y_test.npy")

print("Training Shape:", X_train.shape)
print("Testing Shape:", X_test.shape)

# Calculate mean of normal training observations
mean_vector = np.mean(X_train, axis=0)

# Calculate covariance matrix
covariance_matrix = np.cov(X_train, rowvar=False)

# Calculate inverse covariance matrix
# Pseudoinverse handles singular covariance matrices
inverse_covariance = np.linalg.pinv(covariance_matrix)

# Calculate Mahalanobis distances
def calculate_mahalanobis(data, mean, inverse_cov):
    differences = data - mean

    distances_squared = np.einsum(
        "ij,jk,ik->i",
        differences,
        inverse_cov,
        differences
    )

    return np.sqrt(np.maximum(distances_squared, 0))


print("\nCalculating training distances...")

train_distances = calculate_mahalanobis(
    X_train,
    mean_vector,
    inverse_covariance
)

# Determine threshold using normal training data
threshold = np.percentile(train_distances, 99)

print("Mahalanobis Threshold:", threshold)

print("\nAnalysing testing data...")

test_distances = calculate_mahalanobis(
    X_test,
    mean_vector,
    inverse_covariance
)

# Predict anomalies
y_pred = (test_distances > threshold).astype(int)

# Evaluate model
print("\n========== MAHALANOBIS EVALUATION ==========")

print("\nConfusion Matrix:")

print(confusion_matrix(y_test, y_pred))

print("\nClassification Report:")

print(
    classification_report(
        y_test,
        y_pred,
        target_names=["Normal", "Abnormal"],
        zero_division=0
    )
)

# Save model parameters
os.makedirs("models", exist_ok=True)

joblib.dump(
    mean_vector,
    "models/mahalanobis_mean.joblib"
)

joblib.dump(
    inverse_covariance,
    "models/mahalanobis_inverse_covariance.joblib"
)

joblib.dump(
    threshold,
    "models/mahalanobis_threshold.joblib"
)

# Save predictions and distances
np.save(
    "datasets/processed/mahalanobis_predictions.npy",
    y_pred
)

np.save(
    "datasets/processed/mahalanobis_distances.npy",
    test_distances
)

print("\n====================================")
print("MAHALANOBIS DETECTION COMPLETED")
print("====================================")

print("Model parameters saved successfully!")
print("Predictions saved successfully!")