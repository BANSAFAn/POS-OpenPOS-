import 'package:sqflite/sqflite.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/app_database.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  final AppDatabase _dbProvider = AppDatabase.instance;

  @override
  Future<AppSettings> getSettings() async {
    final db = await _dbProvider.database;
    final maps = await db.query('settings', where: 'id = 1', limit: 1);
    if (maps.isNotEmpty) {
      return AppSettings.fromMap(maps.first);
    }
    return const AppSettings();
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    final db = await _dbProvider.database;
    final map = settings.toMap();
    map['id'] = 1;
    await db.insert('settings', map, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
