import 'package:hive_flutter/hive_flutter.dart';
import 'package:logbook_010/helpers/log_helpers.dart';

class LocalDatabaseService {
  static final LocalDatabaseService _instance =
      LocalDatabaseService._internal();
  factory LocalDatabaseService() => _instance;
  LocalDatabaseService._internal();

  bool _isInitialized = false;

  /// Inisialisasi Hive
  Future<void> initHive() async {
    if (_isInitialized) return;
    await Hive.initFlutter();
    _isInitialized = true;
    await LogHelper.writeLog(
      "LOCAL DB: Hive diinisialisasi",
      source: "local_db_service.dart",
    );
  }

  /// Membuka Box (Tabel) secara generic
  Future<Box> _getBox(String boxName) async {
    if (!Hive.isBoxOpen(boxName)) {
      return await Hive.openBox(boxName);
    }
    return Hive.box(boxName);
  }

  /// CREATE: Menambahkan list raw map ke local db (mengandung id unique dart ObjectId string)
  Future<void> insert(
    String boxName,
    String id,
    Map<String, dynamic> data,
  ) async {
    try {
      final box = await _getBox(boxName);
      await box.put(id, data);
      await LogHelper.writeLog(
        "LOCAL DB: Simpan $id ke '$boxName' berhasil",
        source: "local_db_service.dart",
        level: 2,
      );
    } catch (e) {
      await LogHelper.writeLog(
        "LOCAL DB: Gagal menyimpan $id ke '$boxName' - $e",
        source: "local_db_service.dart",
        level: 1,
      );
      rethrow;
    }
  }

  /// READ: Mengambil semua data dari box lokal
  Future<List<Map<String, dynamic>>> fetchAll(String boxName) async {
    try {
      final box = await _getBox(boxName);
      return box.values
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (e) {
      await LogHelper.writeLog(
        "LOCAL DB: Gagal baca '$boxName' - $e",
        source: "local_db_service.dart",
        level: 1,
      );
      return [];
    }
  }

  /// READ: Mengambil satu data dari box lokal berdasar ID
  Future<Map<String, dynamic>?> fetchOne(String boxName, String id) async {
    try {
      final box = await _getBox(boxName);
      final data = box.get(id);
      if (data != null) {
        return Map<String, dynamic>.from(data as Map);
      }
      return null;
    } catch (e) {
      await LogHelper.writeLog(
        "LOCAL DB: Gagal baca $id di '$boxName' - $e",
        source: "local_db_service.dart",
        level: 1,
      );
      return null;
    }
  }

  /// UPDATE: Memperbarui data ke local db (karena format data Hive Key-Value Map, sama dengan Insert)
  Future<void> update(
    String boxName,
    String id,
    Map<String, dynamic> data,
  ) async {
    await insert(
      boxName,
      id,
      data,
    ); // Hive put() bersifat upsert (insert or replace)
    await LogHelper.writeLog(
      "LOCAL DB: Update $id di '$boxName' berhasil",
      source: "local_db_service.dart",
      level: 2,
    );
  }

  /// DELETE: Menghapus data dari local db
  Future<void> delete(String boxName, String id) async {
    try {
      final box = await _getBox(boxName);
      await box.delete(id);
      await LogHelper.writeLog(
        "LOCAL DB: Hapus $id dari '$boxName' berhasil",
        source: "local_db_service.dart",
        level: 2,
      );
    } catch (e) {
      await LogHelper.writeLog(
        "LOCAL DB: Gagal hapus $id di '$boxName' - $e",
        source: "local_db_service.dart",
        level: 1,
      );
      rethrow;
    }
  }

  /// CLEAR: Mengosongkan satu tabel/box (misal ketika full sync beres / logout full)
  Future<void> clearBox(String boxName) async {
    try {
      final box = await _getBox(boxName);
      await box.clear();
      await LogHelper.writeLog(
        "LOCAL DB: Box $boxName dibersihkan",
        source: "local_db_service.dart",
        level: 2,
      );
    } catch (e) {
      await LogHelper.writeLog(
        "LOCAL DB: Gagal membersihkan box $boxName - $e",
        source: "local_db_service.dart",
        level: 1,
      );
    }
  }
}
