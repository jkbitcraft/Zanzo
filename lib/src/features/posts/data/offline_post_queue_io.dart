// Mobile/desktop: copy a picked photo into the offline queue folder.

import 'dart:io';

Future<void> copyPendingImageFile(String source, String dest) async {
  final destFile = File(dest);
  await destFile.parent.create(recursive: true);
  await File(source).copy(dest);
}

Future<void> deletePendingImageFile(String path) async {
  final file = File(path);
  if (await file.exists()) {
    await file.delete();
  }
}
