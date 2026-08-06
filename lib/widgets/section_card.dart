import 'package:flutter/material.dart';

import '../theme.dart';

/// A titled card section (icon badge + heading + content) used across
/// Issue and Setup so both screens read as the same visual language —
/// matches EMPOWER's card pattern: white card, soft border, subtle
/// shadow, tinted icon badge.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.iconColor,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final Color? iconColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final badgeColor = iconColor ?? AppColors.primaryAccent;
    return Container(
      decoration: appCardDecoration(),
      padding: const EdgeInsets.all(spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 19, color: badgeColor),
              ),
              const SizedBox(width: spacingSm),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.titleText,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: spacingMd),
          child,
        ],
      ),
    );
  }
}
