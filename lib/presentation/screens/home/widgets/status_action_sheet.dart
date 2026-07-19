import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../domain/entities/status_item.dart';
import '../../../../domain/usecases/share_status.dart';

/// The action sheet that appears on long-press, mirroring Pinterest's
/// "hold a pin" interaction: a compact rounded sheet with icon actions,
/// no full-screen takeover.
Future<void> showStatusActionSheet({
  required BuildContext context,
  required StatusItem item,
  required Future<void> Function() onSave,
  required ShareStatus shareStatus,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.download_rounded, color: AppColors.tealDark),
              title: const Text('Save to WhatStatus'),
              subtitle: const Text('Saves to Downloads/WhatStatus'),
              onTap: () async {
                Navigator.pop(context);
                await onSave();
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined, color: AppColors.tealDark),
              title: const Text('Share'),
              onTap: () async {
                Navigator.pop(context);
                await shareStatus(item);
              },
            ),
            ListTile(
              leading: const Icon(Icons.close, color: AppColors.textSecondary),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      );
    },
  );
}
