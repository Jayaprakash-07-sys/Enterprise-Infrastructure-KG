import 'package:isar_community/isar.dart';

part 'infrastructure_alert.g.dart';

@collection
class InfrastructureAlert {
  Id id = Isar.autoIncrement;

  late String alertId;

  late String severity;

  late String component;

  late String description;

  late String status;

  late DateTime createdAt;

  bool isResolved = false;
}
