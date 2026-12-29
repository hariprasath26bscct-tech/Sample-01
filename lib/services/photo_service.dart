import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class PhotoService {
  PhotoService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<String?> pickAndSave(ImageSource source) async {
    final photo = await _picker.pickImage(
      source: source,
      maxWidth: 1400,
      imageQuality: 88,
    );
    if (photo == null) return null;
    if (kIsWeb) {
      final bytes = await photo.readAsBytes();
      final mimeType = photo.mimeType ?? 'image/jpeg';
      return 'data:$mimeType;base64,${base64Encode(bytes)}';
    }

    final directory = await getApplicationDocumentsDirectory();
    final photosDirectory = Directory(
      path.join(directory.path, 'event_photos'),
    );
    await photosDirectory.create(recursive: true);
    final extension = path.extension(photo.path).isEmpty
        ? '.jpg'
        : path.extension(photo.path);
    final destination = path.join(
      photosDirectory.path,
      'photo_${DateTime.now().microsecondsSinceEpoch}$extension',
    );
    return (await File(photo.path).copy(destination)).path;
  }
}
