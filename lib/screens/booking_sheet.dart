import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Pick dates, check the total, and send the booking. Pops true when booked.
class BookingSheet extends StatefulWidget {
  const BookingSheet({super.key, required this.car});

  final Car car;

  @override
  State<BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends State<BookingSheet> {
  late DateTimeRange _dates;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final today = DateUtils.dateOnly(DateTime.now());
    _dates = DateTimeRange(
      start: DateUtils.addDaysToDate(today, 1),
      end: DateUtils.addDaysToDate(today, 3),
    );
  }

  Future<void> _pickDates() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: DateUtils.addDaysToDate(today, 365),
      initialDateRange: _dates,
    );
    if (picked != null && mounted) setState(() => _dates = picked);
  }

  Future<void> _confirm() async {
    final state = AppScope.read(context);
    final car = widget.car;
    setState(() => _busy = true);
    final ok = await runAction(
      context,
      () => state.backend.createBooking(
        Booking(
          id: '',
          userId: state.user!.id,
          customerName: state.user!.name,
          customerEmail: state.user!.email,
          ownerId: car.ownerId,
          ownerName: car.ownerName,
          carId: car.id,
          carName: car.name,
          carImage: car.image,
          start: _dates.start,
          end: _dates.end,
          pricePerDay: car.pricePerDay,
        ),
      ),
    );
    if (!mounted) return;
    // On failure close too, so the error message is not hidden by the sheet.
    Navigator.pop(context, ok);
  }

  @override
  Widget build(BuildContext context) {
    final car = widget.car;
    final days = rentalDays(_dates.start, _dates.end);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Book ${car.name}', style: text(18, weight: semibold)),
            const SizedBox(height: 18),
            Material(
              color: AppColors.chip,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                leading: const Icon(Icons.calendar_month),
                title: Text(
                  '${shortDate(_dates.start)} – ${shortDate(_dates.end)}',
                  style: text(15, weight: medium),
                ),
                subtitle: Text(
                  'Tap to change dates',
                  style: text(13, color: AppColors.grey),
                ),
                onTap: _busy ? null : _pickDates,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${money(car.pricePerDay)} × $days ${days == 1 ? 'day' : 'days'}',
                    style: text(15, color: AppColors.grey),
                  ),
                ),
                Text(
                  money(days * car.pricePerDay),
                  style: text(20, weight: semibold),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Excludes taxes and fees. No payment is taken in the app.',
              style: text(13, color: AppColors.grey),
            ),
            const SizedBox(height: 20),
            PillButton(
              label: 'Confirm Booking',
              busy: _busy,
              onPressed: _confirm,
            ),
          ],
        ),
      ),
    );
  }
}
