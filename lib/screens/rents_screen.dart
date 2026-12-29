import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/booking_tile.dart';
import '../widgets/common.dart';

class RentsScreen extends StatelessWidget {
  const RentsScreen({super.key, required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final bookings = AppScope.of(context).bookings;
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Text('My Rents', style: text(22, weight: semibold)),
          ),
          Expanded(
            child: bookings.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      child: EmptyState(
                        icon: Icons.car_rental,
                        title: 'No rentals yet',
                        message: 'Cars you book will appear here.',
                        actionLabel: 'Browse cars',
                        onAction: onBrowse,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 130),
                    itemCount: bookings.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final b = bookings[i];
                      return BookingTile(
                        b,
                        note: b.ownerName.isEmpty
                            ? null
                            : 'Owner: ${b.ownerName}',
                        actions: [
                          if (b.status == BookingStatus.pending)
                            BookingAction(
                              'Cancel',
                              () => confirmCancel(context, b),
                              danger: true,
                            ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
