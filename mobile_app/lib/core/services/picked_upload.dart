import 'dart:typed_data';

class PickedUpload {
  const PickedUpload(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
}

const maxUploadBytes = 5 * 1024 * 1024;

class UploadTooLarge implements Exception {
  const UploadTooLarge();
}
