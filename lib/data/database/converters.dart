import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/exercise/muscle_group.dart';

/// Stores a list of strings as a JSON array.
class StringListConverter extends TypeConverter<List<String>, String> {
  const StringListConverter();

  @override
  List<String> fromSql(String fromDb) =>
      (jsonDecode(fromDb) as List).cast<String>();

  @override
  String toSql(List<String> value) => jsonEncode(value);
}

/// Stores muscle groups as a JSON array of enum names.
class MuscleListConverter extends TypeConverter<List<MuscleGroup>, String> {
  const MuscleListConverter();

  @override
  List<MuscleGroup> fromSql(String fromDb) => [
    for (final name in (jsonDecode(fromDb) as List).cast<String>())
      MuscleGroup.fromName(name),
  ];

  @override
  String toSql(List<MuscleGroup> value) =>
      jsonEncode([for (final m in value) m.name]);
}
