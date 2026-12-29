import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'backend.dart';
import 'models.dart';
import 'sample_cars.dart';

/// Firebase Authentication + Cloud Firestore.
///
/// Collections: `cars`, `bookings`, `users/{uid}`, `admins/{uid}`.
class FirebaseBackend implements Backend {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  Future<void>? _googleReady;

  // userChanges (not authStateChanges) also fires when the name is updated.
  @override
  Stream<AppUser?> get user => _auth.userChanges().map((u) {
    if (u == null) return null;
    final email = u.email ?? '';
    final name = u.displayName ?? '';
    return AppUser(
      id: u.uid,
      name: name.isNotEmpty ? name : email.split('@').first,
      email: email,
      photo: u.photoURL,
    );
  });

  @override
  Future<void> signIn(String email, String password) => _guard(
    () => _auth.signInWithEmailAndPassword(email: email, password: password),
  );

  @override
  Future<void> signUp(
    String name,
    String email,
    String password, {
    required UserRole role,
  }) => _guard(() async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = result.user!;
    await _db.collection('users').doc(user.uid).set({
      'role': role.name,
    }, SetOptions(merge: true));
    await user.updateDisplayName(name);
  });

  @override
  Future<void> signInWithGoogle() => _guard(() async {
    if (kIsWeb) {
      await _auth.signInWithPopup(GoogleAuthProvider());
      return;
    }
    await (_googleReady ??= GoogleSignIn.instance.initialize());
    final account = await GoogleSignIn.instance.authenticate();
    await _auth.signInWithCredential(
      GoogleAuthProvider.credential(idToken: account.authentication.idToken),
    );
  });

  @override
  Future<void> signInWithApple() => _guard(() async {
    final provider = AppleAuthProvider()
      ..addScope('email')
      ..addScope('name');
    if (kIsWeb) {
      await _auth.signInWithPopup(provider);
    } else {
      await _auth.signInWithProvider(provider);
    }
  });

  @override
  Future<void> resetPassword(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email));

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  @override
  Stream<List<Car>> cars() => _db
      .collection('cars')
      .snapshots()
      .map((s) => [for (final d in s.docs) Car.fromMap(d.id, d.data())]);

  @override
  Future<void> saveCar(Car car) => _guard(() async {
    final cars = _db.collection('cars');
    if (car.id.isEmpty) {
      await cars.add(car.toMap());
    } else {
      await cars.doc(car.id).update(car.toMap());
    }
  });

  @override
  Future<void> deleteCar(String carId) =>
      _guard(() => _db.collection('cars').doc(carId).delete());

  @override
  Stream<UserPrefs> prefs(String userId) => _db
      .collection('users')
      .doc(userId)
      .snapshots()
      .map((d) => UserPrefs.fromMap(d.data() ?? const {}));

  @override
  Future<void> savePrefs(String userId, UserPrefs prefs) => _guard(
    () => _db
        .collection('users')
        .doc(userId)
        .set(prefs.toMap(), SetOptions(merge: true)),
  );

  @override
  Stream<List<Booking>> bookings(String userId) =>
      _bookings(_db.collection('bookings').where('userId', isEqualTo: userId));

  @override
  Stream<List<Booking>> rentalRequests(String? ownerId) {
    final all = _db.collection('bookings');
    return _bookings(
      ownerId == null ? all : all.where('ownerId', isEqualTo: ownerId),
    );
  }

  // Sorted here rather than with orderBy so no composite index is needed.
  Stream<List<Booking>> _bookings(Query<Map<String, dynamic>> query) =>
      query.snapshots().map(
        (s) =>
            [for (final d in s.docs) _booking(d.id, d.data())]
              ..sort((a, b) => b.start.compareTo(a.start)),
      );

  @override
  Future<void> createBooking(Booking b) => _guard(
    () => _db.collection('bookings').add({
      'userId': b.userId,
      'customerName': b.customerName,
      'customerEmail': b.customerEmail,
      'ownerId': b.ownerId,
      'ownerName': b.ownerName,
      'carId': b.carId,
      'carName': b.carName,
      'carImage': b.carImage,
      'start': Timestamp.fromDate(b.start),
      'end': Timestamp.fromDate(b.end),
      'pricePerDay': b.pricePerDay,
      'status': BookingStatus.pending.name,
      'createdAt': FieldValue.serverTimestamp(),
    }),
  );

  @override
  Future<void> setBookingStatus(String bookingId, BookingStatus status) =>
      _guard(
        () => _db.collection('bookings').doc(bookingId).update({
          'status': status.name,
        }),
      );

  @override
  Future<bool> isAdmin(String userId) async =>
      (await _db.collection('admins').doc(userId).get()).exists;

  @override
  Future<void> uploadSampleCars(AppUser owner) => _guard(() {
    final batch = _db.batch();
    for (final car in sampleCars) {
      batch.set(_db.collection('cars').doc(car.id), car.ownedBy(owner).toMap());
    }
    return batch.commit();
  });

  Booking _booking(String id, Map<String, dynamic> m) => Booking(
    id: id,
    userId: m['userId'] as String,
    customerName: m['customerName'] as String? ?? '',
    customerEmail: m['customerEmail'] as String? ?? '',
    ownerId: m['ownerId'] as String? ?? '',
    ownerName: m['ownerName'] as String? ?? '',
    carId: m['carId'] as String,
    carName: m['carName'] as String? ?? '',
    carImage: m['carImage'] as String? ?? '',
    start: (m['start'] as Timestamp).toDate(),
    end: (m['end'] as Timestamp).toDate(),
    pricePerDay: (m['pricePerDay'] as num).toDouble(),
    status:
        BookingStatus.values.asNameMap()[m['status']] ?? BookingStatus.pending,
  );

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on GoogleSignInException catch (e) {
      throw BackendException(
        e.code == GoogleSignInExceptionCode.canceled
            ? 'Google sign-in was cancelled.'
            : 'Google sign-in failed: ${e.description ?? e.code.name}',
      );
    } on FirebaseException catch (e) {
      throw BackendException(switch (e.code) {
        'invalid-credential' ||
        'user-not-found' ||
        'wrong-password' => 'Email or password is incorrect.',
        'email-already-in-use' => 'An account already exists for that email.',
        'weak-password' => 'Please choose a stronger password.',
        'invalid-email' => 'That email address is not valid.',
        'operation-not-allowed' =>
          'This sign-in method is not enabled in the Firebase console.',
        'network-request-failed' ||
        'unavailable' => 'No connection. Check your internet and try again.',
        'permission-denied' =>
          'You do not have permission to do that. Check the Firestore rules.',
        'popup-closed-by-user' ||
        'web-context-canceled' => 'Sign-in was cancelled.',
        _ => e.message ?? 'Something went wrong (${e.code}).',
      });
    }
  }
}
