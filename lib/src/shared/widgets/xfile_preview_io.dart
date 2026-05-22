// Phone/desktop image preview from a file on disk.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

Widget buildXFilePreview(XFile file, BoxFit fit) {
  return Image.file(
    File(file.path),
    fit: fit,
    errorBuilder: (_, _, _) => const _PreviewPlaceholder(
      icon: Icons.broken_image_outlined,
    ),
  );
}

class _PreviewPlaceholder extends StatelessWidget {
  const _PreviewPlaceholder({this.icon = Icons.image_outlined});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(child: Icon(icon)),
    );
  }
}
