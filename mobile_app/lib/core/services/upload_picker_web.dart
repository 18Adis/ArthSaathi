import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'picked_upload.dart';

const uploadPickerAvailable = true;
const cameraPickerAvailable = false;
Future<PickedUpload?> pickCameraUpload() async => null;

Future<PickedUpload?> pickUpload(String accept) async {
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = accept
    ..multiple = false;
  input.style.display = 'none';
  final completer = Completer<PickedUpload?>();
  late final JSFunction onChange, onCancel;
  void cleanup() {
    input.removeEventListener('change', onChange);
    input.removeEventListener('cancel', onCancel);
    input.remove();
  }

  Future<void> handleChange() async {
    try {
      final file = input.files?.item(0);
      if (file == null) {
        if (!completer.isCompleted) completer.complete(null);
        return;
      }
      if (file.size > maxUploadBytes) throw const UploadTooLarge();
      final buffer = (await file.arrayBuffer().toDart).toDart;
      if (!completer.isCompleted)
        completer.complete(PickedUpload(file.name, buffer.asUint8List()));
    } catch (error, stack) {
      if (!completer.isCompleted) completer.completeError(error, stack);
    } finally {
      cleanup();
    }
  }

  onChange = ((web.Event event) {
    unawaited(handleChange());
  }).toJS;
  onCancel = ((web.Event event) {
    if (!completer.isCompleted) completer.complete(null);
    cleanup();
  }).toJS;
  input.addEventListener('change', onChange);
  input.addEventListener('cancel', onCancel);
  web.document.body?.appendChild(input);
  input.click();
  try {
    return await completer.future.timeout(
      const Duration(minutes: 2),
      onTimeout: () => null,
    );
  } finally {
    cleanup();
  }
}
