import 'package:ems/app/di/app_services.dart';
import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/shared/presentation/widgets/glass_card.dart';
import 'package:ems/shared/presentation/widgets/pill.dart';
import 'package:ems/shared/presentation/widgets/section_title.dart';

class OrgStructureScreen extends StatefulWidget {
  const OrgStructureScreen({super.key});
  @override
  State<OrgStructureScreen> createState() => _OrgStructureScreenState();
}

class _OrgStructureScreenState extends State<OrgStructureScreen> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await AppServices.employee.organizationStructure();
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (e) {
      debugPrint('ORG ERROR: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load the structure.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          backgroundColor: AppColors.bg,
          elevation: 0,
          iconTheme: const IconThemeData(color: AppColors.ink),
          title: const Text('Organizational Structure',
              style: TextStyle(
                  color: AppColors.ink, fontWeight: FontWeight.w800)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Text(_error!,
                        style: const TextStyle(color: AppColors.ink)))
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (final r in _rows)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: GlassCard(
                            bordered: true,
                            child: Column(children: [
                              SectionTitle('${r['dept'] ?? ''}'),
                              Pill('Manager: ${r['mgr'] ?? 'Not set'}',
                                  left: true),
                              Pill('Team size: ${r['team'] ?? 0}', left: true),
                            ]),
                          ),
                        ),
                    ],
                  ),
      );
}
