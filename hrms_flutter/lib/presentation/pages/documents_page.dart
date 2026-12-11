import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/format_utils.dart';
import '../../domain/entities/employee.dart';
import '../../domain/entities/document_record.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_table.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../forms/document_actions.dart';
import '../forms/hr_forms.dart';
import '../forms/payslip_dialog.dart';

class DocumentsPage extends StatelessWidget {
  const DocumentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    String expiry(DocumentRecord d) => d.expires == null ? 'No expiry' : formatDate(d.expires!);

    return PageBody(
      title: 'Documents & Contracts',
      subtitle: 'Track employee files and contract expiry.',
      actions: [FilledButton.icon(onPressed: () => uploadForm(context, state), icon: const Icon(Icons.upload, size: 18), label: const Text('Upload document'))],
      children: [
        if (state.loadError != null)
          AppCard(child: Text('Could not load data: ${state.loadError}', style: const TextStyle(color: AppColors.danger))),
        StatGrid([
          StatData('Total documents', '${state.documents.length}', 'All employees'),
          StatData('Active contracts', '${state.documents.where((d) => d.type.toLowerCase().contains('contract') && (d.expires == null || d.expires!.isAfter(DateTime.now()))).length}', 'In force', AppColors.success),
          StatData('Expiring contracts', '${state.documents.where((d) => d.expires != null && d.expires!.isAfter(DateTime.now()) && d.expires!.isBefore(DateTime.now().add(const Duration(days: 60)))).length}', 'Within 60 days', AppColors.warning),
          StatData('Expired contracts', '${state.documents.where((d) => d.expires != null && d.expires!.isBefore(DateTime.now())).length}', 'Renew or close', AppColors.danger),
        ]),
        AppCard(
          title: 'Expiry warnings',
          child: Column(children: [
            ListRow(title: 'Chloe Martin: employment contract expired', subtitle: 'Expired 22 Nov 2026', badge: 'Expired', actions: [SmallButton('Renew', () => uploadForm(context, state))]),
            ListRow(title: 'Daniel Okafor: contract ends in 12 days', subtitle: 'Ends 8 Dec 2026', badge: 'Expiring', actions: [SmallButton('Renew', () => uploadForm(context, state))]),
          ]),
        ),
        AppTable<DocumentRecord>(
          title: 'Documents',
          rows: state.documents,
          minWidth: 1050,
          searchText: (d) => '${d.employee} ${d.type}',
          filters: [
            TableFilter('Type', AppConstants.documentTypes, (d) => d.type),
            TableFilter('Expiry', const ['Valid', 'Expiring', 'Expired'], (d) => d.status),
          ],
          columns: [
            Col('Employee', (d) => PersonCell(d.employee), flex: 16, sort: (d) => d.employee),
            Col('Document type', (d) => textCell(d.type), flex: 17, sort: (d) => d.type),
            Col('Uploaded', (d) => textCell(formatDate(d.uploaded)), sort: (d) => d.uploaded),
            Col('Expires', (d) => textCell(expiry(d)), sort: (d) => d.expires ?? DateTime(9999)),
            Col('Status', (d) => StatusBadge(d.status), flex: 8, sort: (d) => d.status),
            Col(
              'Actions',
              (d) => Wrap(spacing: 4, runSpacing: 4, children: [
                SmallButton('Preview', () => d.path != null ? openDocument(state, d) : detailDialog(context, d.type, d.employee, [('Owner', d.employee), ('Expires', expiry(d)), ('Preview', 'Connect file storage to show the file')])),
                SmallButton('Download', () => d.path != null ? openDocument(state, d) : toast('Download is not connected yet')),
              ]),
              flex: 15,
            ),
          ],
        ),
      ],
    );
  }
}
