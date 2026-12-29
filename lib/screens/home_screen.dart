import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../data/sample_cars.dart';
import '../theme.dart';
import '../widgets/car_card.dart';
import '../widgets/common.dart';

enum CarSort {
  recommended('Recommended'),
  priceLow('Price: low to high'),
  priceHigh('Price: high to low'),
  rating('Highest rated');

  const CarSort(this.label);
  final String label;
}

const _locations = [
  'United Arab Emirates',
  'Cambodia',
  'Singapore',
  'Thailand',
  'United Kingdom',
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  String? _brand;
  CarSort _sort = CarSort.recommended;
  bool _showAll = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Car> _visible(List<Car> cars) {
    final query = _search.text.trim().toLowerCase();
    final filtering = query.isNotEmpty || _brand != null;
    final result = [
      for (final c in cars)
        if ((filtering || _showAll || c.popular) &&
            (_brand == null || c.brand == _brand) &&
            '${c.name} ${c.brand} ${c.category}'.toLowerCase().contains(query))
          c,
    ];
    switch (_sort) {
      case CarSort.recommended:
        break;
      case CarSort.priceLow:
        result.sort((a, b) => a.pricePerDay.compareTo(b.pricePerDay));
      case CarSort.priceHigh:
        result.sort((a, b) => b.pricePerDay.compareTo(a.pricePerDay));
      case CarSort.rating:
        result.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return result;
  }

  static Map<String, String> _brands(List<Car> cars) {
    final available = {for (final c in cars) c.brand};
    return {
      for (final e in brandImages.entries)
        if (available.contains(e.key)) e.key: e.value,
      for (final c in cars)
        if (!brandImages.containsKey(c.brand)) c.brand: c.image,
    };
  }

  void _reset() => setState(() {
    _search.clear();
    _brand = null;
    _sort = CarSort.recommended;
    _showAll = true;
  });

  void _pickBrand(String brand) =>
      setState(() => _brand = _brand == brand ? null : brand);

  Future<void> _openSort() async {
    final picked = await showModalBottomSheet<CarSort>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Sort by', style: text(18, weight: semibold)),
            const SizedBox(height: 8),
            for (final s in CarSort.values)
              ListTile(
                title: Text(s.label),
                trailing: s == _sort ? const Icon(Icons.check) : null,
                selected: s == _sort,
                onTap: () => Navigator.pop(context, s),
              ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _sort = picked);
  }

  Future<void> _openBrands(Map<String, String> brands) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            children: [
              Text('All Brands', style: text(18, weight: semibold)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final e in brands.entries)
                    _BrandPill(
                      name: e.key,
                      image: e.value,
                      selected: e.key == _brand,
                      onTap: () => Navigator.pop(context, e.key),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _brand = picked);
  }

  void _openNotifications() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) {
      final bookings = AppScope.of(context).bookings;
      return SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 480),
          child: bookings.isEmpty
              ? const EmptyState(
                  icon: CupertinoIcons.bell,
                  title: 'No notifications',
                  message: 'Updates about your bookings will appear here.',
                )
              : ListView(
                  shrinkWrap: true,
                  children: [
                    for (final b in bookings)
                      ListTile(
                        leading: const Icon(Icons.directions_car_filled),
                        title: Text(switch (b.status) {
                          BookingStatus.pending => 'Booking request sent',
                          BookingStatus.confirmed => 'Booking confirmed',
                          BookingStatus.cancelled => 'Booking cancelled',
                        }),
                        subtitle: Text('${b.carName}, ${shortDate(b.start)}'),
                      ),
                  ],
                ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final cars = state.cars;
    final visible = _visible(cars ?? const []);
    final brands = _brands(cars ?? const []);
    final filtering = _brand != null || _search.text.trim().isNotEmpty;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  _header(state),
                  const SizedBox(height: 24),
                  _searchRow(),
                  const SizedBox(height: 19),
                  _SectionTitle(
                    'Top Brands',
                    onSeeAll: brands.isEmpty ? null : () => _openBrands(brands),
                  ),
                  const SizedBox(height: 15),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 119,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final e in brands.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: _BrandPill(
                        name: e.key,
                        image: e.value,
                        selected: e.key == _brand,
                        onTap: () => _pickBrand(e.key),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 19, 16, 15),
            sliver: SliverToBoxAdapter(
              child: _SectionTitle(
                filtering
                    ? 'Results (${visible.length})'
                    : _showAll
                    ? 'All Cars'
                    : 'Popular Cars',
                actionLabel: filtering
                    ? 'Clear'
                    : _showAll
                    ? 'Show less'
                    : 'See all',
                onSeeAll: () =>
                    filtering ? _reset() : setState(() => _showAll = !_showAll),
              ),
            ),
          ),
          if (state.error != null && cars == null)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.cloud_off,
                title: 'Could not load cars',
                message: state.error!,
                actionLabel: 'Try again',
                onAction: state.retry,
              ),
            )
          else if (cars == null)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (visible.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.search_off,
                title: 'No cars found',
                message: cars.isEmpty
                    ? 'There are no cars in the database yet.'
                    : 'Try another brand or search.',
                actionLabel: cars.isEmpty ? null : 'Show all cars',
                onAction: _reset,
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.separated(
                itemCount: visible.length,
                itemBuilder: (_, i) => CarCard(visible[i]),
                separatorBuilder: (_, _) => const SizedBox(height: 17),
              ),
            ),
          // Room to scroll the last card clear of the navigation bar.
          const SliverToBoxAdapter(child: SizedBox(height: 130)),
        ],
      ),
    );
  }

  Widget _header(AppState state) => Row(
    children: [
      if (state.user != null) UserAvatar(state.user!),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              state.user?.name ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text(18, weight: semibold, height: 1.2),
            ),
            PopupMenuButton<String>(
              tooltip: 'Change location',
              padding: EdgeInsets.zero,
              onSelected: (v) => runAction(context, () => state.setLocation(v)),
              itemBuilder: (_) => [
                for (final l in _locations)
                  PopupMenuItem(value: l, child: Text(l)),
              ],
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      state.prefs.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text(14, color: AppColors.grey, height: 1.5),
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    size: 18,
                    color: AppColors.grey,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: 10),
      CircleButton(
        tooltip: 'Notifications',
        borderColor: AppColors.border,
        onPressed: _openNotifications,
        child: Badge(
          isLabelVisible: state.bookings.isNotEmpty,
          backgroundColor: const Color(0xFFEB4335),
          smallSize: 7,
          child: const Icon(CupertinoIcons.bell, size: 21),
        ),
      ),
    ],
  );

  Widget _searchRow() {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(23),
      borderSide: const BorderSide(color: Color(0xFFE6E6E6)),
    );
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            style: text(14),
            decoration: InputDecoration(
              hintText: 'Search for cars or brands',
              hintStyle: text(14, color: AppColors.grey),
              isDense: true,
              constraints: const BoxConstraints(minHeight: 45, maxHeight: 45),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              filled: true,
              fillColor: AppColors.surface,
              prefixIcon: const Icon(
                CupertinoIcons.search,
                size: 21,
                color: AppColors.grey,
              ),
              prefixIconConstraints: const BoxConstraints(minWidth: 48),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => setState(_search.clear),
                    ),
              enabledBorder: border,
              focusedBorder: border.copyWith(
                borderSide: const BorderSide(color: AppColors.navy),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        CircleButton(
          tooltip: 'Sort cars',
          color: AppColors.surface,
          borderColor: const Color(0xFFE6E6E6),
          onPressed: _openSort,
          child: Icon(
            Icons.tune,
            size: 21,
            color: _sort == CarSort.recommended
                ? AppColors.grey
                : AppColors.navy,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(
    this.title, {
    this.onSeeAll,
    this.actionLabel = 'See all',
  });

  final String title;
  final VoidCallback? onSeeAll;
  final String actionLabel;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(title, style: text(16, weight: semibold)),
      ),
      if (onSeeAll != null)
        InkWell(
          onTap: onSeeAll,
          child: Row(
            children: [
              Text(actionLabel, style: text(14, color: AppColors.navIdle)),
              const Icon(
                Icons.chevron_right,
                size: 18,
                color: AppColors.navIdle,
              ),
            ],
          ),
        ),
    ],
  );
}

class _BrandPill extends StatelessWidget {
  const _BrandPill({
    required this.name,
    required this.image,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String image;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? AppColors.yellow : AppColors.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.yellow : const Color(0xFFE6E6E6),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 76,
          height: 119,
          child: Column(
            children: [
              const SizedBox(height: 9),
              ClipOval(
                child: SizedBox.square(dimension: 60, child: AppImage(image)),
              ),
              const SizedBox(height: 13),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(name, style: text(14, weight: medium)),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
