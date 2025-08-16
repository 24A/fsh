// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saved_calculation.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class SavedCalculationAdapter extends TypeAdapter<SavedCalculation> {
  @override
  final int typeId = 1;

  @override
  SavedCalculation read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SavedCalculation(
      name: fields[0] as String,
      assignments: (fields[1] as List).cast<Assignment>(),
      lastUpdated: fields[2] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, SavedCalculation obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.name)
      ..writeByte(1)
      ..write(obj.assignments)
      ..writeByte(2)
      ..write(obj.lastUpdated);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SavedCalculationAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
