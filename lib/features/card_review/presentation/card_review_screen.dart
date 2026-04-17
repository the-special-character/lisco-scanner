import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lisco_scanner/core/theme/app_colors.dart';
import 'package:lisco_scanner/features/card_review/providers/card_review_provider.dart';
import 'package:lisco_scanner/features/scan/providers/scan_provider.dart';
import 'package:lisco_scanner/features/crm/providers/crm_actions_provider.dart';
import 'package:lisco_scanner/shared/widgets/field_editor_tile.dart';
import 'package:lisco_scanner/shared/widgets/primary_button.dart';
import 'package:lisco_scanner/shared/widgets/save_type_selector.dart';

class CardReviewScreen extends ConsumerStatefulWidget {
  const CardReviewScreen({super.key});

  @override
  ConsumerState<CardReviewScreen> createState() => _CardReviewScreenState();
}

class _CardReviewScreenState extends ConsumerState<CardReviewScreen> {
  bool _ran = false;
  SaveType _saveType = SaveType.lead;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _ran) return;
      _ran = true;
      final scan = ref.read(scanProvider);
      ref.read(cardReviewProvider.notifier).setImagesAndRunOcr(
            front: scan.frontImage,
            back: scan.backImage,
            script: OcrScriptOption.latin,
            defaultCountry: 'India',
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cardReviewProvider);
    final extracted = state.extracted;

    return Scaffold(
      appBar: AppBar(title: const Text('Review')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (state.frontImage != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(state.frontImage!, height: 180, fit: BoxFit.cover),
              ),
            if (state.backImage != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(state.backImage!, height: 180, fit: BoxFit.cover),
              ),
            ],
            const SizedBox(height: 16),
            if (state.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (state.error != null)
              Text('OCR failed: ${state.error}')
            else if (extracted != null) ..._buildReview(context, extracted)
            else
              const Text('No data yet.'),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildReview(BuildContext context, extracted) {
    final scheme = Theme.of(context).colorScheme;
    final confidencePct = (extracted.overallConfidence * 100).round();

    return [
      if (extracted.overallConfidence < 0.6)
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppColors.warning.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.warning.withValues(alpha: 0.5)),
          ),
          child: Text(
            'Low confidence ($confidencePct%). Consider re-scanning before saving.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
          ),
        ),
      Row(
        children: [
          Expanded(
            child: Text(
              'Confidence: $confidencePct%',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          SaveTypeSelector(
            value: _saveType,
            onChanged: (v) => setState(() => _saveType = v),
          ),
        ],
      ),
      const SizedBox(height: 12),
      for (final f in extracted.allFields)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FieldEditorTile(
            label: f.label,
            value: (f.value ?? '').trim(),
            isLowConfidence: f.isLowConfidence,
            onEdit: () => _editField(context, label: f.label, initialValue: (f.value ?? '').trim()),
          ),
        ),
      const SizedBox(height: 8),
      PrimaryButton(
        label: 'Save to Frappe CRM',
        isLoading: _saving,
        onPressed: () => _saveToCrm(context),
      ),
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: () => ref.read(scanProvider.notifier).retakeFront(),
        child: const Text('Re-scan'),
      ),
    ];
  }

  Future<void> _saveToCrm(BuildContext context) async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final showSheet = showModalBottomSheet<String>;
    final actions = ref.read(crmActionsProvider);

    final type = _saveType == SaveType.lead ? CrmSaveType.lead : CrmSaveType.contact;
    final result = await actions.saveToCrm(type: type, forceCreate: false);

    if (!mounted) return;
    setState(() => _saving = false);

    if (result.duplicate != null) {
      final choice = await showSheet(
        context: context,
        showDragHandle: true,
        builder: (context) {
          final dup = result.duplicate!;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Duplicate Found', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text('Existing record: ${dup.name}'),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: 'Save anyway (force create)',
                    onPressed: () => Navigator.of(context).pop('force'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop('close'),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          );
        },
      );

      if (choice == 'force') {
        setState(() => _saving = true);
        final forced = await actions.saveToCrm(type: type, forceCreate: true);
        if (!mounted) return;
        setState(() => _saving = false);
        if (forced.success) {
          messenger.showSnackBar(const SnackBar(content: Text('Saved to CRM.')));
        } else {
          messenger.showSnackBar(SnackBar(content: Text(forced.error ?? 'Save failed')));
        }
      }
      return;
    }

    if (result.success) {
      messenger.showSnackBar(const SnackBar(content: Text('Saved to CRM.')));
    } else {
      messenger.showSnackBar(SnackBar(content: Text(result.error ?? 'Save failed')));
    }
  }

  Future<void> _editField(
    BuildContext context, {
    required String label,
    required String initialValue,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = TextEditingController(text: initialValue);
    final value = await showDialog<String?>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Edit $label'),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(hintText: label),
            autofocus: true,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(null), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(controller.text),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (value == null) return;
    // Persist as an override; used when generating CRM payloads.
    ref.read(cardReviewProvider.notifier).setOverride(fieldKey: label, value: value.trim());
    messenger.showSnackBar(SnackBar(content: Text('Updated: $label')));
  }
}

