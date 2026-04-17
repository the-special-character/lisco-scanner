import 'package:flutter/material.dart';
import 'package:lisco_scanner/core/theme/app_colors.dart';

class FieldEditorTile extends StatelessWidget {
  const FieldEditorTile({
    super.key,
    required this.label,
    required this.value,
    required this.onEdit,
    required this.isLowConfidence,
  });

  final String label;
  final String value;
  final VoidCallback onEdit;
  final bool isLowConfidence;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onEdit,
      child: Ink(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isLowConfidence ? AppColors.warning.withValues(alpha: 0.8) : Colors.transparent,
            width: 1.2,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    value.isEmpty ? '—' : value,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(Icons.edit, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

