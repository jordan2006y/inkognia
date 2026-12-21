import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class LocalStorageService {
  static Database? _db;
  static const _secureStorage = FlutterSecureStorage();
  static const _pinKey = 'parent_pin_hash';

  static Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    _db = await openDatabase(
      join(dbPath, 'inkognia_offline.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE telemetry_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            timestamp TEXT,
            context_state TEXT,
            difficulty INTEGER,
            inference_us INTEGER,
            is_correct INTEGER,
            synced INTEGER DEFAULT 0
          )
        ''');
      },
    );
    return _db!;
  }

  static String _hashPin(String pin) =>
      sha256.convert(utf8.encode(pin)).toString();

  static Future<void> ensureDefaultPin() async {
    final existing = await _secureStorage.read(key: _pinKey);
    if (existing == null) {
      await _secureStorage.write(key: _pinKey, value: _hashPin('1234'));
    }
  }

  static Future<bool> verifyParentPin(String inputPin) async {
    await ensureDefaultPin();
    final storedHash = await _secureStorage.read(key: _pinKey);
    return storedHash == _hashPin(inputPin);
  }

  static Future<void> logEvent({
    required String contextState,
    required int difficulty,
    required int inferenceUs,
    required bool isCorrect,
  }) async {
    final db = await database;
    await db.insert('telemetry_logs', {
      'timestamp': DateTime.now().toIso8601String(),
      'context_state': contextState,
      'difficulty': difficulty,
      'inference_us': inferenceUs,
      'is_correct': isCorrect ? 1 : 0,
      'synced': 0,
    });
    await trySyncPending();
  }

  static Future<int> trySyncPending() async {
    final conn = await Connectivity().checkConnectivity();
    final hasNet = conn.any((c) => c != ConnectivityResult.none);
    if (!hasNet) return 0;

    final db = await database;
    return await db.update('telemetry_logs', {'synced': 1}, where: 'synced = 0');
  }

  static  getLogs() async {
    final db = await database;
    return await db.query('telemetry_logs', orderBy: 'id DESC', limit: 20);
  }
}