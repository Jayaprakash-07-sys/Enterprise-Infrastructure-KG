import 'package:flutter/foundation.dart';
import 'package:isar_community/isar.dart';
import 'package:path_provider/path_provider.dart';

import '../models/infrastructure_alert.dart';

class IsarService {
  static late Isar db;

  static Future<void> initialize() async {
    final directory = await getApplicationDocumentsDirectory();

    db = await Isar.open(
      [InfrastructureAlertSchema],
      directory: directory.path,
    );

    debugPrint('Isar database initialized successfully!');
  }

  static Future<void> saveAlert(
    InfrastructureAlert alert,
  ) async {
    await db.writeTxn(() async {
      await db.infrastructureAlerts.put(alert);
    });

    debugPrint('Infrastructure alert saved successfully!');
  }

  static Future<List<InfrastructureAlert>> getAlerts() async {
    return await db.infrastructureAlerts.where().findAll();
  }

  static Future<void> deleteAlert(int id) async {
    await db.writeTxn(() async {
      await db.infrastructureAlerts.delete(id);
    });
  }
}
