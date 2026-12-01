import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:traydrop/core/result.dart';
import 'package:traydrop/features/home/application/home_controller.dart';
import 'package:traydrop/features/home/domain/home_models.dart';
import 'package:traydrop/theme/app_theme.dart';

/// Bottom sheet for creating a new TrayDrop folder with name and color swatch.
class CreateFolderSheet extends ConsumerStatefulWidget {
  const CreateFolderSheet({super.key});

  @override
  ConsumerState<CreateFolderSheet> createState() => _CreateFolderSheetState();
}

class _CreateFolderSheetState extends ConsumerState<CreateFolderSheet> {
  static const List<String> _colorSwatches = <String>[
    '#2563EB',
    '#0D9488',
    '#D97706',
    '#DC2626',
    '#7C3AED',
    '#059669',
  ];

  final TextEditingController _nameController = TextEditingController();
  String _selectedColorHex = _colorSwatches.first;
  String? _errorMessage;
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final String trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _errorMessage = 'Enter a folder name.';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    final Result<FolderSummary, AppFailure> result =
        await ref.read(homeControllerProvider.notifier).createFolder(
              name: trimmed,
              colorHex: _selectedColorHex,
            );

    if (!mounted) {
      return;
    }

    switch (result) {
      case Ok<FolderSummary, AppFailure>():
        Navigator.of(context).pop();
      case Err<FolderSummary, AppFailure>(:final AppFailure failure):
        setState(() {
          _submitting = false;
          _errorMessage = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppSpacingTokens spacing = AppSpacingTokens.of(context);
    final EdgeInsets viewInsets = MediaQuery.of(context).viewInsets;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          spacing.lg,
          spacing.lg,
          spacing.lg,
          spacing.lg + viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'New folder',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: spacing.md),
            TextField(
              controller: _nameController,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) async {
                await _submit();
              },
              decoration: const InputDecoration(
                labelText: 'Folder name',
                hintText: 'e.g. Receipts, Travel, Notes',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: spacing.md),
            Text(
              'Accent color',
              style: theme.textTheme.labelLarge,
            ),
            SizedBox(height: spacing.sm),
            Wrap(
              spacing: spacing.sm,
              children: _colorSwatches.map((String hex) {
                final bool selected = hex == _selectedColorHex;
                final Color swatchColor = _parseHex(hex);
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedColorHex = hex;
                    });
                  },
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: swatchColor,
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(
                              color: theme.colorScheme.onSurface,
                              width: 2.5,
                            )
                          : null,
                    ),
                    child: selected
                        ? const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 18,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
            if (_errorMessage != null) ...<Widget>[
              SizedBox(height: spacing.md),
              Text(
                _errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            SizedBox(height: spacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                TextButton(
                  onPressed: _submitting
                      ? null
                      : () {
                          Navigator.of(context).pop();
                        },
                  child: const Text('Cancel'),
                ),
                SizedBox(width: spacing.sm),
                FilledButton(
                  onPressed: _submitting
                      ? null
                      : () async {
                          await _submit();
                        },
                  child: Text(_submitting ? 'Creating...' : 'Create folder'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _parseHex(String hex) {
    final String cleaned = hex.replaceFirst('#', '');
    final int value = int.tryParse('FF$cleaned', radix: 16) ?? 0xFF2563EB;
    return Color(value);
  }
}
