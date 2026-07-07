import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:logbook_010/features/logbook/models/log_model.dart';
import 'package:logbook_010/features/auth/models/user_model.dart';
import 'package:logbook_010/features/services/auth_service.dart';
import 'package:logbook_010/features/services/local_db_service.dart';
import 'package:logbook_010/features/services/mongo_services.dart';
import 'package:logbook_010/helpers/log_helpers.dart';
import 'package:mongo_dart/mongo_dart.dart';

class LogController {
  final ValueNotifier<List<LogModel>> allLogsNotifier =
      ValueNotifier<List<LogModel>>([]);

  final ValueNotifier<String> searchQuery = ValueNotifier<String>('');

  final ValueNotifier<List<LogModel>> filteredLogsNotifier =
      ValueNotifier<List<LogModel>>([]);

  final LocalDatabaseService _localDb = LocalDatabaseService();
  final MongoService _mongoService = MongoService();
  final AuthService _authService = AuthService();

  final String _guestLogsBox = 'guest_logs';
  final String _offlineLogsBox = 'offline_logs';

  Timer? _syncTimer;

  LogController() {
    allLogsNotifier.addListener(_applyFilter);
    searchQuery.addListener(_applyFilter);
  }

  void _applyFilter() {
    final query = searchQuery.value.toLowerCase();
    if (query.isEmpty) {
      filteredLogsNotifier.value = List.from(allLogsNotifier.value);
    } else {
      filteredLogsNotifier.value = allLogsNotifier.value
          .where((log) => log.title.toLowerCase().contains(query))
          .toList();
    }
  }

  // ===================== OFFLINE-FIRST CRUD =====================

  Future<void> addLog(String title, String desc, String category) async {
    final user = _authService.currentUser;
    final newLog = LogModel(
      id: ObjectId(),
      userId: user?.id ?? ObjectId(),
      title: title,
      category: category,
      description: desc,
      date: DateTime.now().toString(),
      isSynced: false, // Mulai sebagai belum tersinkronisasi
    );

    try {
      if (_authService.isGuest) {
        // Guest: simpan ke guest_logs
        await _localDb.insert(
          _guestLogsBox,
          newLog.id.$oid,
          _mapObjectIdToStringFields(newLog.toMap()),
        );
      } else {
        // User: simpan ke offline_logs dulu (offline-first)
        await _localDb.insert(
          _offlineLogsBox,
          newLog.id.$oid,
          _mapObjectIdToStringFields(newLog.toMap()),
        );

        // Coba push ke cloud
        try {
          final cloudData = _toCloudMap(newLog.toMap());
          await _mongoService.insert('logs', cloudData);
          // Sukses -> update isSynced jadi true
          final syncedMap = _mapObjectIdToStringFields(newLog.toMap());
          syncedMap['isSynced'] = true;
          await _localDb.update(_offlineLogsBox, newLog.id.$oid, syncedMap);
          // Ganti log di memory jadi synced
          final idx = allLogsNotifier.value.indexWhere(
            (l) => l.id == newLog.id,
          );
          if (idx >= 0) {
            final logs = List<LogModel>.from(allLogsNotifier.value);
            logs[idx] = LogModel(
              id: newLog.id,
              userId: newLog.userId,
              title: newLog.title,
              category: newLog.category,
              description: newLog.description,
              date: newLog.date,
              teamIDs: newLog.teamIDs,
              isSynced: true,
            );
            allLogsNotifier.value = logs;
            return; // sudah ter-update di bawah
          }
        } catch (_) {
          // Gagal push ke cloud - tetap lokal dengan isSynced: false
          await LogHelper.writeLog(
            "SYNC: Gagal push ke cloud saat addLog, akan di-sync nanti",
            source: "log_controller.dart",
          );
        }
      }

      final currentLogs = List<LogModel>.from(allLogsNotifier.value);
      currentLogs.add(newLog);
      allLogsNotifier.value = currentLogs;
    } catch (e) {
      await LogHelper.writeLog("ERROR: Gagal tambah data - $e", level: 1);
    }
  }

