import 'package:ems/features/documents/domain/entities/employee_document.dart';
import 'package:ems/app/di/app_services.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/shared/presentation/widgets/glass_button.dart';
import 'package:ems/shared/presentation/widgets/glass_card.dart';
import 'package:ems/shared/presentation/widgets/pill.dart';
import 'package:ems/shared/presentation/widgets/section_title.dart';

class DocumentsCard extends StatefulWidget {
  const DocumentsCard({super.key});
  @override
  State<DocumentsCard> createState() => _DocumentsCardState();
}

class _DocumentsCardState extends State<DocumentsCard> {
  List<EmployeeDoc> _docs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final docs = await AppServices.getEmployeeDocuments();
      if (!mounted) return;
      setState(() {
        _docs = docs;
        _loading = false;
      });
    } catch (e) {
      debugPrint('DOCS ERROR: $e');
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _download(EmployeeDoc d) async {
    final path = d.filePath;
    if (path == null || path.isEmpty) return;
    try {
      final ok = await launchUrl(Uri.parse(path),
          mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open the file.')));
      }
    } catch (e) {
      debugPrint('DOC OPEN ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the file.')));
    }
  }

  void _open(EmployeeDoc d) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(d.type,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink)),
            const SizedBox(height: 12),
            Pill('File: ${d.fileName}', left: true),
            Pill('Expires: ${d.expiresAt ?? 'No expiry'}', left: true),
            const SizedBox(height: 12),
            if (d.filePath == null || d.filePath!.isEmpty)
              const Text('The file is not uploaded yet.',
                  style: TextStyle(color: AppColors.grey))
            else
              GlassButton('Download', onTap: () => _download(d)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GlassCard(
        bordered: true,
        child: Column(children: [
          const SectionTitle('Documents'),
          if (_loading)
            const Padding(
                padding: EdgeInsets.all(8), child: CircularProgressIndicator())
          else if (_docs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Text('No documents yet',
                  style: TextStyle(fontSize: 12.5, color: AppColors.grey)),
            )
          else
            for (final d in _docs)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(children: [
                  const Icon(Icons.description_outlined, size: 16, color: AppColors.secondary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(d.type,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: AppColors.ink)),
                  ),
                  const SizedBox(width: 8),
                  GlassButton('View', small: true, quiet: true, onTap: () => _open(d)),
                ]),
              ),
        ]),
      );
}
