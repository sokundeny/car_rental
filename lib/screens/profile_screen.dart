import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/car_card.dart';
import '../widgets/common.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;
    if (user == null) return const SizedBox.shrink();
    final favorites = [
      for (final Car c in state.cars ?? const [])
        if (state.isFavorite(c)) c,
    ];

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 32, 16, 130),
        children: [
          Center(child: UserAvatar(user, size: 92)),
          const SizedBox(height: 14),
          Text(
            user.name,
            textAlign: TextAlign.center,
            style: text(20, weight: semibold),
          ),
          const SizedBox(height: 4),
          Text(
            user.email,
            textAlign: TextAlign.center,
            style: text(14, color: AppColors.grey),
          ),
          const SizedBox(height: 10),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.chip,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                state.admin
                    ? 'Admin'
                    : state.isOwner
                    ? 'Car owner'
                    : 'Customer',
                style: text(13, weight: medium),
              ),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'Favorites (${favorites.length})',
            style: text(16, weight: semibold),
          ),
          const SizedBox(height: 12),
          if (favorites.isEmpty)
            Text(
              'Tap the heart on a car to save it here.',
              style: text(14, color: AppColors.grey),
            ),
          for (final car in favorites)
            Padding(
              padding: const EdgeInsets.only(bottom: 17),
              child: CarCard(car),
            ),
          const SizedBox(height: 28),
          if (!state.canManage) ...[
            PillButton(
              label: 'Rent Out My Car',
              onPressed: () async {
                if (await runAction(context, state.becomeOwner) &&
                    context.mounted) {
                  showMessage(context, 'You can now add cars in My Cars.');
                }
              },
            ),
            const SizedBox(height: 12),
          ],
          // Only while empty, so it can never overwrite edited cars.
          if (state.admin && (state.cars?.isEmpty ?? false)) ...[
            PillButton(
              label: 'Upload sample cars',
              onPressed: () async {
                final ok = await runAction(
                  context,
                  () => state.backend.uploadSampleCars(user),
                );
                if (ok && context.mounted) {
                  showMessage(context, 'Sample cars uploaded.');
                }
              },
            ),
            const SizedBox(height: 12),
          ],
          PillButton(
            label: 'Log Out',
            color: Colors.white,
            borderColor: AppColors.border,
            onPressed: () => runAction(context, state.backend.signOut),
          ),
        ],
      ),
    );
  }
}