  Future<void> updateLog(
    int index,
    String newTitle,
    String newDesc,
    String dialogCategory,
  ) async {
    final currentLogs = List<LogModel>.from(allLogsNotifier.value);
    final oldLog = currentLogs[index];

    final updatedLog = LogModel(
      id: oldLog.id,
      userId: oldLog.userId,
      title: newTitle,
      description: newDesc,
      category: dialogCategory,
      date: DateTime.now().toString(),
      teamIDs: oldLog.teamIDs,
      isSynced: false, // Mulai sebagai belum tersinkronisasi
    );

    try {
      if (_authService.isGuest) {
        await _localDb.update(
          _guestLogsBox,
          oldLog.id.$oid,
          _mapObjectIdToStringFields(updatedLog.toMap()),
        );
      } else {
        // Simpan lokal dulu
        await _localDb.update(
          _offlineLogsBox,
          oldLog.id.$oid,
          _mapObjectIdToStringFields(updatedLog.toMap()),
        );

        // Coba push ke cloud
        try {
          final cloudData = _toCloudMap(updatedLog.toMap());
          await _mongoService.update('logs', oldLog.id, cloudData);
          // Sukses -> update isSynced jadi true
          final syncedMap = _mapObjectIdToStringFields(updatedLog.toMap());
          syncedMap['isSynced'] = true;
          await _localDb.update(_offlineLogsBox, oldLog.id.$oid, syncedMap);
          currentLogs[index] = LogModel(
            id: updatedLog.id,
            userId: updatedLog.userId,
            title: updatedLog.title,
            category: updatedLog.category,
            description: updatedLog.description,
            date: updatedLog.date,
            teamIDs: updatedLog.teamIDs,
            isSynced: true,
          );
          allLogsNotifier.value = currentLogs;
          return;
        } catch (_) {
          await LogHelper.writeLog(
            "SYNC: Gagal push update ke cloud, akan di-sync nanti",
            source: "log_controller.dart",
          );
        }
      }

      currentLogs[index] = updatedLog;
      allLogsNotifier.value = currentLogs;
    } catch (e) {
      await LogHelper.writeLog(
        "ERROR: Gagal update - $e",
        source: "log_controller.dart",
        level: 1,
      );
    }
  }

  Future<void> removeLog(int index) async {
    final currentLogs = List<LogModel>.from(allLogsNotifier.value);
    final targetLog = currentLogs[index];

    try {
      if (_authService.isGuest) {
        await _localDb.delete(_guestLogsBox, targetLog.id.$oid);
      } else {
        // Hapus lokal dulu
        await _localDb.delete(_offlineLogsBox, targetLog.id.$oid);
        // Coba hapus dari cloud
        try {
          await _mongoService.delete('logs', targetLog.id);
        } catch (_) {
          await LogHelper.writeLog(
            "SYNC: Gagal hapus dari cloud, data sudah dihapus lokal",
            source: "log_controller.dart",
          );
        }
      }

      currentLogs.removeAt(index);
      allLogsNotifier.value = currentLogs;
    } catch (e) {
      await LogHelper.writeLog(
        "ERROR: Gagal hapus - $e",
        source: "log_controller.dart",
        level: 1,
      );
    }
  }

  int originalIndexOf(LogModel log) {
    return allLogsNotifier.value.indexOf(log);
  }

  // ===================== INIT & SYNC =====================

  /// Sinkronisasi awal (Guest => Cloud) sebelum fetch
  Future<void> _syncGuestLogsToCloud() async {
    if (_authService.isGuest) return;

    final guestLogs = await _localDb.fetchAll(_guestLogsBox);
    if (guestLogs.isEmpty) return;

    await LogHelper.writeLog(
      "SYNC: Ditemukan ${guestLogs.length} catatan guest. Mensinkronkan ke cloud...",
      source: "log_controller.dart",
    );

    for (var logData in guestLogs) {
      try {
        logData['userId'] = _authService.currentUser!.id.$oid;
        final cloudSafeData = _mapStringFieldsToObjectId(logData);
        cloudSafeData.remove('isSynced'); // Jangan kirim isSynced ke cloud
        await _mongoService.insert('logs', cloudSafeData);
      } catch (e) {
        await LogHelper.writeLog(
          "SYNC ERROR: Gagal sinkron guest log ke cloud - $e",
          source: "log_controller.dart",
          level: 1,
        );
      }
    }

    await _localDb.clearBox(_guestLogsBox);
  }

