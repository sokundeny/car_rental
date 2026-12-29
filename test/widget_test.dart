import 'package:car_rental/app_state.dart';
import 'package:car_rental/data/demo_backend.dart';
import 'package:car_rental/data/models.dart';
import 'package:car_rental/data/sample_cars.dart';
import 'package:car_rental/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<AppState> _start(
  WidgetTester tester, {
  Size size = const Size(440, 956),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final state = AppState(DemoBackend());
  await tester.pumpWidget(CarRentalApp(state: state));
  await tester.pumpAndSettle();
  return state;
}

Future<void> _login(WidgetTester tester, [String email = 'a@b.com']) async {
  await tester.enterText(find.byType(TextFormField).at(0), email);
  await tester.enterText(find.byType(TextFormField).at(1), 'secret1');
  await tester.ensureVisible(find.byKey(const Key('submit')));
  await tester.tap(find.byKey(const Key('submit')));
  await tester.pumpAndSettle();
}

void main() {
  test('rentalDays counts nights, minimum one', () {
    expect(rentalDays(DateTime(2027, 1, 1), DateTime(2027, 1, 1)), 1);
    expect(rentalDays(DateTime(2027, 1, 1), DateTime(2027, 1, 4)), 3);
    // Crosses the US and EU daylight-saving changes.
    expect(rentalDays(DateTime(2027, 3, 1), DateTime(2027, 4, 1)), 31);
  });

  test('Car survives a round trip through its map', () {
    final car = sampleCars.first;
    expect(Car.fromMap(car.id, car.toMap()).toMap(), car.toMap());
    expect(car.priceBeforeDiscount, 599);
  });

  testWidgets('login rejects bad input', (tester) async {
    await _start(tester);
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Use at least 6 characters'), findsOneWidget);
  });

  testWidgets('sign up uses the entered name', (tester) async {
    await _start(tester);
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Sok Dara');
    await tester.enterText(find.byType(TextFormField).at(1), 'a@b.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'secret1');
    await tester.ensureVisible(find.byKey(const Key('submit')));
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();
    expect(find.text('Sok Dara'), findsWidgets);
  });

  test('bookings overlap only on shared days of the same car', () {
    Booking b(String car, int from, int to) => Booking(
      id: '$car$from',
      userId: 'u',
      carId: car,
      carName: '',
      carImage: '',
      start: DateTime(2027, 1, from),
      end: DateTime(2027, 1, to),
      pricePerDay: 1,
    );
    expect(b('a', 1, 4).overlaps(b('a', 3, 6)), isTrue);
    expect(b('a', 1, 4).overlaps(b('a', 4, 6)), isFalse);
    expect(b('a', 1, 4).overlaps(b('b', 1, 4)), isFalse);
    expect(b('a', 4, 4).overlaps(b('a', 4, 4)), isTrue);
  });

  testWidgets('owner sign up, add, edit and delete a car', (tester) async {
    final state = await _start(tester);
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('List my car'));
    await tester.pumpAndSettle();
    for (final (i, v) in ['Sok Dara', 'sok@b.com', 'secret1'].indexed) {
      await tester.enterText(find.byType(TextFormField).at(i), v);
    }
    await tester.ensureVisible(find.byKey(const Key('submit')));
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();
    expect(state.isOwner, isTrue);
    expect(state.managedCars, isEmpty);

    await tester.tap(find.text('My Cars'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Car'));
    await tester.pumpAndSettle();
    Future<void> save() async {
      await tester.ensureVisible(find.byKey(const Key('save-car')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('save-car')));
      await tester.pumpAndSettle();
    }

    await save();
    expect(find.text('Required'), findsWidgets);
    expect(state.managedCars, isEmpty);
    for (final (label, v) in [
      ('Car name', 'Toyota Camry'),
      ('Brand', 'Toyota'),
      ('Category', 'Sedan'),
      (r'Price per day ($)', '45.5'),
      ('Top speed (km/h)', '210'),
      ('Description', 'Clean and comfortable.'),
    ]) {
      await tester.enterText(find.widgetWithText(TextFormField, label), v);
    }
    await save();
    final car = state.managedCars.single;
    expect((car.name, car.pricePerDay), ('Toyota Camry', 45.5));
    expect((car.ownerId, car.rating, car.popular), ('sok@b.com', 0, false));

    await tester.tap(find.text('Cars (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit Toyota Camry'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, r'Price per day ($)'),
      '50',
    );
    await save();
    expect(state.managedCars.single.pricePerDay, 50);
    await tester.tap(find.byTooltip('Delete Toyota Camry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(state.managedCars, isEmpty);
    expect(state.cars, hasLength(sampleCars.length));
  });

  testWidgets('owner confirms a request, a clashing one is refused', (
    tester,
  ) async {
    final state = await _start(tester);
    await _login(tester);
    final car = state.cars!.first;
    Future<void> book(int from, int to) => state.backend.createBooking(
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
        start: DateTime(2027, 1, from),
        end: DateTime(2027, 1, to),
        pricePerDay: car.pricePerDay,
      ),
    );
    await book(1, 4);
    await book(3, 6);
    expect(state.canManage, isFalse);
    await state.backend.signOut();
    await tester.pumpAndSettle();

    await _login(tester, 'owner@demo.com');
    expect(state.bookings, isEmpty);
    await tester.tap(find.text('My Cars'));
    await tester.pumpAndSettle();
    expect(find.text('Requests (2)'), findsOneWidget);
    await tester.tap(find.text('Confirm').first);
    await tester.pumpAndSettle();
    expect(find.text('Requests (1)'), findsOneWidget);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(
      find.text('This car is already booked on some of those dates.'),
      findsOneWidget,
    );
    expect(find.text('Requests (1)'), findsOneWidget);
  });

  testWidgets('admin manages every car, owner cannot book own car', (
    tester,
  ) async {
    final state = await _start(tester);
    await _login(tester, 'admin@demo.com');
    expect(state.admin, isTrue);
    expect(state.managedCars, hasLength(sampleCars.length));
    expect(find.text('Admin'), findsWidgets);
    await state.backend.signOut();
    await tester.pumpAndSettle();
    expect(state.admin, isFalse);
    await _login(tester, 'owner@demo.com');
    await tester.tap(find.text('Lamborghini Revuelto'));
    await tester.pumpAndSettle();
    expect(find.text('Your Car'), findsOneWidget);
    expect(find.text('Book Now'), findsNothing);
  });

  testWidgets('customer becomes an owner; small screens fit', (tester) async {
    final state = await _start(tester, size: const Size(320, 568));
    await _login(tester);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Rent Out My Car'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rent Out My Car'));
    await tester.pumpAndSettle();
    expect(state.isOwner, isTrue);
    await tester.tap(find.text('My Cars'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Car'));
    await tester.pumpAndSettle();
    expect(find.text('Car name'), findsOneWidget);
  });

  testWidgets('customer and owner chat about a car', (tester) async {
    final state = await _start(tester, size: const Size(320, 568));
    Future<void> send(String message) async {
      await tester.enterText(find.byKey(const Key('message-input')), message);
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
    }

    await _login(tester);
    final car = state.cars!.firstWhere((c) => c.id == 'lamborghini-revuelto');
    await tester.ensureVisible(find.text(car.name));
    await tester.pumpAndSettle();
    await tester.tap(find.text(car.name));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Message Owner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Message Owner'));
    await tester.pumpAndSettle();
    await send('   ');
    expect(state.chats, isEmpty);
    await send('Is it free on Friday?');
    expect(find.text('Is it free on Friday?'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Message'));
    await tester.pumpAndSettle();
    expect(find.textContaining('You: Is it free'), findsOneWidget);
    expect(state.unreadChats, 0);
    await state.backend.signOut();
    await tester.pumpAndSettle();

    await _login(tester, 'owner@demo.com');
    expect(state.unreadChats, 1);
    expect(find.bySemanticsLabel(RegExp('1 unread')), findsWidgets);
    await tester.tap(find.text('My Cars'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Messages'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('John Doe').last);
    await tester.pumpAndSettle();
    expect(state.unreadChats, 0);
    // A message that arrives while the chat is open counts as read.
    final chat = state.chats!.single;
    await state.backend.sendMessage(chat, 'a@b.com', 'Hello?');
    await tester.pumpAndSettle();
    expect(find.text('Hello?'), findsOneWidget);
    expect(state.unreadChats, 0);
    await send('Yes, it is.');
    expect(find.text('Yes, it is.'), findsOneWidget);
    expect(state.chats!.single.lastMessage, 'Yes, it is.');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await state.backend.signOut();
    await tester.pumpAndSettle();

    await _login(tester);
    expect(state.unreadChats, 1);
    await state.backend.signOut();
    await tester.pumpAndSettle();

    // Someone else sees none of it.
    await _login(tester, 'other@b.com');
    expect(state.chats, isEmpty);
  });

  testWidgets('brand filter and search narrow the list', (tester) async {
    await _start(tester);
    await _login(tester);
    expect(find.text('John Doe'), findsWidgets);
    expect(find.text('Popular Cars'), findsOneWidget);
    await tester.tap(find.text('Honda'));
    await tester.pumpAndSettle();
    expect(find.text('Honda Civic'), findsOneWidget);
    expect(find.text('Lamborghini Revuelto'), findsNothing);
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No cars found'), findsOneWidget);
  });

  testWidgets('favorite, book, cancel, log out', (tester) async {
    final state = await _start(tester);
    await _login(tester);
    await tester.tap(find.text('Lamborghini Revuelto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add favorite'));
    await tester.pumpAndSettle();
    expect(state.prefs.favorites, {'lamborghini-revuelto'});
    await tester.tap(find.text('Book Now'));
    await tester.pumpAndSettle();
    expect(find.text(r'$599'), findsWidgets);
    await tester.tap(find.text('Confirm Booking'));
    await tester.pumpAndSettle();
    expect(state.bookings.single.total, 599);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await tester.tap(find.text('My Rents'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel booking'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelled'), findsOneWidget);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Favorites (1)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Log Out'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back'), findsOneWidget);
  });

  testWidgets('no overflow on a small phone', (tester) async {
    await _start(tester, size: const Size(320, 568));
    await _login(tester);
    await tester.tap(find.text('See all').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lamborghini Revuelto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lamborghini Revuelto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book Now'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm Booking'), findsOneWidget);
  });
}
