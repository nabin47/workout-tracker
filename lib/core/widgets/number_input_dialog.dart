import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/units.dart';

/// Asks for a non-negative number (comma decimals allowed).
/// Returns the parsed value, or null if cancelled.
Future<double?> showNumberInputDialog({
  required BuildContext context,
  required String title,
  required String suffix,
  double? initial,
  double? max,
  String confirmLabel = 'Save',
}) {
  return showDialog<double>(
    context: context,
    builder: (context) => _NumberInputDialog(
      title: title,
      suffix: suffix,
      initial: initial,
      max: max,
      confirmLabel: confirmLabel,
    ),
  );
}

class _NumberInputDialog extends StatefulWidget {
  const _NumberInputDialog({
    required this.title,
    required this.suffix,
    required this.initial,
    required this.max,
    required this.confirmLabel,
  });

  final String title;
  final String suffix;
  final double? initial;
  final double? max;
  final String confirmLabel;

  @override
  State<_NumberInputDialog> createState() => _NumberInputDialogState();
}

class _NumberInputDialogState extends State<_NumberInputDialog> {
  late final _controller = TextEditingController(
    text: widget.initial == null ? '' : formatNumber(widget.initial!),
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = parseWeightInput(_controller.text);
    if (value == null) {
      setState(() => _error = 'Enter a number');
    } else if (widget.max != null && value > widget.max!) {
      setState(() => _error = 'Must be ${formatNumber(widget.max!)} or less');
    } else {
      Navigator.pop(context, value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
        ],
        decoration: InputDecoration(
          suffixText: widget.suffix,
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
