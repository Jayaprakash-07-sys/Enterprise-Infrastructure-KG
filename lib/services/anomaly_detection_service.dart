import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class AnomalyDetectionService {
  Interpreter? _interpreter;

  List<String> _featureNames = [];
  List<double> _scalerMean = [];
  List<double> _scalerScale = [];

  double _threshold = 0;

  bool get isInitialized => _interpreter != null;

  // Load the trained AI model and its parameters.
  Future<void> initialize() async {
    final jsonString = await rootBundle.loadString(
      'assets/models/model_parameters.json',
    );

    final parameters = jsonDecode(jsonString);

    _featureNames =
        List<String>.from(parameters['feature_names']);

    _scalerMean =
        List<double>.from(parameters['scaler_mean']);

    _scalerScale =
        List<double>.from(parameters['scaler_scale']);

    _threshold =
        (parameters['anomaly_threshold'] as num).toDouble();

    _interpreter = await Interpreter.fromAsset(
      'assets/models/autoencoder_model.tflite',
    );
  }

  // Detect whether the infrastructure data is abnormal.
  Map<String, dynamic> detectAnomaly(
    List<double> rawValues,
  ) {
    if (_interpreter == null) {
      throw StateError('AI model is not initialized.');
    }

    if (rawValues.length != _featureNames.length) {
      throw ArgumentError(
        'Expected ${_featureNames.length} input values.',
      );
    }

    // Standardize input using Python training parameters.
    final input = List.generate(
      1,
      (row) => List.generate(
        rawValues.length,
        (i) => (rawValues[i] - _scalerMean[i]) /
            _scalerScale[i],
      ),
    );

    final output = [
      List<double>.filled(rawValues.length, 0),
    ];

    // Run TensorFlow Lite prediction.
    _interpreter!.run(input, output);

    // Calculate reconstruction error.
    double error = 0;

    for (int i = 0; i < rawValues.length; i++) {
      error += pow(
        input[0][i] - output[0][i],
        2,
      ).toDouble();
    }

    error /= rawValues.length;

    return {
      'isAnomaly': error > _threshold,
      'anomalyScore': error,
      'threshold': _threshold,
      'status': error > _threshold ? 'Abnormal' : 'Normal',
    };
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}