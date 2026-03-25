import 'package:logbook_010/helpers/log_helpers.dart';
import 'package:mongo_dart/mongo_dart.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class MongoService {
  static final MongoService _instance = MongoService._internal();

  // Menggunakan nullable agar kita bisa mengecek status inisialisasi
  Db? _db;

  final String _source = "mongo_service.dart";

  factory MongoService() => _instance;
  MongoService._internal();

  /// Inisialisasi Koneksi ke MongoDB Atlas
  Future<void> connect() async {
    try {
      final dbUri = dotenv.env['MONGODB_URI'];
      if (dbUri == null) throw Exception("MONGODB_URI tidak ditemukan di .env");

      _db = await Db.create(dbUri);

      // Timeout 15 detik agar lebih toleran terhadap jaringan seluler
      await _db!.open().timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception(
            "Koneksi Timeout. Cek IP Whitelist (0.0.0.0/0) atau Sinyal HP.",
          );
        },
      );

      await LogHelper.writeLog(
        "DATABASE: Terhubung & Koleksi Siap",
        source: _source,
        level: 2,
      );
    } catch (e) {
      await LogHelper.writeLog(
        "DATABASE: Gagal Koneksi - $e",
        source: _source,
        level: 1,
      );
      rethrow;
    }
  }

  /// Fungsi Internal untuk memastikan koleksi siap digunakan (Anti-LateInitializationError)
  Future<DbCollection> getSafeCollection(String collectionName) async {
    if (_db == null || !_db!.isConnected) {
      await LogHelper.writeLog(
        "INFO: Koleksi belum siap, mencoba rekoneksi...",
        source: _source,
        level: 3,
      );
      await connect();
    }
    return _db!.collection(collectionName);
  }

  /// CREATE: Menambahkan data baru secara generik
  Future<void> insert(String collectionName, Map<String, dynamic> data) async {
    try {
      final collection = await getSafeCollection(collectionName);
      await collection.insertOne(data);

      await LogHelper.writeLog(
        "DATABASE: Simpan data ke '$collectionName' berhasil",
        source: _source,
        level: 2,
      );
    } catch (e) {
      await LogHelper.writeLog(
        "DATABASE: Gagal simpan ke '$collectionName' - $e",
        source: _source,
        level: 1,
      );
      rethrow;
    }
  }

  /// UPDATE: Memperbarui data berdasarkan ID secara generik
  Future<void> update(
    String collectionName,
    ObjectId id,
    Map<String, dynamic> data,
  ) async {
    try {
      final collection = await getSafeCollection(collectionName);
      await collection.replaceOne(where.id(id), data);

      await LogHelper.writeLog(
        "DATABASE: Update data di '$collectionName' berhasil",
        source: _source,
        level: 2,
      );
    } catch (e) {
      await LogHelper.writeLog(
        "DATABASE: Gagal update di '$collectionName' - $e",
        source: _source,
        level: 1,
      );
      rethrow;
    }
  }

  /// DELETE: Menghapus dokumen secara generik
  Future<void> delete(String collectionName, ObjectId id) async {
    try {
      final collection = await getSafeCollection(collectionName);
      await collection.remove(where.id(id));

      await LogHelper.writeLog(
        "DATABASE: Hapus data di '$collectionName' (ID: $id) berhasil",
        source: _source,
        level: 2,
      );
    } catch (e) {
      await LogHelper.writeLog(
        "DATABASE: Gagal hapus di '$collectionName' - $e",
        source: _source,
        level: 1,
      );
      rethrow;
    }
  }

  /// READ: Mengambil data berdasarkan filter secara generik
  Future<List<Map<String, dynamic>>> fetch(
    String collectionName,
    SelectorBuilder filter,
  ) async {
    try {
      final collection = await getSafeCollection(collectionName);
      return await collection.find(filter).toList();
    } catch (e) {
      await LogHelper.writeLog(
        "DATABASE: Gagal mengambil data '$collectionName' - $e",
        source: _source,
        level: 1,
      );
      return [];
    }
  }

  Future<void> close() async {
    if (_db != null) {
      await _db!.close();
      await LogHelper.writeLog(
        "DATABASE: Koneksi ditutup",
        source: _source,
        level: 2,
      );
    }
  }
}
