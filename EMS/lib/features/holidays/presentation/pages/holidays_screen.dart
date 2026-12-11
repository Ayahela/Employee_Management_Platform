import 'package:ems/app/di/app_services.dart';
import 'package:flutter/material.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/shared/presentation/widgets/date_day_table.dart';

class HolidaysScreen extends StatefulWidget {
  const HolidaysScreen({super.key});

  @override
  State<HolidaysScreen> createState() => _HolidaysScreenState();
}

class _HolidaysScreenState extends State<HolidaysScreen> {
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
      final list = await AppServices.attendance.holidays();
      if (!mounted) return;
      setState(() {
        _rows = [for (final h in list) [slashDate(h.$1), weekdayName(h.$1), h.$2]];
        _loading = false;
      });
    } catch (e) {
      debugPrint('HOLIDAYS ERROR: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load the holidays. Check your connection.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => DateDayTable(
        'Holidays',
        _rows,
        headers: const ['Date', 'Day', 'Holiday'],
        loading: _loading,
        emptyText: _error ?? 'No holidays announced yet.',
      );
}
