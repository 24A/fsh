import 'package:hive/hive.dart';
import 'grade_model.dart'; // Your existing grade model

part 'saved_calculation.g.dart';

@HiveType(typeId: 1)
class SavedCalculation extends HiveObject {
  @HiveField(0)
  String name;

  @HiveField(1)
  List<Assignment> assignments;

  @HiveField(2)
  DateTime lastUpdated;

  SavedCalculation({
    required this.name,
    required this.assignments,
    required this.lastUpdated,
  });
}