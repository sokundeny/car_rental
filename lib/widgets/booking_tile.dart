import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../theme.dart';
import 'common.dart';

class BookingAction {
  const BookingAction(this.label, this.onTap, {this.danger = false});

  final String label;
  final VoidCallback onTap;
  final bool danger;
}

/// Asks first, then cancels the booking.
Future<void> confirmCancel(
  BuildContext context,
  Booking b, {
  String title = 'Cancel this booking?',
  String action = 'Cancel booking',
}) async {
  final backend = AppScope.read(context).backend;
  final sure = await askToConfirm(
    context,
    title: title,
    message: '${b.carName}, ${shortDate(b.start)}',
    action: action,
  );
  if (sure && context.mounted) {
    await runAction(
      context,
      () => backend.setBookingStatus(b.id, BookingStatus.cancelled),
    );
  }
}

class BookingTile extends StatelessWidget {
  const BookingTile(
    this.booking, {
    super.key,
    this.note,
    this.actions = const [],
  });

  final Booking booking;

  /// Extra line, such as who the owner or customer is.
  final String? note;
  final List<BookingAction> actions;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final (label, background, color) = switch (b.status) {
      BookingStatus.pending => (
        'Pending',
        const Color(0xFFFFF3C4),
        const Color(0xFF7A5B00),
      ),
      BookingStatus.confirmed => (
        'Confirmed',
        AppColors.badge,
        AppColors.badgeText,
      ),
      BookingStatus.cancelled => ('Cancelled', AppColors.chip, AppColors.grey),
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: ShapeDecoration(
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 96,
              height: 96,
              child: AppImage(b.carImage, alignment: const Alignment(0, 0.65)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.carName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text(16, weight: medium),
                ),
                const SizedBox(height: 4),
                Text(
                  '${shortDate(b.start)} – ${shortDate(b.end)}',
                  style: text(13, color: AppColors.grey),
                ),
                if (note != null) ...[
                  const SizedBox(height: 4),
                  Text(note!, style: text(13, color: AppColors.grey)),
                ],
                const SizedBox(height: 4),
                Text(money(b.total), style: text(16, weight: semibold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: background,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(label, style: text(12, color: color)),
                    ),
                    for (final a in actions)
                      InkWell(
                        onTap: a.onTap,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          child: Text(
                            a.label,
                            style: text(
                              14,
                              weight: semibold,
                              color: a.danger
                                  ? AppColors.danger
                                  : AppColors.badgeText,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
