import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/i18n.dart';
import '../../../core/services/autostart_service.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_logs_dialog.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late TextEditingController _storeNameController;
  late TextEditingController _storeAddressController;
  late TextEditingController _taxIdController;
  late TextEditingController _taxRateController;
  late TextEditingController _receiptFooterController;
  late TextEditingController _printerAddressController;
  bool _isAutoStartEnabled = false;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    _storeNameController = TextEditingController(text: settings.storeName);
    _storeAddressController = TextEditingController(text: settings.storeAddress);
    _taxIdController = TextEditingController(text: settings.taxId);
    _taxRateController = TextEditingController(text: settings.taxRate.toString());
    _receiptFooterController = TextEditingController(text: settings.receiptFooter);
    _printerAddressController = TextEditingController(text: settings.printerAddress);
    _loadAutoStartStatus();
  }

  Future<void> _loadAutoStartStatus() async {
    final enabled = await AutoStartService.isAutoStartEnabled();
    if (mounted) setState(() => _isAutoStartEnabled = enabled);
  }

  Future<void> _toggleAutoStart(bool value) async {
    setState(() => _isAutoStartEnabled = value);
    final success = await AutoStartService.setAutoStartEnabled(value);
    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(value
              ? 'Автозапуск при старті системи увімкнено!'
              : 'Автозапуск вимкнено.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _storeNameController.dispose();
    _storeAddressController.dispose();
    _taxIdController.dispose();
    _taxRateController.dispose();
    _receiptFooterController.dispose();
    _printerAddressController.dispose();
    super.dispose();
  }

  Future<void> _updateLocale(String newLocale) async {
    final current = ref.read(settingsProvider);
    final updated = current.copyWith(locale: newLocale);
    await ref.read(settingsProvider.notifier).updateSettings(updated);
  }

  Future<void> _updateCurrency(String newCurrency) async {
    final current = ref.read(settingsProvider);
    final updated = current.copyWith(currencySymbol: newCurrency);
    await ref.read(settingsProvider.notifier).updateSettings(updated);
  }

  Future<void> _saveAllSettings() async {
    final current = ref.read(settingsProvider);
    final updated = current.copyWith(
      storeName: _storeNameController.text.trim(),
      storeAddress: _storeAddressController.text.trim(),
      taxId: _taxIdController.text.trim(),
      taxRate: double.tryParse(_taxRateController.text.trim()) ?? 20.0,
      receiptFooter: _receiptFooterController.text.trim(),
      printerAddress: _printerAddressController.text.trim(),
    );

    await ref.read(settingsProvider.notifier).updateSettings(updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Налаштування успішно збережено!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final locale = settings.locale;

    return Scaffold(
      appBar: AppBar(
        title: Text(I18n.tr('settings', locale)),
        actions: [
          FilledButton.icon(
            onPressed: _saveAllSettings,
            icon: const Icon(Icons.save),
            label: Text(I18n.tr('saveChanges', locale)),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          // PCI DSS Banner
          Card(
            color: Colors.blue.shade50,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.blue.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  const Icon(Icons.security, color: Colors.blue, size: 36),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          I18n.tr('pciDssTitle', locale),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blue),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          I18n.tr('pciDssDesc', locale),
                          style: TextStyle(color: Colors.blue.shade900, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Section 1: Store & Fiscal
          Text(I18n.tr('storeDetails', locale), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  TextField(
                    controller: _storeNameController,
                    decoration: InputDecoration(
                      labelText: I18n.tr('storeName', locale),
                      prefixIcon: const Icon(Icons.store),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _storeAddressController,
                    decoration: InputDecoration(
                      labelText: I18n.tr('storeAddress', locale),
                      prefixIcon: const Icon(Icons.location_on),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _taxIdController,
                          decoration: InputDecoration(
                            labelText: I18n.tr('taxId', locale),
                            prefixIcon: const Icon(Icons.badge),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _taxRateController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: I18n.tr('taxRate', locale),
                            prefixIcon: const Icon(Icons.percent),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Section 2: Regional & Language
          Text(I18n.tr('regionalParams', locale), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    key: ValueKey(settings.locale),
                    initialValue: settings.locale,
                    decoration: InputDecoration(
                      labelText: I18n.tr('posLanguage', locale),
                      prefixIcon: const Icon(Icons.language),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'uk', child: Text('🇺🇦 Українська (Ukrainian)')),
                      DropdownMenuItem(value: 'en', child: Text('🇬🇧 English (English)')),
                      DropdownMenuItem(value: 'de', child: Text('🇩🇪 Deutsch (German)')),
                      DropdownMenuItem(value: 'pl', child: Text('🇵🇱 Polski (Polish)')),
                      DropdownMenuItem(value: 'be', child: Text('🇧🇾 Беларуская (Belarusian)')),
                      DropdownMenuItem(value: 'kk', child: Text('🇰🇿 Қазақша (Kazakh)')),
                      DropdownMenuItem(value: 'fr', child: Text('🇫🇷 Français (French)')),
                    ],
                    onChanged: (val) {
                      if (val != null) _updateLocale(val);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey(settings.currencySymbol),
                    initialValue: settings.currencySymbol,
                    decoration: InputDecoration(
                      labelText: I18n.tr('currencySymbol', locale),
                      prefixIcon: const Icon(Icons.monetization_on),
                    ),
                    items: const [
                      DropdownMenuItem(value: '₴', child: Text('₴ — Гривня (UAH)')),
                      DropdownMenuItem(value: r'$', child: Text(r'$ — Dollar (USD) [Auto-rate]')),
                      DropdownMenuItem(value: '€', child: Text('€ — Euro (EUR) [Auto-rate]')),
                      DropdownMenuItem(value: 'zł', child: Text('zł — Złoty (PLN) [Auto-rate]')),
                      DropdownMenuItem(value: '₸', child: Text('₸ — Теңге (KZT) [Auto-rate]')),
                      DropdownMenuItem(value: 'Br', child: Text('Br — Рубель (BYN) [Auto-rate]')),
                    ],
                    onChanged: (val) {
                      if (val != null) _updateCurrency(val);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Section 3: Hardware & Printer
          Text(I18n.tr('hardwareSection', locale), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  TextField(
                    controller: _printerAddressController,
                    decoration: InputDecoration(
                      labelText: I18n.tr('printerAddress', locale),
                      prefixIcon: const Icon(Icons.print),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _receiptFooterController,
                    decoration: InputDecoration(
                      labelText: I18n.tr('receiptFooter', locale),
                      prefixIcon: const Icon(Icons.notes),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Section 4: System, AutoStart & Diagnostics
          Text(I18n.tr('supportSection', locale), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.power_settings_new, color: Colors.orange, size: 28),
              title: Text(I18n.tr('autostartTitle', locale), style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(I18n.tr('autostartDesc', locale)),
              value: _isAutoStartEnabled,
              onChanged: _toggleAutoStart,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.history_edu, color: Colors.indigo, size: 32),
              title: Text(I18n.tr('logsTitle', locale), style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(I18n.tr('logsDesc', locale)),
              trailing: ElevatedButton.icon(
                icon: const Icon(Icons.terminal),
                label: Text(I18n.tr('openLogs', locale)),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => const AppLogsDialog(),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
