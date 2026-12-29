import numpy as np
import tensorflow as tf
import joblib
import os

from tensorflow.keras.models import Model
from tensorflow.keras.layers import Input, Dense
from sklearn.metrics import classification_report, confusion_matrix

# Set random seed
np.random.seed(42)
tf.random.set_seed(42)

print("Loading infrastructure datasets...")

# Load processed datasets
X_train = np.load("datasets/processed/X_train.npy")
X_test = np.load("datasets/processed/X_test.npy")
y_test = np.load("datasets/processed/y_test.npy")

print("Training data:", X_train.shape)
print("Testing data:", X_test.shape)

# Input layer
input_dim = X_train.shape[1]

input_layer = Input(shape=(input_dim,))

# Encoder
encoded = Dense(6, activation="relu")(input_layer)
encoded = Dense(4, activation="relu")(encoded)

# Decoder
decoded = Dense(6, activation="relu")(encoded)
decoded = Dense(input_dim, activation="linear")(decoded)

# Build Autoencoder
autoencoder = Model(input_layer, decoded)

# Compile
autoencoder.compile(
    optimizer="adam",
    loss="mse"
)

print("\nTraining Autoencoder...")

# Train only on normal observations
history = autoencoder.fit(
    X_train,
    X_train,
    epochs=50,
    batch_size=32,
    shuffle=True,
    validation_split=0.1,
    verbose=1
)

# Calculate training reconstruction errors
train_predictions = autoencoder.predict(
    X_train,
    verbose=0
)

train_errors = np.mean(
    np.square(X_train - train_predictions),
    axis=1
)

# Calculate anomaly threshold
threshold = np.percentile(train_errors, 99)

print("\nAnomaly Threshold:", threshold)

# Predict testing data
test_predictions = autoencoder.predict(
    X_test,
    verbose=0
)

test_errors = np.mean(
    np.square(X_test - test_predictions),
    axis=1
)

# Detect anomalies
y_pred = (test_errors > threshold).astype(int)

# Evaluate model
print("\n========== MODEL EVALUATION ==========")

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

# Save trained model
os.makedirs("models", exist_ok=True)

autoencoder.save("models/autoencoder_model.h5")

# Save threshold
joblib.dump(
    threshold,
    "models/autoencoder_threshold.joblib"
)

print("\n================================")
print("AUTOENCODER TRAINING COMPLETED")
print("================================")

print("Model saved successfully!")
print("Threshold saved successfully!")