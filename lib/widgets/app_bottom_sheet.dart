import 'package:flutter/material.dart';

import '../theme.dart';

/// Modal bottom sheet with EMPOWER's chrome: rounded top corners, a
/// centered drag handle, white background, ~20px horizontal padding.
/// Used in place of full-screen AlertDialogs throughout the app.
Future<T?> showAppBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(
        left: spacingLg,
        right: spacingLg,
        top: spacingSm,
        bottom: MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.of(context).viewPadding.bottom +
            spacingLg,
      ),
      child: builder(context),
    ),
  );
}