  Future<void> initApp() async {
    await LogHelper.writeLog(
      "UI: Inisialisasi Log Controller...",
      source: "log_controller.dart",
    );

    try {
      if (_authService.isGuest) {
        final list = await _localDb.fetchAll(_guestLogsBox);
        allLogsNotifier.value = list
            .map((json) => LogModel.fromMap(json))
            .toList();
      } else {
        // Mode Authenticated
        await _syncGuestLogsToCloud();

        try {
          // Ambil dari Cloud
          final cloudLogs = await _mongoService.fetch(
            'logs',
            where.raw({
              '\$or': [
                {'userId': _authService.currentUser!.id},
                {'teamIDs': _authService.currentUser!.id},
              ],
            }),
          );

          // Rebuild cache lokal: simpan data cloud (isSynced=true)
          // tapi jangan hapus data lokal yang belum tersinkronisasi
          final localLogs = await _localDb.fetchAll(_offlineLogsBox);

          // Kumpulkan log lokal yang belum tersinkronisasi
          final unsyncedLocal = localLogs
              .where((l) => l['isSynced'] == false)
              .toList();

          // Clear dan rebuild dari cloud
          await _localDb.clearBox(_offlineLogsBox);
          for (var logData in cloudLogs) {
            final idStr = (logData['_id'] as ObjectId).$oid;
            final localData = _mapObjectIdToStringFields(logData);
            localData['isSynced'] = true;
            await _localDb.insert(_offlineLogsBox, idStr, localData);
          }

          // Kembalikan data yang belum tersinkronisasi
          for (var unsyncedLog in unsyncedLocal) {
            final idStr = unsyncedLog['_id'].toString();
            // Hanya jika belum ada di cloud (cegah duplikat)
            final existsInCloud = cloudLogs.any(
              (c) => (c['_id'] as ObjectId).$oid == idStr,
            );
            if (!existsInCloud) {
              await _localDb.insert(_offlineLogsBox, idStr, unsyncedLog);
            }
          }

          // Rebuild UI: gabungkan cloud (synced) + unsynced lokal
          final allLocalData = await _localDb.fetchAll(_offlineLogsBox);
          allLogsNotifier.value = _filterForCurrentUser(
            allLocalData.map((json) => LogModel.fromMap(json)).toList(),
          );
        } catch (e) {
          // Fallback offline
          await LogHelper.writeLog(
            "UI: Gagal terkoneksi database. Membaca dari cache offline.",
            source: "log_controller.dart",
            level: 1,
          );
          final list = await _localDb.fetchAll(_offlineLogsBox);
          allLogsNotifier.value = _filterForCurrentUser(
            list.map((json) => LogModel.fromMap(json)).toList(),
          );
        }
      }

      // Mulai background sync
      _startBackgroundSync();
    } catch (e) {
      await LogHelper.writeLog(
        "UI ERROR: Gagal initApp - $e",
        source: "log_controller.dart",
        level: 1,
      );
    }
  }

  /// Filter logs agar hanya menampilkan milik user saat ini atau yang dia kolaborasi
  List<LogModel> _filterForCurrentUser(List<LogModel> logs) {
    final user = _authService.currentUser;
    if (user == null) return logs;
    return logs.where((log) {
      return log.userId == user.id ||
          log.teamIDs.any((tid) => tid.$oid == user.id.$oid);
    }).toList();
  }

  // ===================== BACKGROUND SYNC =====================

