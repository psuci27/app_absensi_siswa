import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

/// Memicu unduhan file langsung ke folder Download browser.
void simpanFile(String nama, Uint8List bytes, String mime) {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mime));
  final url = web.URL.createObjectURL(blob);
  final a = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = nama;
  web.document.body!.append(a);
  a.click();
  a.remove();
  web.URL.revokeObjectURL(url);
}