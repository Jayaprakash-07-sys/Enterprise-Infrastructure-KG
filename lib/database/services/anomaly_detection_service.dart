import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class AnomalyDetectionService {
  Interpreter? _interpreter;

  List<String> _featureNames = [];
  List<double> _scalerMean = [];
  List<double> _scalerScale = [];

  double _threshold = 0;

  bool get isInitialized => _interpreter != null;

  Future<void> initialize() async {
    try {
      // Load preprocessing parameters.
      final jsonString = await rootBundle.loadString(
        'assets/models/model_parameters.json',
      );

      final parameters = jsonDecode(jsonString);

      _featureNames = List<String>.from(
        parameters['feature_names'],
      );

      _scalerMean = (parameters['scaler_mean'] as List)
          .map((value) => (value as num).toDouble())
          .toList();

      _scalerScale = (parameters['scaler_scale'] as List)
          .map((value) => (value as num).toDouble())
          .toList();

      _threshold =
          (parameters['anomaly_threshold'] as num).toDouble();

      if (_featureNames.length != 8 ||
          _scalerMean.length != 8 ||
          _scalerScale.length != 8) {
        throw StateError(
          'AI preprocessing parameters must contain 8 features.',
        );
      }

      if (_scalerScale.any(
        (value) => !value.isFinite || value == 0,
      )) {
        throw StateError('Invalid scaler values.');
      }

      // Load TensorFlow Lite model.
      _interpreter = await Interpreter.fromAsset(
        'assets/models/autoencoder_model.tflite',
      );

      debugPrint('AI MODEL INITIALIZED SUCCESSFULLY!');
    } catch (e) {
      debugPrint('AI initialization failed: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> detectAnomaly(
    List<double> rawFeatures,
  ) async {
    if (_interpreter == null) {
      throw StateError('AI model is not initialized.');
    }

    if (rawFeatures.length != 8) {
      throw ArgumentError(
        'Exactly 8 input features are required.',
      );
    }

    if (rawFeatures.any((value) => !value.isFinite)) {
      throw ArgumentError('Input features must be finite.');
    }

    // Standardize raw telemetry using Python scaler.
    final normalizedFeatures = List<double>.generate(
      8,
      (i) => (rawFeatures[i] - _scalerMean[i]) /
          _scalerScale[i],
    );

    final input = [normalizedFeatures];

    final output = [
      List<double>.filled(8, 0.0),
    ];

    // Run TensorFlow Lite inference.
    _interpreter!.run(input, output);

    // Calculate reconstruction error.
    double error = 0;

    for (int i = 0; i < 8; i++) {
      final difference =
          normalizedFeatures[i] - output[0][i];

      error += difference * difference;
    }

    final reconstructionError = error / 8;

    final isAnomaly =
        reconstructionError > _threshold;

    return {
      'isAnomaly': isAnomaly,
      'anomalyScore': reconstructionError,
      'reconstructionError': reconstructionError,
      'threshold': _threshold,
      'status': isAnomaly
          ? 'ANOMALY DETECTED'
          : 'NORMAL',
    };
  }

  // Close the TensorFlow Lite interpreter safely.
  void close() {
    _interpreter?.close();
    _interpreter = null;
  }
}