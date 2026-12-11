import 'package:flutter/material.dart';

import '../data/format.dart';
import '../theme/app_theme.dart';
import 'common.dart';

enum FieldType { text, email, number, date, time, multiline, choice, file }

class Field {
  const Field(this.key, this.label, {this.type = FieldType.text, this.options = const [], this.required = false, this.initial = ''});
  final String key, label, initial;
  final FieldType type;
  final List<String> options;
  final bool required;
}

/// Shared dialog frame.
class AppDialog extends StatelessWidget {
  const AppDialog({super.key, required this.title, this.subtitle, required this.child, required this.actions});
  final String title;
  final String? subtitle;
  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 660),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  if (subtitle != null) Text(subtitle!, style: const TextStyle(color: AppColors.textMuted)),
                ]),
              ),
              IconButton(tooltip: 'Close', icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
            ]),
            const SizedBox(height: 16),
            child,
            const SizedBox(height: 18),
            Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: actions),
          ]),
        ),
      ),
    );
  }
}

Future<void> confirmDialog(BuildContext context, {required String title, required String message, required String confirmLabel, required VoidCallback onConfirm, bool danger = false}) {
  return showDialog<void>(
    context: context,
    builder: (c) => AppDialog(
      title: title,
      child: Text(message),
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: const Color(0xFFB93434)) : null,
          onPressed: () {
            Navigator.pop(c);
            onConfirm();
          },
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
}

class DetailGrid extends StatelessWidget {
  const DetailGrid(this.items, {super.key});
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final width = box.maxWidth >= 440 ? (box.maxWidth - 12) / 2 : box.maxWidth;
      return Wrap(spacing: 12, runSpacing: 12, children: [
        for (final (k, v) in items)
          Container(
            width: width,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(8)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(k, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
          ),
      ]);
    });
  }
}

Future<void> detailDialog(BuildContext context, String title, String subtitle, List<(String, String)> items, {List<Widget> Function(BuildContext)? actions}) {
  return showDialog<void>(
    context: context,
    builder: (c) => AppDialog(
      title: title,
      subtitle: subtitle,
      child: DetailGrid(items),
      actions: actions?.call(c) ?? [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Close'))],
    ),
  );
}

/// Add / edit form. [validate] returns an error message or null.
/// [preview] renders live content below the fields.
Future<void> formDialog(
  BuildContext context, {
  required String title,
  String? subtitle,
  required List<Field> fields,
  String submitLabel = 'Save',
  String? Function(Map<String, String> values)? validate,
  Widget Function(Map<String, String> values)? preview,
  required void Function(Map<String, String> values) onSubmit,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _FormDialog(title, subtitle, fields, submitLabel, validate, preview, onSubmit),
  );
}

class _FormDialog extends StatefulWidget {
  const _FormDialog(this.title, this.subtitle, this.fields, this.submitLabel, this.validate, this.preview, this.onSubmit);
  final String title, submitLabel;
  final String? subtitle;
  final List<Field> fields;
  final String? Function(Map<String, String>)? validate;
  final Widget Function(Map<String, String>)? preview;
  final void Function(Map<String, String>) onSubmit;

  @override
  State<_FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<_FormDialog> {
  late final Map<String, TextEditingController> _controllers = {
    for (final f in widget.fields) f.key: TextEditingController(text: f.initial),
  };
  String? _error;

  Map<String, String> get _values => {for (final e in _controllers.entries) e.key: e.value.text.trim()};

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final values = _values;
    final missing = [for (final f in widget.fields) if (f.required && values[f.key]!.isEmpty) f.label];
    final error = missing.isNotEmpty ? 'Please complete: ${missing.join(', ')}' : widget.validate?.call(values);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context);
    widget.onSubmit(values);
  }

  Future<void> _pickDate(TextEditingController c) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(c.text) ?? DateTime(2026, 11, 26),
      firstDate: DateTime(1950),
      lastDate: DateTime(2040),
    );
    if (picked != null && mounted) setState(() => c.text = isoDate(picked));
  }

  Future<void> _pickTime(TextEditingController c) async {
    final parts = c.text.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.tryParse(parts.first) ?? 9, minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0),
    );
    if (picked != null && mounted) {
      setState(() => c.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
    }
  }

  Widget _field(Field f) {
    final c = _controllers[f.key]!;
    final label = f.required ? '${f.label} *' : f.label;
    switch (f.type) {
      case FieldType.choice:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final o in f.options)
              ChoiceChip(label: Text(o), selected: c.text == o, onSelected: (_) => setState(() => c.text = o)),
          ]),
        ]);
      case FieldType.file:
        // Connect a file picker package here to select real files.
        return OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 72)),
          onPressed: () => toast('File picking is not connected yet'),
          icon: const Icon(Icons.upload_file),
          label: Text(f.label),
        );
      default:
        final isDate = f.type == FieldType.date;
        final isTime = f.type == FieldType.time;
        return TextField(
          controller: c,
          readOnly: isDate || isTime,
          onTap: isDate ? () => _pickDate(c) : (isTime ? () => _pickTime(c) : null),
          onChanged: (_) => setState(() => _error = null),
          maxLines: f.type == FieldType.multiline ? 3 : 1,
          keyboardType: switch (f.type) {
            FieldType.email => TextInputType.emailAddress,
            FieldType.number => TextInputType.number,
            FieldType.multiline => TextInputType.multiline,
            _ => TextInputType.text,
          },
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: isDate ? const Icon(Icons.calendar_today, size: 18) : (isTime ? const Icon(Icons.schedule, size: 18) : null),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: widget.title,
      subtitle: widget.subtitle,
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: Text(widget.submitLabel)),
      ],
      child: LayoutBuilder(builder: (context, box) {
        final half = box.maxWidth >= 500 ? (box.maxWidth - 14) / 2 : box.maxWidth;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(spacing: 14, runSpacing: 14, children: [
            for (final f in widget.fields)
              SizedBox(
                width: const [FieldType.choice, FieldType.multiline, FieldType.file].contains(f.type) ? box.maxWidth : half,
                child: _field(f),
              ),
          ]),
          if (widget.preview != null) Padding(padding: const EdgeInsets.only(top: 14), child: widget.preview!(_values)),
          if (_error != null)
            Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Color(0xFFB93434), fontWeight: FontWeight.w600))),
        ]);
      }),
    );
  }
}
