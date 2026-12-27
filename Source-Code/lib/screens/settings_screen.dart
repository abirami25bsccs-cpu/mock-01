import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../state/aquapet_scope.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AquapetScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final settings = controller.settings;
          final scheme = Theme.of(context).colorScheme;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Units', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      title: const Text('Temperature'),
                      trailing: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'C', label: Text('°C')),
                          ButtonSegment(value: 'F', label: Text('°F')),
                        ],
                        selected: {settings.temperatureUnit},
                        onSelectionChanged: (sel) => controller.updateSettings(
                          settings.copyWith(temperatureUnit: sel.first),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: const Text('Volume'),
                      trailing: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'L', label: Text('L')),
                          ButtonSegment(value: 'gal', label: Text('gal')),
                        ],
                        selected: {settings.volumeUnit},
                        onSelectionChanged: (sel) => controller.updateSettings(
                          settings.copyWith(volumeUnit: sel.first),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text('Appearance',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'system', label: Text('System')),
                      ButtonSegment(value: 'light', label: Text('Light')),
                      ButtonSegment(value: 'dark', label: Text('Dark')),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (sel) => controller.updateSettings(
                      settings.copyWith(themeMode: sel.first),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text('Backup & data',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.download_outlined),
                      title: const Text('Export JSON backup'),
                      subtitle: const Text('Copy all local data as JSON'),
                      onTap: () => _showExportDialog(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.upload_outlined),
                      title: const Text('Import JSON backup'),
                      subtitle: const Text('Restore from exported JSON'),
                      onTap: () => _showImportDialog(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.science_outlined),
                      title: const Text('Load sample tank'),
                      subtitle: const Text(
                          'Adds a 100 L planted community tank with sample logs and fish'),
                      onTap: () async {
                        await controller.loadSampleTank();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Sample tank loaded.'),
                            ),
                          );
                        }
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.delete_forever_outlined,
                          color: scheme.error),
                      title: Text('Reset all data',
                          style: TextStyle(color: scheme.error)),
                      subtitle: const Text('Clears all tanks, logs and settings'),
                      onTap: () => _confirmReset(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Note: AquaPet stores all data locally on this device with no login or cloud sync. '
                'Manual water readings depend on test-kit accuracy, and fish compatibility results are guidance rather than a guarantee.',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showExportDialog(BuildContext context) async {
    final jsonText = AquapetScope.of(context).exportStateJson();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Export JSON backup'),
        content: SizedBox(
          width: 480,
          child: SelectableText(
            jsonText,
            style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: jsonText));
              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('JSON copied to clipboard.')),
                );
              }
            },
            child: const Text('Copy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _showImportDialog(BuildContext context) async {
    final controller = AquapetScope.of(context);
    final textController = TextEditingController();
    String? error;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: const Text('Import JSON backup'),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: textController,
                  maxLines: 8,
                  decoration: InputDecoration(
                    hintText: 'Paste exported JSON here',
                    border: const OutlineInputBorder(),
                    errorText: error,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await controller.importStateJson(textController.text.trim());
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Backup imported.')),
                    );
                  }
                } on FormatException catch (e) {
                  setState(() => error = e.message);
                } catch (_) {
                  setState(() => error = 'Invalid JSON backup.');
                }
              },
              child: const Text('Import'),
            ),
          ],
        ),
      ),
    );
    textController.dispose();
  }

  Future<void> _confirmReset(BuildContext context) async {
    final controller = AquapetScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset all data?'),
        content: const Text(
          'This removes all aquariums, water readings, schedules, logs, fish and settings from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.resetAllData();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All local data cleared.')),
        );
      }
    }
  }
}
