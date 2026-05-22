// Mobile/desktop: upload a JPEG file from disk to Firebase Storage.

import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

Future<String?> uploadLocalJpegToStorage({
  required Reference ref,
  required String localPath,
  required SettableMetadata metadata,
}) async {
  final snapshot = await ref.putFile(File(localPath), metadata);
  return snapshot.ref.getDownloadURL();
}
