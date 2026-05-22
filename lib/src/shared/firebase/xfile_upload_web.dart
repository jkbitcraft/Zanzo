// Web: upload a picked image as bytes (no file path on disk).

import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

/// Upload picked image as bytes in the browser.
Future<TaskSnapshot> uploadXFileToRef(
  Reference ref,
  XFile file,
  SettableMetadata metadata,
) async {
  final bytes = await file.readAsBytes();
  return ref.putData(bytes, metadata);
}
