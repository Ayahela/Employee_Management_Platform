/// Used outside the browser (for example in tests). Downloads only work on the web.
void downloadText(String fileName, String content) {
  throw UnsupportedError('Downloads are only supported on the web.');
}
