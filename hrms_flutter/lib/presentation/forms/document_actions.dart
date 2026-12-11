import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/widgets/common.dart';
import '../../domain/entities/document_record.dart';
import '../state/app_state.dart';

Future<void> openDocument(BuildContext context, AppState state, DocumentRecord d) async {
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
  if (url.startsWith('data:image/')) {
    try {
      final comma = url.indexOf(',');
      if (comma < 0) throw const FormatException('Invalid data URL');
      final bytes = base64Decode(url.substring(comma + 1));
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          child: InteractiveViewer(
            child: Padding(padding: const EdgeInsets.all(12), child: Image.memory(bytes, fit: BoxFit.contain)),
          ),
        ),
      );
      return;
    } catch (_) {
      toast('The image preview could not be opened.');
      return;
    }
  }
  final uri = Uri.parse(url);
  final opened = await launchUrl(uri, mode: uri.scheme == 'data' ? LaunchMode.platformDefault : LaunchMode.externalApplication);
  if (!opened) toast('The browser could not preview this file. Try Download instead.');
}
