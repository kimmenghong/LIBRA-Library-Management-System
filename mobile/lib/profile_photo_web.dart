// The shipped Flutter web build targets JavaScript and uses the browser's
// native file dialog; the native builds import profile_photo_native instead.
// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';

Future<Uint8List?> chooseImageBytes() {
  final result = Completer<Uint8List?>();
  final input = html.FileUploadInputElement()
    ..accept = 'image/jpeg,image/png,.jpg,.jpeg,.png';
  input.style.display = 'none';
  html.document.body?.append(input);
  var reading = false;
  StreamSubscription<html.Event>? focus;
  Timer? fallback;
  void finish([Uint8List? bytes, Object? error]) {
    if (result.isCompleted) return;
    fallback?.cancel();
    focus?.cancel();
    input.remove();
    if (error != null) {
      result.completeError(error);
    } else {
      result.complete(bytes);
    }
  }

  input.on['cancel'].first.then((_) => finish());
  input.onChange.first.then((_) {
    final file = input.files?.firstOrNull;
    if (file == null) {
      finish();
      return;
    }
    if (file.size > 12 * 1024 * 1024) {
      finish(null, const FormatException('Choose an image under 12 MB.'));
      return;
    }
    reading = true;
    final reader = html.FileReader();
    reader.onLoadEnd.first.then((_) {
      final value = reader.result;
      if (value is ByteBuffer) {
        finish(value.asUint8List());
      } else if (value is Uint8List) {
        finish(value);
      } else {
        finish(null, const FormatException('Could not read this image.'));
      }
    });
    reader.readAsArrayBuffer(file);
  });
  focus = html.window.onFocus.listen((_) {
    fallback?.cancel();
    fallback = Timer(const Duration(seconds: 1), () {
      if (!reading && (input.files?.isEmpty ?? true)) finish();
    });
  });
  // Invoke during the user gesture, before any asynchronous work.
  input.click();
  return result.future;
}
