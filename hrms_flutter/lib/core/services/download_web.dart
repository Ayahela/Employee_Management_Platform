import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Save [content] as a CSV file through the browser's download.
void downloadText(String fileName, String content) {
  final blob = web.Blob(<JSAny>[content.toJS].toJS, web.BlobPropertyBag(type: 'text/csv;charset=utf-8'));
  final url = web.URL.createObjectURL(blob);
  final link = web.document.createElement('a') as web.HTMLAnchorElement;
  link.href = url;
  link.download = fileName;
  link.click();
  web.URL.revokeObjectURL(url);
}
