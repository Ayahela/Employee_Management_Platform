import 'package:ems/app/di/app_services.dart';
import 'package:flutter/material.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/shared/presentation/widgets/date_day_table.dart';

class AbsenceScreen extends StatefulWidget {
  const AbsenceScreen({super.key});

  @override
  State<AbsenceScreen> createState() => _AbsenceScreenState();
}

class _AbsenceScreenState extends State<AbsenceScreen> {
  List<List<String>> _rows = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final days = await AppServices.attendance.absences();
      if (!mounted) return;
      setState(() {
        _rows = [for (final d in days) [slashDate(d), weekdayName(d)]];
        _loading = false;
      });
    } catch (e) {
      debugPrint('ABSENCE ERROR: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load your absences. Check your connection.';
      });
    }
  }

  @override
  Widget build(BuildContext context) =>
      DateDayTable('Absence', _rows, loading: _loading, emptyText: _error ?? 'No absences recorded.');
}
