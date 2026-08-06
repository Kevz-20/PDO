import 'package:flutter/material.dart';

import '../theme.dart';

/// A small pill showing "Configured" / "Not set up" — used on the Setup
/// screen so key status reads as a glanceable badge instead of a plain
/// icon + sentence. Uses EMPOWER's semantic success/warning colors.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.ready});

  final bool ready;

  @override
  Widget build(BuildContext context) {
    final foreground = ready ? AppColors.success : AppColors.warningText;
    final background = ready
        ? AppColors.success.withValues(alpha: 0.12)
        : AppColors.warningBackground;
    final border = ready ? Colors.transparent : AppColors.warningBorder;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            ready ? Icons.check_circle_rounded : Icons.error_rounded,
            size: 14,
            color: foreground,
          ),
          const SizedBox(width: 4),
          Text(
            ready ? 'Configured' : 'Not set up',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}
