// Web: local JPEG upload is not used the same way as on phone.

import 'package:firebase_storage/firebase_storage.dart';

Future<String?> uploadLocalJpegToStorage({
  required Reference ref,
  required String localPath,
  required SettableMetadata metadata,
}) async {
  return null;
}
