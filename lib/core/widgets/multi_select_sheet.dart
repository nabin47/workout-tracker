import 'package:material_ui/material_ui.dart';

/// Bottom sheet with chips to pick any number of [options].
/// Returns the new selection, or null if dismissed.
Future<Set<T>?> showMultiSelectSheet<T>({
  required BuildContext context,
  required String title,
  required List<T> options,
  required String Function(T) label,
  required Set<T> selected,
}) {
  return showModalBottomSheet<Set<T>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) =>
        _MultiSelectSheet<T>(title, options, label, {...selected}),
  );
}

class _MultiSelectSheet<T> extends StatefulWidget {
  const _MultiSelectSheet(this.title, this.options, this.label, this.initial);

  final String title;
  final List<T> options;
  final String Function(T) label;
  final Set<T> initial;

  @override
  State<_MultiSelectSheet<T>> createState() => _MultiSelectSheetState<T>();
}

class _MultiSelectSheetState<T> extends State<_MultiSelectSheet<T>> {
  late final Set<T> _selected = widget.initial;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final o in widget.options)
                  FilterChip(
                    label: Text(widget.label(o)),
                    selected: _selected.contains(o),
                    onSelected: (on) => setState(
                      () => on ? _selected.add(o) : _selected.remove(o),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton(
                  onPressed: () => setState(_selected.clear),
                  child: const Text('Clear'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () => Navigator.pop(context, _selected),
                  child: const Text('Apply'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
