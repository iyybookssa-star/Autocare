/// Shared modal dialogs for confirmation prompts and integer input.
library;

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';

/// Displays a yes/cancel confirmation dialog with [message].
///
/// Returns `true` if the user confirms, or `false` if cancelled or dismissed.
Future<bool> confirm(BuildContext context, String message) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(tr(context, 'cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(tr(context, 'yes')),
        ),
      ],
    ),
  );
  return res ?? false;
}

/// Displays a dialog prompting the user for a whole number.
///
/// Pre-fills the text field with [initial] and displays an optional [suffix]
/// unit label. Returns the parsed integer on save, or `null` if cancelled or
/// if the input cannot be parsed.
Future<int?> promptInt(
  BuildContext context, {
  required String title,
  required int initial,
  String? suffix,
}) {
  return showDialog<int>(
    context: context,
    builder: (_) =>
        _IntPromptDialog(title: title, initial: initial, suffix: suffix),
  );
}

/// Stateful dialog widget that owns and safely disposes its text controller.
class _IntPromptDialog extends StatefulWidget {
  const _IntPromptDialog({
    required this.title,
    required this.initial,
    this.suffix,
  });

  final String title;
  final int initial;
  final String? suffix;

  @override
  State<_IntPromptDialog> createState() => _IntPromptDialogState();
}

class _IntPromptDialogState extends State<_IntPromptDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: '${widget.initial}');

  @override
  void dispose() {
    // Disposing inside State.dispose ensures the dialog exit animation has
    // finished before the controller is released.
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(suffixText: widget.suffix),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, 'cancel')),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, int.tryParse(_ctrl.text.trim())),
          child: Text(tr(context, 'save')),
        ),
      ],
    );
  }
}
