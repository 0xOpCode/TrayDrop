import 'package:flutter/material.dart';
import 'package:traydrop/theme/app_theme.dart';

typedef CreateFolderCallback = Future<void> Function({
  required String name,
  required String colorHex,
  required String iconName,
});

class CreateFolderSheet extends StatefulWidget {
  const CreateFolderSheet({
    super.key,
    required this.onCreate,
  });

  final CreateFolderCallback onCreate;

  @override
  State<CreateFolderSheet> createState() => _CreateFolderSheetState();
}

class _CreateFolderSheetState extends State<CreateFolderSheet> {
  final TextEditingController _controller = TextEditingController();
  String _selectedColorHex = '#C97349';
  bool _submitting = false;

  static const List<String> _swatches = <String>[
    '#C97349',
    '#2E7D5B',
    '#232B35',
    '#B57A2E',
    '#6B5B95',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final String name = _controller.text.trim();
    if (name.isEmpty || _submitting) {
      return;
    }
    setState(() => _submitting = true);
    await widget.onCreate(
      name: name,
      colorHex: _selectedColorHex,
      iconName: 'folder',
    );
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color surface =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final Color ink = isDark ? AppColors.darkInk : AppColors.lightInk;
    final Color accent = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final Color outline =
        isDark ? AppColors.darkOutline : AppColors.lightOutline;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        color: surface,
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'New subject',
              style: AppTypography.cardTitle(ink).copyWith(fontSize: 22),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) async {
                await _submit();
              },
              decoration: InputDecoration(
                hintText: 'Subject or folder name',
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: accent, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                for (final String hex in _swatches) ...<Widget>[
                  GestureDetector(
                    onTap: () => setState(() => _selectedColorHex = hex),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: _parseHex(hex),
                        shape: BoxShape.circle,
                        border: _selectedColorHex == hex
                            ? Border.all(color: ink, width: 2)
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ink,
                      side: BorderSide(color: outline),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _submitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: surface,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _submitting ? null : _submit,
                    child: const Text('Create folder'),
                  ),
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
    return Color(int.parse('FF$cleaned', radix: 16));
  }
}
