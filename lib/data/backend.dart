import 'models.dart';

/// Everything the UI needs from a server. The screens only know this class, so
/// switching between demo data and Firebase never touches the UI.
abstract class Backend {
  Stream<AppUser?> get user;

  Future<void> signIn(String email, String password);
  Future<void> signUp(
    String name,
    String email,
    String password, {
    required UserRole role,
  });
  Future<void> signInWithGoogle();
  Future<void> signInWithApple();
  Future<void> resetPassword(String email);
  Future<void> signOut();

  Stream<List<Car>> cars();

  /// Adds the car when its id is empty, otherwise updates it.
  Future<void> saveCar(Car car);
  Future<void> deleteCar(String carId);

  Stream<UserPrefs> prefs(String userId);
  Future<void> savePrefs(String userId, UserPrefs prefs);

  /// Bookings a customer made.
  Stream<List<Booking>> bookings(String userId);

  /// Bookings on an owner's cars, or every booking when [ownerId] is null
  /// (admins only).
  Stream<List<Booking>> rentalRequests(String? ownerId);
  Future<void> createBooking(Booking booking);
  Future<void> setBookingStatus(String bookingId, BookingStatus status);

  /// Admins manage all cars and bookings (see FIREBASE_SETUP.md).
  Future<bool> isAdmin(String userId);
  Future<void> uploadSampleCars(AppUser owner);
}

/// An error with a message that is safe to show to the user.
class BackendException implements Exception {
  const BackendException(this.message);
  final String message;

  @override
  String toString() => message;
}
