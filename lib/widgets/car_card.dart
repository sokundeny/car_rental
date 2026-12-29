import 'package:flutter/material.dart';

import '../data/models.dart';
import '../screens/details_screen.dart';
import '../theme.dart';
import 'common.dart';

class CarCard extends StatelessWidget {
  const CarCard(this.car, {super.key});

  final Car car;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    shape: RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(36),
      side: const BorderSide(color: AppColors.border),
    ),
    child: InkWell(
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => DetailsScreen(car: car))),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 186,
              child: Stack(
                children: [
                  ClipPath(
                    clipper: const _NotchClipper(),
                    child: AppImage(
                      car.image,
                      alignment: const Alignment(0, 0.65),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 90,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.yellow,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.north_east, size: 22),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 13),
            Text(
              car.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text(18, weight: medium),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.star_rounded,
                  color: AppColors.amber,
                  size: 20,
                ),
                const SizedBox(width: 5),
                Text(
                  car.reviews == 0 ? 'New' : car.rating.toStringAsFixed(1),
                  style: text(16, weight: medium),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    car.reviews == 0 ? '' : '(${car.reviews} Reviews)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text(14, color: AppColors.grey),
                  ),
                ),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text.rich(
                      TextSpan(
                        text: money(car.pricePerDay),
                        style: text(16, weight: medium),
                        children: [
                          TextSpan(
                            text: ' /day',
                            style: text(14, color: AppColors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Rounded photo with the bottom-right corner cut out for the arrow button.
class _NotchClipper extends CustomClipper<Path> {
  const _NotchClipper();

  @override
  Path getClip(Size size) {
    const r = 24.0, s = 12.0, notchW = 100.0, notchH = 50.0;
    final w = size.width, h = size.height;
    const outer = Radius.circular(r), small = Radius.circular(s);
    return Path()
      ..moveTo(r, 0)
      ..lineTo(w - r, 0)
      ..arcToPoint(Offset(w, r), radius: outer)
      ..lineTo(w, h - notchH - s)
      ..arcToPoint(Offset(w - s, h - notchH), radius: small)
      ..lineTo(w - notchW + s, h - notchH)
      ..arcToPoint(
        Offset(w - notchW, h - notchH + s),
        radius: small,
        clockwise: false,
      )
      ..lineTo(w - notchW, h - s)
      ..arcToPoint(Offset(w - notchW - s, h), radius: small)
      ..lineTo(r, h)
      ..arcToPoint(Offset(0, h - r), radius: outer)
      ..lineTo(0, r)
      ..arcToPoint(const Offset(r, 0), radius: outer)
      ..close();
  }

  @override
  bool shouldReclip(_NotchClipper oldClipper) => false;
}
