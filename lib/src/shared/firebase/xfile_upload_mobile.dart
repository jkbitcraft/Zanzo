import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

/// Uploads [file] to [ref] using a filesystem path (mobile/desktop).
Future<TaskSnapshot> uploadXFileToRef(
  Reference ref,
  XFile file,
  SettableMetadata metadata,
) {
  return ref.putFile(File(file.path), metadata);
}
