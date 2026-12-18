import 'dart:typed_data';

import 'package:flutter/services.dart';

Future<Uint8List?> chooseImageBytes() =>
    const MethodChannel('org.libra.libra/profile_photo')
        .invokeMethod<Uint8List>('chooseImage');
