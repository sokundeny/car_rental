import 'package:flutter/material.dart';

import '../data/backend.dart';
import '../data/models.dart';
import '../theme.dart';

/// Shows an image from the app's assets or from an https URL.
class AppImage extends StatelessWidget {
  const AppImage(
    this.source, {
    super.key,
    this.alignment = Alignment.center,
    this.semanticLabel,
  });

  final String source;
  final Alignment alignment;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final provider = source.startsWith('http')
        ? NetworkImage(source)
        : AssetImage(source) as ImageProvider;
    return Image(
      image: provider,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      alignment: alignment,
      semanticLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
      errorBuilder: (_, _, _) => const ColoredBox(
        color: AppColors.chip,
        child: Icon(Icons.directions_car_filled, color: AppColors.navIdle),
      ),
    );
  }
}

/// The user's photo, or their initial when they have none.
class UserAvatar extends StatelessWidget {
  const UserAvatar(this.user, {super.key, this.size = 45});

  final AppUser user;
  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
    child: SizedBox.square(
      dimension: size,
      child: user.photo != null
          ? AppImage(user.photo!, alignment: Alignment.topCenter)
          : ColoredBox(
              color: AppColors.yellow,
              child: Center(
                child: Text(
                  user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                  style: text(size * 0.42, weight: semibold),
                ),
              ),
            ),
    ),
  );
}

class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = AppColors.yellow,
    this.foreground = AppColors.navy,
    this.borderColor,
    this.height = 50,
    this.busy = false,
    this.icon,
    this.textStyle,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Color foreground;
  final Color? borderColor;
  final double height;
  final bool busy;
  final Widget? icon;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: foreground,
        disabledBackgroundColor: color.withValues(alpha: 0.6),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: StadiumBorder(
          side: borderColor == null
              ? BorderSide.none
              : BorderSide(color: borderColor!),
        ),
        textStyle: textStyle ?? text(18, weight: medium, family: 'Inter'),
      ),
      child: busy
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: foreground,
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[icon!, const SizedBox(width: 10)],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
    ),
  );
}

class CircleButton extends StatelessWidget {
  const CircleButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.child,
    this.size = 45,
    this.color = Colors.white,
    this.borderColor,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final Widget child;
  final double size;
  final Color color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: color,
      shape: CircleBorder(
        side: borderColor == null
            ? BorderSide.none
            : BorderSide(color: borderColor!),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox.square(
          dimension: size,
          child: Center(child: child),
        ),
      ),
    ),
  );
}

/// Shows how many chats are unread on top of an icon.
class UnreadBadge extends StatelessWidget {
  const UnreadBadge(this.count, {super.key, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) => Badge(
    isLabelVisible: count > 0,
    backgroundColor: AppColors.danger,
    textColor: Colors.white,
    label: Text(count > 99 ? '99+' : '$count', semanticsLabel: '$count unread'),
    child: child,
  );
}

/// Centered icon, title and text for empty and error states.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(32),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 44, color: AppColors.navIdle),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: TextAlign.center,
          style: text(18, weight: semibold),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: text(14, color: AppColors.grey, height: 1.4),
        ),
        if (actionLabel != null) ...[
          const SizedBox(height: 18),
          PillButton(
            label: actionLabel!,
            onPressed: onAction,
            height: 44,
            textStyle: text(15, weight: medium, family: 'Inter'),
          ),
        ],
      ],
    ),
  );
}

void showMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));

/// Runs a backend action and shows any failure. Returns whether it worked.
Future<bool> runAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } catch (e) {
    debugPrint('Action failed: $e');
    if (context.mounted) {
      showMessage(
        context,
        e is BackendException
            ? e.message
            : 'Something went wrong. Please try again.',
      );
    }
    return false;
  }
}

/// Asks before doing something that is hard to undo.
Future<bool> askToConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              action,
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    ) ??
    false;

String money(double v) =>
    '\$${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2)}';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
