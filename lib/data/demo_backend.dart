import 'dart:async';

import 'backend.dart';
import 'models.dart';
import 'sample_cars.dart';

const demoOwner = AppUser(
  id: 'owner@demo.com',
  name: 'Jane Smith',
  email: 'owner@demo.com',
);
const demoAdmin = AppUser(
  id: 'admin@demo.com',
  name: 'Mike Johnson',
  email: 'admin@demo.com',
);

/// In-memory backend used until Firebase is connected. Any email with a
/// password of 6+ characters signs in, and everything resets on restart.
///
/// owner@demo.com owns the sample cars, admin@demo.com is an admin, and every
/// other email is a customer unless it signed up as an owner.
class DemoBackend implements Backend {
  final _user = _Value<AppUser?>(null);
  final _cars = _Value<List<Car>>([
    for (final c in sampleCars) c.ownedBy(demoOwner),
  ]);
  final _bookings = _Value<List<Booking>>(const []);
  final _accounts = {demoOwner.id: demoOwner, demoAdmin.id: demoAdmin};
  final _prefs = {demoOwner.id: _Value(const UserPrefs(role: UserRole.owner))};
  final _chats = _Value<List<Chat>>(const []);
  final _messages = <String, _Value<List<ChatMessage>>>{};
  int _nextId = 1;

  _Value<UserPrefs> _prefsOf(String id) =>
      _prefs.putIfAbsent(id, () => _Value(const UserPrefs()));

  @override
  Stream<AppUser?> get user => _user.stream;

  @override
  Future<void> signIn(String email, String password) async {
    final id = email.toLowerCase();
    _user.value = _accounts.putIfAbsent(
      id,
      () => AppUser(id: id, name: 'John Doe', email: id),
    );
  }

  @override
  Future<void> signUp(
    String name,
    String email,
    String password, {
    required UserRole role,
  }) async {
    final id = email.toLowerCase();
    if (_accounts.containsKey(id)) {
      throw const BackendException('An account already exists for that email.');
    }
    _prefsOf(id).value = UserPrefs(role: role);
    _user.value = _accounts[id] = AppUser(id: id, name: name, email: id);
  }

  @override
  Future<void> signInWithGoogle() => signIn('google@demo.app', '');

  @override
  Future<void> signInWithApple() => signIn('apple@demo.app', '');

  @override
  Future<void> resetPassword(String email) async =>
      throw const BackendException(
        'Password reset emails work after Firebase is connected.',
      );

  @override
  Future<void> signOut() async => _user.value = null;

  @override
  Stream<List<Car>> cars() => _cars.stream;

  @override
  Future<void> saveCar(Car car) async => _cars.value = car.id.isEmpty
      ? [..._cars.value, car.copyWith(id: 'demo-car-${_nextId++}')]
      : [for (final c in _cars.value) c.id == car.id ? car : c];

  @override
  Future<void> deleteCar(String carId) async => _cars.value = [
    for (final c in _cars.value)
      if (c.id != carId) c,
  ];

  @override
  Stream<UserPrefs> prefs(String userId) => _prefsOf(userId).stream;

  @override
  Future<void> savePrefs(String userId, UserPrefs prefs) async =>
      _prefsOf(userId).value = prefs;

  @override
  Stream<List<Booking>> bookings(String userId) => _where((b) {
    return b.userId == userId;
  });

  @override
  Stream<List<Booking>> rentalRequests(String? ownerId) =>
      _where((b) => ownerId == null || b.ownerId == ownerId);

  Stream<List<Booking>> _where(bool Function(Booking) test) =>
      _bookings.stream.map((all) => all.where(test).toList());

  @override
  Future<void> createBooking(Booking booking) async => _bookings.value = [
    booking.copyWith(id: 'demo-${_nextId++}'),
    ..._bookings.value,
  ];

  @override
  Future<void> setBookingStatus(String bookingId, BookingStatus status) async =>
      _bookings.value = [
        for (final b in _bookings.value)
          b.id == bookingId ? b.copyWith(status: status) : b,
      ];

  _Value<List<ChatMessage>> _messagesOf(String chatId) =>
      _messages.putIfAbsent(chatId, () => _Value(const []));

  @override
  Stream<List<Chat>> chats(String userId) => _chats.stream.map(
    (all) => all.where((c) => c.hasMember(userId)).toList(),
  );

  @override
  Stream<List<ChatMessage>> messages(String chatId) =>
      _messagesOf(chatId).stream;

  @override
  Future<void> sendMessage(Chat chat, String senderId, String text) async {
    final message = ChatMessage(
      senderId: senderId,
      text: text,
      sentAt: DateTime.now(),
    );
    final messages = _messagesOf(chat.id);
    messages.value = [message, ...messages.value];
    _chats.value = [
      chat.withLast(message),
      for (final c in _chats.value)
        if (c.id != chat.id) c,
    ];
  }

  @override
  Future<void> markChatRead(String chatId) async => _chats.value = [
    for (final c in _chats.value) c.id == chatId ? c.asRead() : c,
  ];

  @override
  Future<bool> isAdmin(String userId) async => userId == demoAdmin.id;

  @override
  Future<void> uploadSampleCars(AppUser owner) async =>
      _cars.value = [for (final c in sampleCars) c.ownedBy(owner)];
}

/// A value whose stream starts with the current value.
class _Value<T> {
  _Value(this._value);

  final _changes = StreamController<T>.broadcast();
  T _value;

  T get value => _value;
  set value(T v) {
    _value = v;
    _changes.add(v);
  }

  Stream<T> get stream => Stream.multi((out) {
    out.add(_value);
    final sub = _changes.stream.listen(out.add);
    out.onCancel = sub.cancel;
  });
}
