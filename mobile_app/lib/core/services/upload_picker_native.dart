import 'dart:io';

import 'package:flutter/services.dart';

import 'picked_upload.dart';

bool get uploadPickerAvailable => Platform.isAndroid;
bool get cameraPickerAvailable => Platform.isAndroid;
const _channel = MethodChannel('arthsaathi/uploads');

Future<PickedUpload?> _choose(
  String method, [
  Map<String, dynamic>? args,
]) async {
  if (!Platform.isAndroid) return null;
  try {
    final result = await _channel.invokeMapMethod<String, dynamic>(
      method,
      args,
    );
    if (result == null) return null;
    final name = result['name'];
    final bytes = result['bytes'];
    if (name is! String || bytes is! Uint8List || bytes.isEmpty) {
      throw const FormatException('Invalid selected file');
    }
    if (bytes.length > maxUploadBytes) throw const UploadTooLarge();
    return PickedUpload(name, bytes);
  } on PlatformException catch (error) {
    if (error.code == 'too_large') throw const UploadTooLarge();
    rethrow;
  }
}

Future<PickedUpload?> pickUpload(String accept) =>
    _choose('pick', {'documents': accept.contains('.pdf')});
Future<PickedUpload?> pickCameraUpload() => _choose('camera');
