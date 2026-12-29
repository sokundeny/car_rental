class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.photo,
  });

  final String id;
  final String name;
  final String email;

  /// Asset path or https URL.
  final String? photo;
}

enum UserRole { customer, owner }

/// Per-user settings, stored at `users/{uid}` in Firestore.
class UserPrefs {
  const UserPrefs({
    this.location = 'United Arab Emirates',
    this.favorites = const {},
    this.role = UserRole.customer,
  });

  final String location;
  final Set<String> favorites;
  final UserRole role;

  UserPrefs copyWith({
    String? location,
    Set<String>? favorites,
    UserRole? role,
  }) => UserPrefs(
    role: role ?? this.role,
    location: location ?? this.location,
    favorites: favorites ?? this.favorites,
  );

  factory UserPrefs.fromMap(Map<String, dynamic> m) => UserPrefs(
    location: m['location'] as String? ?? 'United Arab Emirates',
    favorites: {...List<String>.from(m['favorites'] as List? ?? const [])},
    role: UserRole.values.asNameMap()[m['role']] ?? UserRole.customer,
  );

  Map<String, dynamic> toMap() => {
    'location': location,
    'favorites': favorites.toList(),
    'role': role.name,
  };
}

class Car {
  const Car({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.image,
    required this.pricePerDay,
    required this.topSpeed,
    required this.transmission,
    required this.fuel,
    required this.description,
    this.gallery = const [],
    this.discountPercent = 0,
    this.rating = 0,
    this.reviews = 0,
    this.popular = false,
    this.ownerId = '',
    this.ownerName = '',
  });

  final String id;
  final String name;
  final String brand;
  final String category;

  /// Asset path or https URL.
  final String image;
  final List<String> gallery;

  /// What the customer pays per day, after any discount.
  final double pricePerDay;
  final int discountPercent;
  final double rating;
  final int reviews;
  final int topSpeed;
  final String transmission;
  final String fuel;
  final String description;
  final bool popular;
  final String ownerId;
  final String ownerName;

  Car ownedBy(AppUser owner) =>
      copyWith(ownerId: owner.id, ownerName: owner.name);

  Car copyWith({String? id, String? ownerId, String? ownerName}) => Car.fromMap(
    id ?? this.id,
    {...toMap(), 'ownerId': ?ownerId, 'ownerName': ?ownerName},
  );

  List<String> get photos => gallery.isEmpty ? [image] : gallery;

  double get priceBeforeDiscount => discountPercent > 0 && discountPercent < 100
      ? pricePerDay / (1 - discountPercent / 100)
      : pricePerDay;

  factory Car.fromMap(String id, Map<String, dynamic> m) => Car(
    id: id,
    name: m['name'] as String? ?? '',
    brand: m['brand'] as String? ?? '',
    category: m['category'] as String? ?? '',
    image: m['image'] as String? ?? '',
    gallery: List<String>.from(m['gallery'] as List? ?? const []),
    pricePerDay: (m['pricePerDay'] as num? ?? 0).toDouble(),
    discountPercent: (m['discountPercent'] as num? ?? 0).toInt(),
    rating: (m['rating'] as num? ?? 0).toDouble(),
    reviews: (m['reviews'] as num? ?? 0).toInt(),
    topSpeed: (m['topSpeed'] as num? ?? 0).toInt(),
    transmission: m['transmission'] as String? ?? '',
    fuel: m['fuel'] as String? ?? '',
    description: m['description'] as String? ?? '',
    popular: m['popular'] as bool? ?? false,
    ownerId: m['ownerId'] as String? ?? '',
    ownerName: m['ownerName'] as String? ?? '',
  );

  Map<String, dynamic> toMap() => {
    'name': name,
    'brand': brand,
    'category': category,
    'image': image,
    'gallery': gallery,
    'pricePerDay': pricePerDay,
    'discountPercent': discountPercent,
    'rating': rating,
    'reviews': reviews,
    'topSpeed': topSpeed,
    'transmission': transmission,
    'fuel': fuel,
    'description': description,
    'popular': popular,
    'ownerId': ownerId,
    'ownerName': ownerName,
  };
}

enum BookingStatus { pending, confirmed, cancelled }

