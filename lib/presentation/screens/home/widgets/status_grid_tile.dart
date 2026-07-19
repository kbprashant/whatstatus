import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../domain/entities/status_item.dart';
import '../../../widgets/status_image.dart';
import '../../../widgets/video_thumbnail_preview.dart';

/// A single card in the masonry grid. Long-pressing surfaces the
/// save/share action sheet - tapping opens the full preview.
class StatusGridTile extends StatelessWidget {
  final StatusItem item;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const StatusGridTile({
    super.key,
    required this.item,
    required this.isSaved,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            _Thumbnail(item: item),
            if (item.type == StatusMediaType.video)
              const Positioned(
                right: 8,
                bottom: 8,
                child: Icon(Icons.play_circle_fill, color: Colors.white, size: 28),
              ),
            if (isSaved)
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppColors.green,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, size: 14, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  final StatusItem item;
  const _Thumbnail({required this.item});

  @override
  Widget build(BuildContext context) {
    if (item.type == StatusMediaType.image) {
      return StatusImage(contentUri: item.contentUri, fit: BoxFit.cover);
    }
    return VideoThumbnailPreview(contentUri: item.contentUri);
  }
}
