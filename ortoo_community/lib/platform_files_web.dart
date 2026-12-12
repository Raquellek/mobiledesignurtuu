import 'dart:async';
import 'dart:js_interop';

import 'package:cross_file/cross_file.dart';
import 'package:web/web.dart' as web;

Future<XFile?> pickFile() async {
  final input = web.HTMLInputElement()..type = 'file';
  final selected = Completer<web.File?>();
  input.addEventListener(
    'change',
    ((web.Event _) {
      selected.complete(input.files?.item(0));
    }).toJS,
  );
  input.addEventListener(
    'cancel',
    ((web.Event _) {
      selected.complete(null);
    }).toJS,
  );
  input.click();
  final file = await selected.future;
  if (file == null) return null;
  if (file.size > 20 * 1024 * 1024) {
    throw const FormatException('20 MB хүртэл хэмжээтэй файл сонгоно уу.');
  }
  final buffer = await file.arrayBuffer().toDart;
  return XFile.fromData(buffer.toDart.asUint8List(), name: file.name);
}

String? loadTheme() {
  try {
    return web.window.localStorage.getItem('ortoo_theme');
  } on Object {
    return null;
  }
}

void saveTheme(String value) {
  try {
    web.window.localStorage.setItem('ortoo_theme', value);
  } on Object {
    // The selected theme still applies for this session.
  }
}

Future<String?> restoreTheme() async => loadTheme();
