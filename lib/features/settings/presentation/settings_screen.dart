import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lisco_scanner/app/router.dart';
import 'package:lisco_scanner/shared/widgets/primary_button.dart';
import 'package:lisco_scanner/features/settings/providers/settings_provider.dart';
import 'package:lisco_scanner/features/crm/providers/crm_actions_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  final _baseUrl = TextEditingController();
  final _apiKey = TextEditingController();
  final _apiSecret = TextEditingController();

  bool _revealSecret = false;

  @override
  void dispose() {
    _baseUrl.dispose();
    _apiKey.dispose();
    _apiSecret.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final actions = ref.read(crmActionsProvider);

    if (!settings.isLoading && _baseUrl.text.isEmpty) {
      _baseUrl.text = settings.baseUrl ?? '';
      _apiKey.text = settings.apiKey ?? '';
      _apiSecret.text = settings.apiSecret ?? '';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Frappe CRM connection',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _baseUrl,
                decoration: const InputDecoration(
                  labelText: 'Base URL',
                  hintText: 'https://your-frappe-site.com',
                ),
                keyboardType: TextInputType.url,
                validator: (v) {
                  final value = (v ?? '').trim();
                  if (value.isEmpty) return 'Required';
                  final uri = Uri.tryParse(value);
                  if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
                    return 'Enter a valid URL';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _apiKey,
                decoration: const InputDecoration(labelText: 'API Key'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _apiSecret,
                decoration: InputDecoration(
                  labelText: 'API Secret',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _revealSecret = !_revealSecret),
                    icon: Icon(_revealSecret ? Icons.visibility_off : Icons.visibility),
                  ),
                ),
                obscureText: !_revealSecret,
                validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Save',
                isLoading: settings.isLoading,
                onPressed: () async {
                  if (!(_formKey.currentState?.validate() ?? false)) return;
                  final go = context.go;
                  await controller.saveCredentials(
                    baseUrl: _baseUrl.text.trim(),
                    apiKey: _apiKey.text.trim(),
                    apiSecret: _apiSecret.text.trim(),
                  );
                  if (!mounted) return;
                  go(AppRoutes.scan);
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final synced = await actions.syncQueue();
                  if (!mounted) return;
                  messenger.showSnackBar(SnackBar(content: Text('Synced $synced queued item(s).')));
                },
                icon: const Icon(Icons.sync),
                label: const Text('Sync now'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

