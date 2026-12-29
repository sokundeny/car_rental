import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/booking_tile.dart';
import '../widgets/common.dart';
import 'car_form_screen.dart';
import 'chat_screens.dart';

/// Owners manage their own cars and requests here. Admins manage everyone's.
class ManageScreen extends StatelessWidget {
  const ManageScreen({super.key});

  static void _openForm(BuildContext context, [Car? car]) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => CarFormScreen(car: car)));

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final cars = state.managedCars;
    final waiting = state.requests
        .where((b) => b.status == BookingStatus.pending)
        .length;

    return SafeArea(
      bottom: false,
      child: DefaultTabController(
        length: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      state.admin ? 'Admin' : 'My Cars',
                      style: text(22, weight: semibold),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Messages',
                    icon: UnreadBadge(
                      state.unreadChats,
                      child: const Icon(Icons.forum_outlined),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ChatsScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  PillButton(
                    label: 'Add Car',
                    height: 40,
                    icon: const Icon(Icons.add, size: 20),
                    textStyle: text(15, weight: medium, family: 'Inter'),
                    onPressed: () => _openForm(context),
                  ),
                ],
              ),
            ),
            TabBar(
              labelColor: AppColors.navy,
              unselectedLabelColor: AppColors.grey,
              indicatorColor: AppColors.yellow,
              dividerColor: AppColors.border,
              labelStyle: text(15, weight: semibold, family: 'Inter'),
              unselectedLabelStyle: text(15, family: 'Inter'),
              tabs: [
                Tab(text: waiting == 0 ? 'Requests' : 'Requests ($waiting)'),
                Tab(text: 'Cars (${cars.length})'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _requests(context, state),
                  _cars(context, state, cars),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _requests(BuildContext context, AppState state) {
    if (state.requests.isEmpty) {
      return const SingleChildScrollView(
        child: EmptyState(
          icon: Icons.inbox_outlined,
          title: 'No booking requests',
          message: 'When a customer books a car, you confirm it here.',
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 130),
      itemCount: state.requests.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final b = state.requests[i];
        return BookingTile(
          b,
          note: [
            b.customerName,
            b.customerEmail,
            if (state.admin && b.ownerName.isNotEmpty) 'Owner: ${b.ownerName}',
          ].where((s) => s.isNotEmpty).join('\n'),
          actions: [
            if (b.status == BookingStatus.pending) ...[
              BookingAction(
                'Confirm',
                () => runAction(context, () => state.confirmBooking(b)),
              ),
              BookingAction(
                'Reject',
                () => confirmCancel(
                  context,
                  b,
                  title: 'Reject this request?',
                  action: 'Reject request',
                ),
                danger: true,
              ),
            ],
            if (b.status == BookingStatus.confirmed)
              BookingAction(
                'Cancel',
                () => confirmCancel(context, b),
                danger: true,
              ),
          ],
        );
      },
    );
  }

  Widget _cars(BuildContext context, AppState state, List<Car> cars) {
    if (cars.isEmpty) {
      return SingleChildScrollView(
        child: EmptyState(
          icon: Icons.directions_car_outlined,
          title: 'No cars yet',
          message: 'Add a car so customers can book it.',
          actionLabel: 'Add a car',
          onAction: () => _openForm(context),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 130),
      itemCount: cars.length,
      separatorBuilder: (_, _) => const Divider(color: AppColors.border),
      itemBuilder: (_, i) {
        final car = cars[i];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(width: 64, height: 56, child: AppImage(car.image)),
          ),
          title: Text(car.name, style: text(16, weight: medium)),
          subtitle: Text(
            [
              '${money(car.pricePerDay)}/day',
              if (state.admin && car.ownerName.isNotEmpty) car.ownerName,
            ].join(' · '),
            style: text(14, color: AppColors.grey),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Edit ${car.name}',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _openForm(context, car),
              ),
              IconButton(
                tooltip: 'Delete ${car.name}',
                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                onPressed: () async {
                  final sure = await askToConfirm(
                    context,
                    title: 'Delete ${car.name}?',
                    message:
                        'Customers can no longer book it. '
                        'Existing bookings are kept.',
                    action: 'Delete',
                  );
                  if (sure && context.mounted) {
                    await runAction(
                      context,
                      () => state.backend.deleteCar(car.id),
                    );
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
