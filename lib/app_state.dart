import 'dart:async';

import 'package:flutter/widgets.dart';

import 'data/backend.dart';
import 'data/models.dart';

/// Live app data: listens to the backend and tells the UI when it changes.
class AppState extends ChangeNotifier {
  AppState(this.backend) {
    _userSub = backend.user.listen(_onUser, onError: _onError);
  }

  final Backend backend;

  bool ready = false;
  AppUser? user;
  bool admin = false;
  UserPrefs prefs = const UserPrefs();
  List<Booking> bookings = const [];

  /// Bookings this user manages: on their own cars, or all of them for admins.
  List<Booking> requests = const [];

  /// Null while loading.
  List<Chat>? chats;

  /// Kept apart from [error] so a chat problem does not affect other screens.
  bool chatsFailed = false;

  /// Null while loading.
  List<Car>? cars;
  String? error;

  late final StreamSubscription<AppUser?> _userSub;
  final List<StreamSubscription<Object?>> _dataSubs = [];
  StreamSubscription<List<Booking>>? _requestSub;
  bool _prefsLoaded = false;

  /// Chats with a message this user has not opened yet.
  int get unreadChats =>
      (chats ?? const <Chat>[]).where((c) => c.unreadBy == user?.id).length;

  bool get isOwner => prefs.role == UserRole.owner;

  /// Whether this user sees the tools for managing cars and bookings.
  bool get canManage => admin || isOwner;

  List<Car> get managedCars => [
    for (final c in cars ?? const <Car>[])
      if (admin || c.ownerId == user?.id) c,
  ];

  void _onUser(AppUser? next) {
    final changedAccount = next?.id != user?.id;
    user = next;
    ready = true;
    if (changedAccount) _reload();
    notifyListeners();
  }

  void _reload() {
    for (final s in _dataSubs) {
      s.cancel();
    }
    _dataSubs.clear();
    _requestSub?.cancel();
    _requestSub = null;
    _prefsLoaded = false;
    cars = null;
    chats = null;
    chatsFailed = false;
    bookings = const [];
    requests = const [];
    prefs = const UserPrefs();
    admin = false;
    error = null;

    final id = user?.id;
    if (id == null) return;
    _dataSubs.addAll([
      backend.cars().listen((v) {
        cars = v;
        error = null;
        notifyListeners();
      }, onError: _onError),
      backend.prefs(id).listen((v) {
        final roleChanged = v.role != prefs.role;
        prefs = v;
        _prefsLoaded = true;
        if (roleChanged) _watchRequests();
        notifyListeners();
      }, onError: _onError),
      backend.bookings(id).listen((v) {
        bookings = v;
        notifyListeners();
      }, onError: _onError),
      backend
          .chats(id)
          .listen(
            (v) {
              chats = v;
              chatsFailed = false;
              notifyListeners();
            },
            onError: (Object e) {
              debugPrint('Could not load chats: $e');
              chatsFailed = true;
              notifyListeners();
            },
          ),
    ]);
    unawaited(_checkAdmin(id));
  }

  void _watchRequests() {
    _requestSub?.cancel();
    _requestSub = null;
    requests = const [];
    if (!canManage) return;
    _requestSub = backend.rentalRequests(admin ? null : user!.id).listen((v) {
      requests = v;
      notifyListeners();
    }, onError: _onError);
  }

  Future<void> _checkAdmin(String id) async {
    try {
      final value = await backend.isAdmin(id);
      if (user?.id != id || !value) return;
      admin = true;
      _watchRequests();
      notifyListeners();
    } catch (e) {
      debugPrint('Admin check failed: $e');
    }
  }

  void _onError(Object e) {
    debugPrint('Backend error: $e');
    error = 'Could not load data. Check your connection and Firestore rules.';
    ready = true;
    notifyListeners();
  }

  void retry() {
    _reload();
    notifyListeners();
  }

  bool isFavorite(Car car) => prefs.favorites.contains(car.id);

  Future<void> toggleFavorite(Car car) {
    final next = {...prefs.favorites};
    if (!next.remove(car.id)) next.add(car.id);
    return _savePrefs(prefs.copyWith(favorites: next));
  }

  Future<void> setLocation(String location) =>
      _savePrefs(prefs.copyWith(location: location));

  Future<void> becomeOwner() =>
      _savePrefs(prefs.copyWith(role: UserRole.owner));

  /// Saving before the real settings arrive would overwrite them with defaults.
  Future<void> _savePrefs(UserPrefs next) async {
    if (!_prefsLoaded) {
      throw const BackendException('Still loading. Try again in a moment.');
    }
    await backend.savePrefs(user!.id, next);
  }

  /// Confirms a request unless the car is already taken on those dates.
  Future<void> confirmBooking(Booking booking) async {
    final clash = requests.any(
      (b) =>
          b.id != booking.id &&
          b.status == BookingStatus.confirmed &&
          b.overlaps(booking),
    );
    if (clash) {
      throw const BackendException(
        'This car is already booked on some of those dates.',
      );
    }
    await backend.setBookingStatus(booking.id, BookingStatus.confirmed);
  }

  @override
  void dispose() {
    _userSub.cancel();
    _requestSub?.cancel();
    for (final s in _dataSubs) {
      s.cancel();
    }
    super.dispose();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// For callbacks, where rebuilding on change is not wanted.
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
