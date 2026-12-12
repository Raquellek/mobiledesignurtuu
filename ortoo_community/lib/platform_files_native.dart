import 'package:cross_file/cross_file.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('ortoo.community/device');

Future<XFile?> pickFile() async {
  final Map<String, dynamic>? value;
  try {
    value = await _channel.invokeMapMethod<String, dynamic>('pickFile');
  } on PlatformException catch (error) {
    if (error.code == 'tooLarge') {
      throw const FormatException('20 MB хүртэл хэмжээтэй файл сонгоно уу.');
    }
    rethrow;
  }
  if (value == null) return null;
  return XFile.fromData(
    value['bytes'] as Uint8List,
    name: value['name'] as String,
  );
}

void saveTheme(String value) {
  _channel.invokeMethod<void>('saveTheme', value).ignore();
}

Future<String?> restoreTheme() async {
  try {
    return await _channel.invokeMethod<String>('loadTheme');
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}