  void _startBackgroundSync() {
    _syncTimer?.cancel();
    if (_authService.isGuest) return; // Tidak perlu sync untuk guest

    _syncTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      await _runBackgroundSync();
    });
  }

  Future<void> _runBackgroundSync() async {
    if (_authService.isGuest || _authService.currentUser == null) return;

    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult.contains(ConnectivityResult.none)) return;

      // 1. Upload log yang belum tersinkronisasi
      final localLogs = await _localDb.fetchAll(_offlineLogsBox);
      final unsyncedLogs = localLogs
          .where((l) => l['isSynced'] == false)
          .toList();

      for (var logData in unsyncedLogs) {
        try {
          final idStr = logData['_id'].toString();
          final cloudData = _mapStringFieldsToObjectId(
            Map<String, dynamic>.from(logData),
          );
          cloudData.remove('isSynced');

          // Cek apakah sudah ada di cloud (update) atau belum (insert)
          final existing = await _mongoService.fetch(
            'logs',
            where.eq('_id', ObjectId.parse(idStr)),
          );

          if (existing.isEmpty) {
            await _mongoService.insert('logs', cloudData);
          } else {
            await _mongoService.update(
              'logs',
              ObjectId.parse(idStr),
              cloudData,
            );
          }

          // Tandai sebagai tersinkronisasi
          logData['isSynced'] = true;
          await _localDb.update(_offlineLogsBox, idStr, logData);
        } catch (e) {
          await LogHelper.writeLog(
            "BG SYNC: Gagal upload log - $e",
            source: "log_controller.dart",
          );
        }
      }

      // 2. Fetch data terbaru dari cloud
      final cloudLogs = await _mongoService.fetch(
        'logs',
        where.raw({
          '\$or': [
            {'userId': _authService.currentUser!.id},
            {'teamIDs': _authService.currentUser!.id},
          ],
        }),
      );

      // 3. Rebuild lokal dari cloud + preserve unsynced
      final currentLocalLogs = await _localDb.fetchAll(_offlineLogsBox);
      final stillUnsynced = currentLocalLogs
          .where((l) => l['isSynced'] == false)
          .toList();

      await _localDb.clearBox(_offlineLogsBox);
      for (var logData in cloudLogs) {
        final idStr = (logData['_id'] as ObjectId).$oid;
        final localData = _mapObjectIdToStringFields(logData);
        localData['isSynced'] = true;
        await _localDb.insert(_offlineLogsBox, idStr, localData);
      }

      for (var unsyncedLog in stillUnsynced) {
        final idStr = unsyncedLog['_id'].toString();
        final existsInCloud = cloudLogs.any(
          (c) => (c['_id'] as ObjectId).$oid == idStr,
        );
        if (!existsInCloud) {
          await _localDb.insert(_offlineLogsBox, idStr, unsyncedLog);
        }
      }

      // 4. Update UI
      final allData = await _localDb.fetchAll(_offlineLogsBox);
      allLogsNotifier.value = _filterForCurrentUser(
        allData.map((json) => LogModel.fromMap(json)).toList(),
      );
    } catch (e) {
      // Abaikan error jaringan saat background sync
    }
  }

  // ===================== HELPERS =====================

  /// Menghapus isSynced dari map sebelum kirim ke cloud
  Map<String, dynamic> _toCloudMap(Map<String, dynamic> original) {
    final map = Map<String, dynamic>.from(original);
    map.remove('isSynced');
    return map;
  }

  Map<String, dynamic> _mapObjectIdToStringFields(
    Map<String, dynamic> original,
  ) {
    final newMap = Map<String, dynamic>.from(original);
    if (newMap['_id'] is ObjectId) {
      newMap['_id'] = (original['_id'] as ObjectId).$oid;
    }
    if (newMap['userId'] is ObjectId) {
      newMap['userId'] = (original['userId'] as ObjectId).$oid;
    }
    if (newMap['teamIDs'] is List) {
      newMap['teamIDs'] = (original['teamIDs'] as List)
          .map((e) => (e is ObjectId) ? e.$oid : e.toString())
          .toList();
    }
    return newMap;
  }

  Map<String, dynamic> _mapStringFieldsToObjectId(
    Map<String, dynamic> original,
  ) {
    final newMap = Map<String, dynamic>.from(original);
    if (newMap['_id'] is String) {
      newMap['_id'] = ObjectId.parse(newMap['_id']);
    }
    if (newMap['userId'] is String) {
      newMap['userId'] = ObjectId.parse(newMap['userId']);
    }
    if (newMap['teamIDs'] is List) {
      newMap['teamIDs'] = (original['teamIDs'] as List)
          .map((e) => ObjectId.parse(e.toString()))
          .toList();
    }
    return newMap;
  }

  void dispose() {
    _syncTimer?.cancel();
    allLogsNotifier.removeListener(_applyFilter);
    searchQuery.removeListener(_applyFilter);
  }
}
