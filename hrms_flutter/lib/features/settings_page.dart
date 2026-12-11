import 'package:flutter/material.dart';

import '../widgets/common.dart';
import '../widgets/dialogs.dart';

enum _Preview { none, loading, empty, error }

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  _Preview _preview = _Preview.none;

  void _reset() => setState(() => _preview = _Preview.none);

  @override
  Widget build(BuildContext context) {
    return PageBody(
      title: 'Settings',
      subtitle: 'Company preferences and UI reference.',
      actions: [
        FilledButton(
          onPressed: () => formDialog(
            context,
            title: 'Company settings',
            fields: const [
              Field('name', 'Company name', required: true),
              Field('start', 'Work day starts', type: FieldType.time, initial: '09:00'),
              Field('grace', 'Late grace (minutes)', type: FieldType.number, initial: '15'),
              Field('currency', 'Currency', type: FieldType.choice, options: ['USD', 'EUR', 'EGP', 'SAR'], initial: 'USD'),
            ],
            onSubmit: (_) => toast('Settings storage is not connected yet'),
          ),
          child: const Text('Edit company settings'),
        ),
      ],
      children: [
        const AppCard(
          title: 'Company',
          child: DetailGrid([
            ('Company name', '[Company name]'),
            ('Work week', 'Sunday to Thursday'),
            ('Working hours', '09:00 to 17:00, 15 minute grace'),
            ('Currency', 'USD'),
          ]),
        ),
        AppCard(
          title: 'Preview page states',
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton(onPressed: () => setState(() => _preview = _Preview.loading), child: const Text('Loading')),
            OutlinedButton(onPressed: () => setState(() => _preview = _Preview.empty), child: const Text('Empty')),
            OutlinedButton(onPressed: () => setState(() => _preview = _Preview.error), child: const Text('Error')),
            OutlinedButton(onPressed: () => toast('Changes saved'), child: const Text('Success toast')),
            OutlinedButton(onPressed: _reset, child: const Text('Clear')),
          ]),
        ),
        switch (_preview) {
          _Preview.none => const SizedBox.shrink(),
          _Preview.loading => const LoadingState(),
          _Preview.empty => AppCard(child: EmptyState(actionLabel: 'Load sample data', onAction: _reset)),
          _Preview.error => AppCard(child: ErrorState(onRetry: _reset)),
        },
      ],
    );
  }
}
