import 'package:flutter/material.dart';

/// Opens a modal popup that shows [url] at large size. The popup can be
/// dismissed by either tapping outside the image (the standard
/// [showDialog] barrier) or by tapping the close button rendered in the
/// top-right corner of the popup. The image itself supports pinch-zoom
/// and pan via [InteractiveViewer].
Future<void> showImagePopup(BuildContext context, String url) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.7),
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: InteractiveViewer(
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Container(
                        color: Colors.black54,
                        alignment: Alignment.center,
                        child: const CircularProgressIndicator(
                          color: Colors.white,
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, _, _) {
                    return AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Container(
                        color: Colors.black54,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white,
                          size: 48,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Material(
                color: Colors.black.withValues(alpha: 0.55),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Small "this note has a photo" badge. Tapping it opens [showImagePopup]
/// with the given [imageUrl]. Sized to sit comfortably next to the other
/// pill/icon badges typically shown in the top-right corner of a note card.
class NoteImageBadge extends StatelessWidget {
  const NoteImageBadge({super.key, required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.secondaryContainer,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => showImagePopup(context, imageUrl),
        child: Tooltip(
          message: 'View photo',
          child: SizedBox(
            width: 32,
            height: 32,
            child: Center(
              child: Icon(
                Icons.image_outlined,
                size: 18,
                color: scheme.onSecondaryContainer,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
