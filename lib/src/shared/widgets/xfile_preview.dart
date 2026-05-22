// Small preview of a photo the user picked (phone file or web bytes).

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'xfile_preview_io.dart' if (dart.library.html) 'xfile_preview_web.dart';

/// Thumbnail of a picked image before upload.
class XFilePreview extends StatelessWidget {
  const XFilePreview({
    super.key,
    required this.file,
    this.fit = BoxFit.cover,
  });

  final XFile file;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => buildXFilePreview(file, fit);
}
