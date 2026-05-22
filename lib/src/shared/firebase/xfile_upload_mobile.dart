// Phone/desktop: upload a picked image file to Firebase Storage.

import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

/// Upload picked image using its file path on disk.
Future<TaskSnapshot> uploadXFileToRef(
  Reference ref,
  XFile file,
  SettableMetadata metadata,
) {
  return ref.putFile(File(file.path), metadata);
}