class Booking {
  const Booking({
    required this.id,
    required this.userId,
    required this.carId,
    required this.carName,
    required this.carImage,
    required this.start,
    required this.end,
    required this.pricePerDay,
    this.status = BookingStatus.pending,
    this.customerName = '',
    this.customerEmail = '',
    this.ownerId = '',
    this.ownerName = '',
  });

  final String id;
  final String userId;
  final String carId;
  final String carName;
  final String carImage;
  final DateTime start;
  final DateTime end;
  final double pricePerDay;
  final BookingStatus status;
  final String customerName;
  final String customerEmail;
  final String ownerId;
  final String ownerName;

  int get days => rentalDays(start, end);
  double get total => days * pricePerDay;

  /// Same car on at least one shared day. A car returned on a day can be rented
  /// again that day.
  bool overlaps(Booking other) =>
      carId == other.carId &&
      start.isBefore(other._freeFrom) &&
      other.start.isBefore(_freeFrom);

  DateTime get _freeFrom => DateTime(start.year, start.month, start.day + days);

  Booking copyWith({String? id, BookingStatus? status}) => Booking(
    id: id ?? this.id,
    userId: userId,
    carId: carId,
    carName: carName,
    carImage: carImage,
    start: start,
    end: end,
    pricePerDay: pricePerDay,
    status: status ?? this.status,
    customerName: customerName,
    customerEmail: customerEmail,
    ownerId: ownerId,
    ownerName: ownerName,
  );
}

/// A conversation between a customer and an owner about one car.
class Chat {
  const Chat({
    required this.customerId,
    required this.customerName,
    required this.ownerId,
    required this.ownerName,
    required this.carId,
    required this.carName,
    required this.carImage,
    this.lastMessage = '',
    this.lastSenderId = '',
    this.unreadBy = '',
    this.updatedAt,
  });

  /// The chat [customer] has about [car]. It is stored on the first message.
  Chat.about(Car car, AppUser customer)
    : this(
        customerId: customer.id,
        customerName: customer.name,
        ownerId: car.ownerId,
        ownerName: car.ownerName,
        carId: car.id,
        carName: car.name,
        carImage: car.image,
      );

  final String customerId;
  final String customerName;
  final String ownerId;
  final String ownerName;
  final String carId;
  final String carName;
  final String carImage;
  final String lastMessage;
  final String lastSenderId;

  /// The member who has not opened the latest message yet, or empty.
  final String unreadBy;
  final DateTime? updatedAt;

  /// Built from its parts so the same people and car always share one chat.
  /// The Firestore rules read the two members from it.
  String get id => '${customerId}_${ownerId}_$carId';

  bool hasMember(String userId) => userId == customerId || userId == ownerId;

  String otherId(String userId) => userId == customerId ? ownerId : customerId;

  String otherName(String userId) {
    final name = userId == customerId ? ownerName : customerName;
    if (name.isNotEmpty) return name;
    return userId == customerId ? 'Owner' : 'Customer';
  }

  Chat withLast(ChatMessage message) => _copy(
    lastMessage: message.text,
    lastSenderId: message.senderId,
    unreadBy: otherId(message.senderId),
    updatedAt: message.sentAt,
  );

  Chat asRead() => _copy(
    lastMessage: lastMessage,
    lastSenderId: lastSenderId,
    unreadBy: '',
    updatedAt: updatedAt,
  );

  Chat _copy({
    required String lastMessage,
    required String lastSenderId,
    required String unreadBy,
    required DateTime? updatedAt,
  }) => Chat(
    customerId: customerId,
    customerName: customerName,
    ownerId: ownerId,
    ownerName: ownerName,
    carId: carId,
    carName: carName,
    carImage: carImage,
    lastMessage: lastMessage,
    lastSenderId: lastSenderId,
    unreadBy: unreadBy,
    updatedAt: updatedAt,
  );
}

class ChatMessage {
  const ChatMessage({
    required this.senderId,
    required this.text,
    required this.sentAt,
  });

  final String senderId;
  final String text;
  final DateTime sentAt;
}

/// Days charged between two dates. Same-day rentals count as one day.
/// Uses UTC so a daylight-saving change cannot drop a day.
int rentalDays(DateTime start, DateTime end) {
  final d = DateTime.utc(
    end.year,
    end.month,
    end.day,
  ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
  return d < 1 ? 1 : d;
}
