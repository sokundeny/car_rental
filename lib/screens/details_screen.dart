import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'booking_sheet.dart';
import 'chat_screens.dart';

class DetailsScreen extends StatefulWidget {
  const DetailsScreen({super.key, required this.car});

  final Car car;

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  int _photo = 0;
  bool _expanded = false;

  /// The live version of the car, so a price change shows up while it is open.
  Car _latest(AppState state) => (state.cars ?? const <Car>[]).firstWhere(
    (c) => c.id == widget.car.id,
    orElse: () => widget.car,
  );

  Future<void> _book() async {
    final car = _latest(AppScope.read(context));
    final booked = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BookingSheet(car: car),
    );
    if (booked == true && mounted) {
      showMessage(context, 'Booking request sent. See it in My Rents.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final car = _latest(state);
    final mine = car.ownerId.isNotEmpty && car.ownerId == state.user?.id;
    final removed =
        state.cars != null && !state.cars!.any((c) => c.id == car.id);
    final favorite = state.isFavorite(car);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _gallery(car, favorite, state),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 25, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(car.name, style: text(18, weight: semibold)),
                              const SizedBox(height: 7),
                              Text(
                                car.category,
                                style: text(16, color: AppColors.grey),
                              ),
                              if (car.ownerName.isNotEmpty) ...[
                                const SizedBox(height: 5),
                                Text(
                                  'Listed by ${car.ownerName}',
                                  style: text(14, color: AppColors.grey),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (car.discountPercent > 0)
                          Container(
                            height: 35,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.badge,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Text(
                              '-${car.discountPercent}%',
                              style: text(16, color: AppColors.badgeText),
                            ),
                          ),
                      ],
                    ),
                    if (car.ownerId.isNotEmpty && !mine && !removed) ...[
                      const SizedBox(height: 16),
                      PillButton(
                        label: 'Message Owner',
                        height: 44,
                        color: Colors.white,
                        borderColor: AppColors.border,
                        icon: const Icon(Icons.forum_outlined, size: 20),
                        textStyle: text(15, weight: medium, family: 'Inter'),
                        onPressed: () =>
                            openChat(context, Chat.about(car, state.user!)),
                      ),
                    ],
                    const SizedBox(height: 25),
                    Text('Specifications', style: text(16, weight: semibold)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _Spec(Icons.speed, '${car.topSpeed}km/h', 'Top Speed'),
                        const SizedBox(width: 17),
                        _Spec(
                          Icons.directions_car_filled,
                          car.transmission,
                          'Transmission',
                        ),
                        const SizedBox(width: 17),
                        _Spec(
                          car.fuel == 'Electric'
                              ? Icons.ev_station
                              : Icons.local_gas_station,
                          car.fuel,
                          'Fuel Type',
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text('Details', style: text(16, weight: semibold)),
                    const SizedBox(height: 12),
                    Text(
                      car.description,
                      maxLines: _expanded ? null : 3,
                      overflow: _expanded ? null : TextOverflow.ellipsis,
                      style: text(14, color: AppColors.grey, height: 1.25),
                    ),
                    InkWell(
                      onTap: () => setState(() => _expanded = !_expanded),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          _expanded ? 'Read Less' : 'Read More...',
                          style: text(14, weight: semibold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            minimum: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${money(car.pricePerDay)}/Day',
                        style: text(20, weight: semibold),
                      ),
                      const SizedBox(height: 4),
                      Text.rich(
                        TextSpan(
                          children: [
                            if (car.discountPercent > 0)
                              TextSpan(
                                text: money(car.priceBeforeDiscount),
                                style: const TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                            TextSpan(
                              text: car.discountPercent > 0
                                  ? ' excl. taxes & fees'
                                  : 'excl. taxes & fees',
                            ),
                          ],
                        ),
                        style: text(15, color: AppColors.grey),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 154,
                  child: PillButton(
                    label: removed
                        ? 'Unavailable'
                        : mine
                        ? 'Your Car'
                        : 'Book Now',
                    color: AppColors.amber,
                    textStyle: text(16, weight: semibold, family: 'Inter'),
                    onPressed: mine || removed ? null : _book,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _gallery(Car car, bool favorite, AppState state) {
    final photos = car.photos;
    return SizedBox(
      height: 469,
      child: Stack(
        children: [
          ClipRSuperellipse(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(44),
            ),
            child: PageView.builder(
              itemCount: photos.length,
              onPageChanged: (i) => setState(() => _photo = i),
              itemBuilder: (_, i) => Transform.scale(
                scale: 1.07,
                child: AppImage(
                  photos[i],
                  semanticLabel: '${car.name}, photo ${i + 1}',
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleButton(
                    tooltip: 'Back',
                    size: 40,
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Icon(Icons.chevron_left, size: 26),
                  ),
                  CircleButton(
                    tooltip: favorite ? 'Remove favorite' : 'Add favorite',
                    size: 40,
                    onPressed: () =>
                        runAction(context, () => state.toggleFavorite(car)),
                    child: Icon(
                      favorite
                          ? CupertinoIcons.heart_fill
                          : CupertinoIcons.heart,
                      size: 21,
                      color: favorite ? AppColors.danger : AppColors.navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (photos.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 20,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < photos.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      width: i == _photo ? 38 : 12,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(
                          alpha: i == _photo ? 1 : 0.5,
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Spec extends StatelessWidget {
  const _Spec(this.icon, this.value, this.label);

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      height: 127,
      padding: const EdgeInsets.all(12),
      decoration: ShapeDecoration(
        color: AppColors.chip,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: ShapeDecoration(
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFFCFCFCF)),
              ),
            ),
            child: Icon(icon, size: 27),
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, maxLines: 1, style: text(16, weight: medium)),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: text(14, color: AppColors.grey),
            ),
          ),
        ],
      ),
    ),
  );
}
