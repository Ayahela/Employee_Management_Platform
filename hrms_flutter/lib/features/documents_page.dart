import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/format.dart';
import '../data/models.dart';
import '../theme/app_theme.dart';
import '../widgets/app_table.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'actions.dart';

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
        const StatGrid([
          StatData('Total documents', '612', 'All employees'),
          StatData('Active contracts', '231', 'In force', AppColors.success),
          StatData('Expiring contracts', '9', 'Within 60 days', AppColors.warning),
          StatData('Expired contracts', '3', 'Renew or close', AppColors.danger),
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
            TableFilter('Type', documentTypes, (d) => d.type),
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
                SmallButton('Preview', () => detailDialog(context, d.type, d.employee, [('Owner', d.employee), ('Expires', expiry(d)), ('Preview', 'Connect file storage to show the file')])),
                SmallButton('Download', () => toast('Download is not connected yet')),
              ]),
              flex: 15,
            ),
          ],
        ),
      ],
    );
  }
}
