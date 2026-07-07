import 'package:hive_flutter/adapters.dart';
import 'package:mongo_dart/mongo_dart.dart';

part 'log_model.g.dart';

enum Category { kuliah, kerja, pribadi, unknown }

@HiveType(typeId: 0)
class LogModel {
  @HiveField(0)
  final ObjectId id;
  @HiveField(1)
  final String title;
  @HiveField(2)
  final String date;
  @HiveField(3)
  final String description;
  @HiveField(4)
  final String category;
  @HiveField(5)
  final ObjectId userId;
  @HiveField(6)
  final List<ObjectId> teamIDs;
  final bool isSynced; // Status sinkronisasi lokal

  LogModel({
    required this.id,
    required this.title,
    required this.date,
    required this.description,
    required this.category,
    required this.userId,
    this.teamIDs = const [],
    this.isSynced =
        true, // Default true agar data lama dianggap tersinkronisasi
  });

  // Untuk Tugas HOTS: Konversi Map (JSON) ke Object
  factory LogModel.fromMap(Map<String, dynamic> map) {
    try {
      // Handle _id: bisa ObjectId atau String
      ObjectId parsedId;
      if (map['_id'] is ObjectId) {
        parsedId = map['_id'];
      } else {
        parsedId = ObjectId.parse(map['_id'].toString());
      }

      // Handle userId: bisa ObjectId atau String
      ObjectId parsedUserId;
      if (map['userId'] is ObjectId) {
        parsedUserId = map['userId'];
      } else {
        parsedUserId = ObjectId.parse(map['userId'].toString());
      }

      // Handle teamIDs: bisa List<ObjectId>, List<String>, atau null
      List<ObjectId> parsedTeamIDs = [];
      final rawTeamIDs = map['teamIDs'] ?? map['teamID'];
      if (rawTeamIDs is List) {
        parsedTeamIDs = rawTeamIDs.map<ObjectId>((e) {
          if (e is ObjectId) return e;
          if (e is String) return ObjectId.parse(e);
          return e as ObjectId;
        }).toList();
      }

      return LogModel(
        id: parsedId,
        category: map['category'] ?? Category.unknown.name,
        title: map['title'] ?? '',
        date: map['date'] ?? '',
        userId: parsedUserId,
        teamIDs: parsedTeamIDs,
        description: map['description'] ?? '',
        isSynced:
            map['isSynced'] ??
            true, // Default true jika tidak ada field (data dari cloud)
      );
    } catch (e) {
      print("Error parse LogModel: $e");
      // Fallback or rethrow, depending on desired error handling
      rethrow;
    }
  }

  // Konversi Object ke Map (JSON) untuk disimpan
  Map<String, dynamic> toMap() {
    return {
      '_id': id,
      'title': title,
      'date': date,
      'description': description,
      'category': category,
      'userId': userId,
      'teamIDs': teamIDs,
      'isSynced': isSynced,
    };
  }
}
