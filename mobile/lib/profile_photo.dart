import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

export 'profile_photo_native.dart'
    if (dart.library.html) 'profile_photo_web.dart';

/// Converts a local JPEG/PNG to a size appropriate for a private avatar.
Future<String> encodeProfilePhoto(Uint8List bytes) async {
  if (bytes.length > 12 * 1024 * 1024) {
    throw const FormatException('Choose an image under 12 MB.');
  }
  final jpeg = bytes.length >= 3 &&
      bytes[0] == 0xff &&
      bytes[1] == 0xd8 &&
      bytes[2] == 0xff;
  const pngMagic = [137, 80, 78, 71, 13, 10, 26, 10];
  final png = bytes.length >= 8 &&
      List.generate(8, (i) => bytes[i] == pngMagic[i]).every((v) => v);
  if (!jpeg && !png) {
    throw const FormatException('Choose a JPEG or PNG image.');
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? image;
  try {
    final d = await ui.ImageDescriptor.encoded(buffer);
    descriptor = d;
    if (d.width > 12000 || d.height > 12000 || d.width * d.height > 50000000) {
      throw const FormatException(
          'This photo is too large. Choose a smaller image.');
    }
    final biggest = d.width > d.height ? d.width : d.height;
    final decoder = await d.instantiateCodec(
        targetWidth: biggest <= 480
            ? d.width
            : (d.width * 480 / biggest).round().clamp(1, 480).toInt(),
        targetHeight: biggest <= 480
            ? d.height
            : (d.height * 480 / biggest).round().clamp(1, 480).toInt());
    codec = decoder;
    final decoded = (await decoder.getNextFrame()).image;
    image = decoded;
    final png = await decoded.toByteData(format: ui.ImageByteFormat.png);
    if (png == null || png.lengthInBytes > 1024 * 1024) {
      throw const FormatException(
          'Could not resize this photo. Choose a smaller image.');
    }
    return 'data:image/png;base64,${base64Encode(png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes))}';
  } finally {
    image?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}

Uint8List? profilePhotoBytes(Object? data) {
  if (data is! String ||
      !data.startsWith('data:image/') ||
      data.length > 1400000) return null;
  try {
    final uri = UriData.parse(data);
    return uri.mimeType == 'image/png' || uri.mimeType == 'image/jpeg'
        ? uri.contentAsBytes()
        : null;
  } on FormatException {
    return null;
  }
}
