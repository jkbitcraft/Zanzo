import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'xfile_preview_io.dart' if (dart.library.html) 'xfile_preview_web.dart';

/// Preview for a picked [XFile] on mobile (file path) and web (bytes).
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
