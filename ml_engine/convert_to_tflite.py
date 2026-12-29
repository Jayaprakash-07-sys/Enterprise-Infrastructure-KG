import os
import tensorflow as tf

# Define model paths
model_path = "models/autoencoder_model.h5"
output_path = "models/autoencoder_model.tflite"

print("Loading trained Autoencoder model...")

# Load trained model
model = tf.keras.models.load_model(model_path)

print("Model loaded successfully!")

# Convert Keras model to TensorFlow Lite
converter = tf.lite.TFLiteConverter.from_keras_model(model)

# Enable optimization
converter.optimizations = [tf.lite.Optimize.DEFAULT]

tflite_model = converter.convert()

# Save converted model
os.makedirs("models", exist_ok=True)

with open(output_path, "wb") as file:
    file.write(tflite_model)

print("\nTensorFlow Lite conversion completed!")
print("Saved at:", output_path)
print("Model size:", round(len(tflite_model) / 1024, 2), "KB")
