import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/format_utils.dart';
import '../../domain/entities/document_record.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_table.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../forms/document_actions.dart';
import '../forms/hr_forms.dart';

class DocumentsPage extends StatelessWidget {
  const DocumentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final now = DateTime.now();
    final warningLimit = now.add(const Duration(days: 60));

    String expiry(DocumentRecord document) => document.expires == null
        ? 'No expiry'
        : formatDate(document.expires!);

    final expiringDocuments = state.documents.where((document) {
      final expires = document.expires;
      return expires != null &&
          !expires.isBefore(DateTime(now.year, now.month, now.day)) &&
          !expires.isAfter(warningLimit);
    }).toList()
      ..sort((a, b) => a.expires!.compareTo(b.expires!));

    final expiredDocuments = state.documents.where((document) {
      final expires = document.expires;
      return expires != null && expires.isBefore(DateTime(now.year, now.month, now.day));
    }).toList()
      ..sort((a, b) => b.expires!.compareTo(a.expires!));

    final activeContracts = state.documents.where((document) =>
        document.type.toLowerCase().contains('contract') &&
        (document.expires == null || document.expires!.isAfter(now))).length;

    return PageBody(
      title: 'Documents & Contracts',
      subtitle: 'Track employee files and contract expiry.',
      actions: [
        FilledButton.icon(
          onPressed: () => uploadForm(context, state),
          icon: const Icon(Icons.upload, size: 18),
          label: const Text('Upload document'),
        ),
      ],
      children: [
        if (state.loadError != null)
          AppCard(
            child: Text(
              'Could not load data: ${state.loadError}',
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        StatGrid([
          StatData('Total documents', '${state.documents.length}', 'All employees'),
          StatData('Active contracts', '$activeContracts', 'In force', AppColors.success),
          StatData('Expiring documents', '${expiringDocuments.length}', 'Within 60 days', AppColors.warning),
          StatData('Expired documents', '${expiredDocuments.length}', 'Need renewal', AppColors.danger),
        ]),
        AppCard(
          title: 'Expiry warnings — next 60 days',
          child: expiringDocuments.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: Text('No documents are close to expiry.')),
                )
              : Column(
                  children: expiringDocuments.map((document) {
                    final daysLeft = document.expires!
                        .difference(DateTime(now.year, now.month, now.day))
                        .inDays;
                    return ListRow(
                      title: '${document.employee}: ${document.type}',
                      subtitle: 'Expires ${formatDate(document.expires!)} · $daysLeft day(s) left',
                      badge: daysLeft == 0 ? 'Expires today' : 'Expiring',
                      actions: [
                        SmallButton(
                          'Renew',
                          () => renewDocumentForm(context, state, document),
                        ),
                      ],
                    );
                  }).toList(),
                ),
        ),
        if (expiredDocuments.isNotEmpty)
          AppCard(
            title: 'Already expired',
            child: Column(
              children: expiredDocuments.map((document) {
                return ListRow(
                  title: '${document.employee}: ${document.type}',
                  subtitle: 'Expired ${formatDate(document.expires!)}',
                  badge: 'Expired',
                  actions: [
                    SmallButton(
                      'Renew',
                      () => renewDocumentForm(context, state, document),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        AppTable<DocumentRecord>(
          title: 'Documents',
          rows: state.documents,
          minWidth: 1050,
          searchText: (document) => '${document.employee} ${document.type}',
          filters: [
            TableFilter('Type', AppConstants.documentTypes, (document) => document.type),
            TableFilter('Expiry', const ['Valid', 'Expiring', 'Expired'], (document) => document.status),
          ],
          columns: [
            Col('Employee', (document) => PersonCell(document.employee), flex: 16, sort: (document) => document.employee),
            Col('Document type', (document) => textCell(document.type), flex: 17, sort: (document) => document.type),
            Col('Uploaded', (document) => textCell(formatDate(document.uploaded)), sort: (document) => document.uploaded),
            Col('Expires', (document) => textCell(expiry(document)), sort: (document) => document.expires ?? DateTime(9999)),
            Col('Status', (document) => StatusBadge(document.status), flex: 8, sort: (document) => document.status),
            Col(
              'Actions',
              (document) => Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  SmallButton(
                    'Preview',
                    () => document.path != null
                        ? openDocument(context, state, document)
                        : detailDialog(
                            context,
                            document.type,
                            document.employee,
                            [
                              ('Owner', document.employee),
                              ('Expires', expiry(document)),
                              ('Preview', 'No file is attached to this document record'),
                            ],
                          ),
                  ),
                  SmallButton('Renew', () => renewDocumentForm(context, state, document)),
                  SmallButton(
                    'Download',
                    () => document.path != null
                        ? openDocument(context, state, document)
                        : toast('Download is not connected yet'),
                  ),
                ],
              ),
              flex: 15,
            ),
          ],
        ),
      ],
    );
  }
}
