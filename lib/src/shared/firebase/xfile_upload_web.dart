import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

/// Uploads [file] as bytes (required on web where `dart:io` is unavailable).
Future<TaskSnapshot> uploadXFileToRef(
  Reference ref,
  XFile file,
  SettableMetadata metadata,
) async {
  final bytes = await file.readAsBytes();
  return ref.putData(bytes, metadata);
}
