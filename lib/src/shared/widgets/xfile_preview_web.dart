// Web image preview loaded from bytes in memory.

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

Widget buildXFilePreview(XFile file, BoxFit fit) {
  return FutureBuilder<Uint8List>(
    future: file.readAsBytes(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const _PreviewPlaceholder(icon: Icons.broken_image_outlined);
      }
      if (!snapshot.hasData) {
        return const _PreviewPlaceholder();
      }
      return Image.memory(snapshot.data!, fit: fit);
    },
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
