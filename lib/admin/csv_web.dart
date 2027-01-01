import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Mengunduh [text] lewat browser.
void saveFile(String name, String text) {
  final document = globalContext['document']! as JSObject;
  final link = document.callMethod<JSObject>('createElement'.toJS, 'a'.toJS);
  link['href'] = Uri.dataFromString(
    text,
    mimeType: 'text/csv',
    encoding: utf8,
  ).toString().toJS;
  link['download'] = name.toJS;
  link.callMethod<JSAny?>('click'.toJS);
}
