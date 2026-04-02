import 'package:mongo_dart/mongo_dart.dart';

class UserModel {
  final ObjectId id;
  final String username;
  final String role;
  final ObjectId? teamID;

  UserModel({
    required this.id,
    required this.username,
    required this.role,
    this.teamID,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['_id'],
      username: map['username'],
      role: map['role'],
      teamID: map['teamID'],
    );
  }

  Map<String, dynamic> toMap() {
    return {'_id': id, 'username': username, 'role': role, 'teamID': teamID};
  }
}
