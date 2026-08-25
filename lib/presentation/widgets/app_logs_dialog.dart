import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import '../../data/datasources/app_database.dart';

class AppLogsDialog extends StatefulWidget {
  const AppLogsDialog({super.key});

  @override
  State<AppLogsDialog> createState() => _AppLogsDialogState();
}

class _AppLogsDialogState extends State<AppLogsDialog> {
  List<Map<String, dynamic>> _logs = [];
  String _selectedTag = 'ALL';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    setState(() => _isLoading = true);
    final logs = await AppDatabase.instance.getRecentLogs(limit: 150);
    setState(() {
      _logs = logs;
      _isLoading = false;
    });
  }

  Future<void> _copyLogsToClipboard() async {
    final buffer = StringBuffer();
    for (final l in _filteredLogs) {
      buffer.writeln('[${l['created_at']}] [${l['level']}] [${l['tag']}]: ${l['message']}');
      if (l['stack_trace'] != null && (l['stack_trace'] as String).isNotEmpty) {
        buffer.writeln(l['stack_trace']);
      }
    }

    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Всі записи журналу скопійовано в буфер!')),
      );
    }
  }

  Future<void> _saveLogFile() async {
    final buffer = StringBuffer();
    for (final l in _filteredLogs) {
      buffer.writeln('[${l['created_at']}] [${l['level']}] [${l['tag']}]: ${l['message']}');
      if (l['stack_trace'] != null && (l['stack_trace'] as String).isNotEmpty) {
        buffer.writeln(l['stack_trace']);
      }
    }

    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/OpenPOS/openpos_audit_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.log');
    await file.parent.create(recursive: true);
    await file.writeAsString(buffer.toString());

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.green.shade700,
          content: Text('Журнал дій збережено: ${file.path}'),
        ),
      );
    }
  }

  List<Map<String, dynamic>> get _filteredLogs {
    if (_selectedTag == 'ALL') return _logs;
    return _logs.where((l) => l['tag'] == _selectedTag).toList();
  }

  Color _getTagColor(String tag) {
    switch (tag) {
      case 'AUTH':
        return Colors.cyanAccent;
      case 'SALE':
        return Colors.lightGreenAccent;
      case 'REFUND':
        return Colors.orangeAccent;
      case 'CASH_OP':
        return Colors.amberAccent;
      case 'CART':
        return Colors.blueAccent;
      case 'ERROR':
        return Colors.redAccent;
      default:
        return Colors.white70;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredLogs;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 750,
        height: 560,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.history_edu, color: Colors.indigo, size: 26),
                    SizedBox(width: 10),
                    Text(
                      'Журнал дій та Аудит операцій системи (Live Audit Log)',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const Divider(),
            // Top action buttons and filter chips
            Row(
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Скопіювати'),
                  onPressed: filtered.isEmpty ? null : _copyLogsToClipboard,
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.save_alt, size: 16),
                  label: const Text('Зберегти .log'),
                  onPressed: filtered.isEmpty ? null : _saveLogFile,
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Оновити',
                  onPressed: _loadLogs,
                ),
              ],
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('Всі події'),
                    selected: _selectedTag == 'ALL',
                    onSelected: (_) => setState(() => _selectedTag = 'ALL'),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: const Text('💳 Продажі (SALE)'),
                    selected: _selectedTag == 'SALE',
                    onSelected: (_) => setState(() => _selectedTag = 'SALE'),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: const Text('🔄 Повернення (REFUND)'),
                    selected: _selectedTag == 'REFUND',
                    onSelected: (_) => setState(() => _selectedTag = 'REFUND'),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: const Text('💵 Каса (CASH_OP)'),
                    selected: _selectedTag == 'CASH_OP',
                    onSelected: (_) => setState(() => _selectedTag = 'CASH_OP'),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: const Text('🔑 Авторизація (AUTH)'),
                    selected: _selectedTag == 'AUTH',
                    onSelected: (_) => setState(() => _selectedTag = 'AUTH'),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: const Text('⚠️ Помилки (ERROR)'),
                    selected: _selectedTag == 'ERROR',
                    onSelected: (_) => setState(() => _selectedTag = 'ERROR'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E2E),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : filtered.isEmpty
                        ? const Center(
                            child: Text(
                              'Немає записів за обраним фільтром.',
                              style: TextStyle(color: Colors.grey, fontSize: 13),
                            ),
                          )
                        : ListView.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) => const Divider(color: Colors.white12, height: 8),
                            itemBuilder: (ctx, i) {
                              final l = filtered[i];
                              final tag = l['tag'] as String? ?? 'SYSTEM';
                              final tagColor = _getTagColor(tag);
                              final timeStr = l['created_at'] != null && (l['created_at'] as String).length >= 19
                                  ? (l['created_at'] as String).substring(11, 19)
                                  : '';

                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '[$timeStr] ',
                                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12, color: Colors.white54),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: tagColor.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: tagColor, width: 0.8),
                                    ),
                                    child: Text(
                                      tag,
                                      style: TextStyle(fontFamily: 'monospace', fontSize: 10, fontWeight: FontWeight.bold, color: tagColor),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: SelectableText(
                                      l['message'] ?? '',
                                      style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: tagColor),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
