import 'package:url_launcher/url_launcher.dart';

import '../../core/widgets/common.dart';
import '../../domain/entities/document_record.dart';
import '../state/app_state.dart';

Future<void> openDocument(AppState state, DocumentRecord d) async {
  final path = d.path;
  if (path == null) {
    toast('No file is attached to this record');
    return;
  }
  final url = await state.documentUrl(path);
  if (url == null) {
    toast('Could not open the file');
    return;
  }
  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}
