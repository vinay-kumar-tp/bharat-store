import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import 'store_profile_screen.dart';
import '../widgets/settings/cloud_sync_card.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  void _showLanguageDialog() {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(langProvider.translate('language')),
        children: langProvider.languageNames.entries.map((entry) {
          return SimpleDialogOption(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Text(entry.value, style: const TextStyle(fontSize: 16)),
            onPressed: () {
              langProvider.setLanguage(entry.key);
              Navigator.pop(context);
            },
          );
        }).toList(),
      ),
    );
  }

  void _showPrinterDialog() {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(lang.translate('printer_settings')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: '58mm',
              decoration: const InputDecoration(labelText: 'Paper Size'),
              items: const [
                DropdownMenuItem(value: '58mm', child: Text('58mm Thermal')),
                DropdownMenuItem(
                    value: '80mm', child: Text('80mm Thermal (Big)')),
                DropdownMenuItem(value: 'a4', child: Text('A4 Standard')),
              ],
              onChanged: (v) {},
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Auto-Print Receipt'),
              value: true,
              onChanged: (v) {},
            ),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: () {}, child: const Text('Test Print')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final lang = Provider.of<LanguageProvider>(context);

    // Get current language name
    final currentLangName =
        lang.languageNames[lang.currentLanguage] ?? 'English';

    return Scaffold(
      appBar: AppBar(title: Text(lang.translate('settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('Appearance'),
          SwitchListTile(
            title: Text(lang.translate('dark_mode')),
            subtitle: const Text('Enable dark theme'),
            value: themeProvider.isDarkMode,
            onChanged: (val) => themeProvider.toggleTheme(val),
            secondary: Icon(
              themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
            ),
          ),
          const Divider(),
          _buildSectionHeader('Store & POS'),
          ListTile(
            leading: const Icon(Icons.store),
            title: Text(lang.translate('store_profile')),
            subtitle: const Text('Manage branding & details'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const StoreProfileScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(lang.translate('language')),
            subtitle: Text(currentLangName),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _showLanguageDialog,
          ),
          ListTile(
            leading: const Icon(Icons.print),
            title: Text(lang.translate('printer_settings')),
            subtitle: const Text('Configure thermal printer'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _showPrinterDialog,
          ),
          const Divider(),
          _buildSectionHeader('Cloud Sync'), // NEW Section Title
          const CloudSyncCard(), // NEW Widget
          const Divider(),
          _buildSectionHeader('About'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(lang.translate('app_version')),
            subtitle: const Text('Bharat Store v1.0.0'),
          )
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
        ),
      ),
    );
  }
}
