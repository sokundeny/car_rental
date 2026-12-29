import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../data/sample_cars.dart';
import '../theme.dart';
import '../widgets/common.dart';

const _transmissions = ['Automatic', 'Manual'];
const _fuels = ['Petrol', 'Diesel', 'Hybrid', 'Electric'];

/// Adds a new car, or edits [car] when given.
class CarFormScreen extends StatefulWidget {
  const CarFormScreen({super.key, this.car});

  final Car? car;

  @override
  State<CarFormScreen> createState() => _CarFormScreenState();
}

class _CarFormScreenState extends State<CarFormScreen> {
  final _form = GlobalKey<FormState>();
  late final Car? _car = widget.car;
  late final _name = TextEditingController(text: _car?.name);
  late final _brand = TextEditingController(text: _car?.brand);
  late final _category = TextEditingController(text: _car?.category);
  late final _price = TextEditingController(
    text: _car == null ? '' : money(_car.pricePerDay).substring(1),
  );
  late final _discount = TextEditingController(
    text: '${_car?.discountPercent ?? 0}',
  );
  late final _speed = TextEditingController(
    text: _car == null ? '' : '${_car.topSpeed}',
  );
  late final _description = TextEditingController(text: _car?.description);
  late final _link = TextEditingController(
    text: (_car?.image.startsWith('http') ?? false) ? _car!.image : '',
  );
  late String _image = _car?.image ?? carPhotos.first;
  late String _transmission = _car?.transmission ?? _transmissions.first;
  late String _fuel = _car?.fuel ?? _fuels.first;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [
      _name,
      _brand,
      _category,
      _price,
      _discount,
      _speed,
      _description,
      _link,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  static String? _required(String? v) =>
      (v ?? '').trim().isEmpty ? 'Required' : null;

  static bool _isLink(String v) {
    final uri = Uri.tryParse(v);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  static FormFieldValidator<String> _number(num min, num max) => (v) {
    final n = num.tryParse((v ?? '').trim());
    return n == null || n < min || n > max ? 'Enter $min to $max' : null;
  };

  Future<void> _save() async {
    final invalid = _form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      await Scrollable.ensureVisible(
        invalid.first.context,
        alignment: 0.2,
        duration: const Duration(milliseconds: 250),
      );
      return;
    }
    final state = AppScope.read(context);
    final user = state.user!;
    final old = _car;
    final car = Car(
      id: old?.id ?? '',
      ownerId: old?.ownerId ?? user.id,
      ownerName: old?.ownerName ?? user.name,
      name: _name.text.trim(),
      brand: _brand.text.trim(),
      category: _category.text.trim(),
      image: _image,
      // The other photos show the old car, so drop them with the main photo.
      gallery: old != null && old.image == _image ? old.gallery : const [],
      pricePerDay: double.parse(_price.text.trim()),
      discountPercent: int.parse(_discount.text.trim()),
      topSpeed: int.parse(_speed.text.trim()),
      transmission: _transmission,
      fuel: _fuel,
      description: _description.text.trim(),
      rating: old?.rating ?? 0,
      reviews: old?.reviews ?? 0,
      popular: old?.popular ?? false,
    );
    setState(() => _busy = true);
    final ok = await runAction(context, () => state.backend.saveCar(car));
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      showMessage(context, old == null ? 'Car added.' : 'Car saved.');
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        _car == null ? 'Add Car' : 'Edit Car',
        style: text(18, weight: semibold, family: 'Inter'),
      ),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
    ),
    // Pinned here so messages appear above the button, not over it.
    bottomNavigationBar: SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: PillButton(
        key: const Key('save-car'),
        label: _car == null ? 'Add Car' : 'Save Changes',
        busy: _busy,
        onPressed: _save,
      ),
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: SizedBox(
                  height: 186,
                  child: AppImage(_image, alignment: const Alignment(0, 0.65)),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 60,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final photo in carPhotos)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Semantics(
                          button: true,
                          selected: photo == _image,
                          label: 'Use photo ${carPhotos.indexOf(photo) + 1}',
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _image = photo;
                              _link.clear();
                            }),
                            child: Container(
                              width: 60,
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  width: 2,
                                  color: photo == _image
                                      ? AppColors.yellow
                                      : Colors.transparent,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: AppImage(photo),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _field(
                'Or paste a photo link (https)',
                _link,
                keyboard: TextInputType.url,
                validator: (v) {
                  final link = (v ?? '').trim();
                  return link.isEmpty || _isLink(link)
                      ? null
                      : 'Enter a link that starts with https://';
                },
                onChanged: (v) => setState(() {
                  final link = v.trim();
                  if (_isLink(link)) {
                    _image = link;
                  } else if (_image.startsWith('http')) {
                    _image = carPhotos.first;
                  }
                }),
              ),
              _field('Car name', _name, validator: _required),
              _pair(
                _field('Brand', _brand, validator: _required),
                _field('Category', _category, validator: _required),
              ),
              _pair(
                _field(
                  r'Price per day ($)',
                  _price,
                  keyboard: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  format: RegExp(r'[0-9.]'),
                  validator: _number(1, 100000),
                ),
                _field(
                  'Discount (%)',
                  _discount,
                  keyboard: TextInputType.number,
                  format: RegExp(r'[0-9]'),
                  validator: _number(0, 90),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  'Enter the price customers pay after the discount.',
                  style: text(13, color: AppColors.grey),
                ),
              ),
              _field(
                'Top speed (km/h)',
                _speed,
                keyboard: TextInputType.number,
                format: RegExp(r'[0-9]'),
                validator: _number(1, 600),
              ),
              _pair(
                _select(
                  'Transmission',
                  _transmission,
                  _transmissions,
                  (v) => _transmission = v,
                ),
                _select('Fuel', _fuel, _fuels, (v) => _fuel = v),
              ),
              _field(
                'Description',
                _description,
                lines: 4,
                validator: _required,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  static Widget _pair(Widget a, Widget b) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: a),
      const SizedBox(width: 12),
      Expanded(child: b),
    ],
  );

  static InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.border),
    ),
  );

  Widget _field(
    String label,
    TextEditingController controller, {
    required FormFieldValidator<String> validator,
    TextInputType? keyboard,
    RegExp? format,
    int lines = 1,
    ValueChanged<String>? onChanged,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboard,
      inputFormatters: [
        if (format != null) FilteringTextInputFormatter.allow(format),
      ],
      minLines: lines,
      maxLines: lines,
      onChanged: onChanged,
      style: text(15, family: 'Inter'),
      decoration: _decoration(label),
    ),
  );

  Widget _select(
    String label,
    String value,
    List<String> options,
    ValueChanged<String> onChanged,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      style: text(15, family: 'Inter'),
      decoration: _decoration(label),
      items: [
        // Keep a value from the database even when it is not in our list.
        for (final o in {...options, value})
          DropdownMenuItem(value: o, child: Text(o)),
      ],
      onChanged: (v) => onChanged(v!),
    ),
  );
}
