import numpy as np
import tensorflow as tf

print("Loading original model...")

keras_model = tf.keras.models.load_model(
    "models/autoencoder_model.h5"
)

print("Loading TensorFlow Lite model...")

interpreter = tf.lite.Interpreter(
    model_path="models/autoencoder_model.tflite"
)

interpreter.allocate_tensors()

input_details = interpreter.get_input_details()
output_details = interpreter.get_output_details()

# Load test dataset
X_test = np.load("datasets/processed/X_test.npy")

# Test five samples
samples = X_test[:5].astype(np.float32)

print("\nComparing model predictions...")

for i, sample in enumerate(samples):

    original_output = keras_model.predict(
        sample.reshape(1, -1),
        verbose=0
    )

    interpreter.set_tensor(
        input_details[0]["index"],
        sample.reshape(1, -1)
    )

    interpreter.invoke()

    tflite_output = interpreter.get_tensor(
        output_details[0]["index"]
    )

    difference = np.max(
        np.abs(original_output - tflite_output)
    )

    print(
        f"Sample {i + 1}: Maximum difference = {difference:.8f}"
    )

print("\nTensorFlow Lite verification completed!")