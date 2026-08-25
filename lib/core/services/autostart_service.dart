import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

class AutoStartService {
  static const String _prefKey = 'openpos_autostart_enabled';
  static const String _appName = 'OpenPOS';

  static Future<bool> isAutoStartEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefKey) ?? false;
  }

  static Future<bool> setAutoStartEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, enabled);

    if (Platform.isWindows) {
      try {
        final exePath = Platform.resolvedExecutable;
        if (enabled) {
          final result = await Process.run('powershell', [
            '-Command',
            "Set-ItemProperty -Path 'HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Run' -Name '$_appName' -Value '\"$exePath\"'"
          ]);
          return result.exitCode == 0;
        } else {
          final result = await Process.run('powershell', [
            '-Command',
            "Remove-ItemProperty -Path 'HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Run' -Name '$_appName' -ErrorAction SilentlyContinue"
          ]);
          return result.exitCode == 0;
        }
      } catch (e) {
        return false;
      }
    } else if (Platform.isLinux) {
      try {
        final home = Platform.environment['HOME'];
        if (home != null) {
          final autostartDir = Directory('$home/.config/autostart');
          if (!await autostartDir.exists()) {
            await autostartDir.create(recursive: true);
          }
          final desktopFile = File('${autostartDir.path}/openpos.desktop');
          if (enabled) {
            final exePath = Platform.resolvedExecutable;
            await desktopFile.writeAsString('''
[Desktop Entry]
Type=Application
Exec=$exePath
Hidden=false
NoDisplay=false
X-GNOME-Autostart-enabled=true
Name=OpenPOS
Comment=OpenPOS Terminal AutoStart
''');
          } else {
            if (await desktopFile.exists()) {
              await desktopFile.delete();
            }
          }
        }
        return true;
      } catch (e) {
        return false;
      }
    }
    return true;
  }
}
