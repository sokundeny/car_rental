import 'models.dart';

const _img = 'assets/images';

const sampleCars = <Car>[
  Car(
    id: 'lamborghini-revuelto',
    name: 'Lamborghini Revuelto',
    brand: 'Lamborghini',
    category: 'Luxury Supercar',
    image: '$_img/lambo_orange.jpg',
    gallery: [
      '$_img/lambo_gray.jpg',
      '$_img/lambo_orange.jpg',
      '$_img/lambo_night.jpg',
      '$_img/lambo_teal.jpg',
    ],
    pricePerDay: 299.50,
    discountPercent: 50,
    rating: 4.8,
    reviews: 100,
    topSpeed: 350,
    transmission: 'Automatic',
    fuel: 'Hybrid',
    popular: true,
    description:
        'The Lamborghini Revuelto is a groundbreaking plug-in hybrid supercar '
        'that marks Lamborghini’s transition into electrification. It pairs a '
        'naturally aspirated V12 with three electric motors and all-wheel '
        'drive, so it is as happy on a quiet city street as on an open road.',
  ),
  Car(
    id: 'mercedes-amg-gt',
    name: 'Mercedes-AMG GT',
    brand: 'Mercedes',
    category: 'Luxury Coupe',
    image: '$_img/mercedes_gt.jpg',
    pricePerDay: 249,
    rating: 4.8,
    reviews: 100,
    topSpeed: 310,
    transmission: 'Automatic',
    fuel: 'Petrol',
    popular: true,
    description:
        'The Mercedes-AMG GT is a front-engined sports coupe with a twin-turbo '
        'V8, a long bonnet and a low driving position. A comfortable cabin '
        'makes it a strong choice for longer weekend trips.',
  ),
  Car(
    id: 'ferrari-sf90',
    name: 'Ferrari SF90 Stradale',
    brand: 'Ferrari',
    category: 'Luxury Supercar',
    image: '$_img/ferrari.jpg',
    pricePerDay: 349,
    rating: 4.9,
    reviews: 86,
    topSpeed: 340,
    transmission: 'Automatic',
    fuel: 'Hybrid',
    popular: true,
    description:
        'The Ferrari SF90 Stradale combines a twin-turbo V8 with three '
        'electric motors. It can also cover short distances on electric power '
        'alone.',
  ),
  Car(
    id: 'tesla-model-s',
    name: 'Tesla Model S',
    brand: 'Tesla',
    category: 'Electric Sedan',
    image: '$_img/tesla.jpg',
    pricePerDay: 119,
    rating: 4.7,
    reviews: 142,
    topSpeed: 250,
    transmission: 'Automatic',
    fuel: 'Electric',
    description:
        'The Tesla Model S is a quiet, quick electric sedan with a long range, '
        'a large touchscreen and plenty of luggage space.',
  ),
  Car(
    id: 'bmw-5-series',
    name: 'BMW 5 Series',
    brand: 'BMW',
    category: 'Executive Sedan',
    image: '$_img/bmw.jpg',
    pricePerDay: 89,
    rating: 4.6,
    reviews: 173,
    topSpeed: 250,
    transmission: 'Automatic',
    fuel: 'Petrol',
    description:
        'The BMW 5 Series balances comfort and handling, with a refined cabin '
        'that suits business travel and family trips alike.',
  ),
  Car(
    id: 'honda-civic',
    name: 'Honda Civic',
    brand: 'Honda',
    category: 'Compact Sedan',
    image: '$_img/honda.jpg',
    pricePerDay: 49,
    rating: 4.5,
    reviews: 208,
    topSpeed: 200,
    transmission: 'Automatic',
    fuel: 'Petrol',
    description:
        'The Honda Civic is an easy-to-drive sedan with low fuel use, good '
        'visibility and a roomy back seat. Ideal for everyday driving.',
  ),
];

/// Pictures for the "Top Brands" row, in display order. A brand that is only in
/// the database is added after these, using one of its car photos.
const brandImages = <String, String>{
  'Tesla': '$_img/tesla.jpg',
  'BMW': '$_img/bmw.jpg',
  'Lamborghini': '$_img/lambo_teal.jpg',
  'Honda': '$_img/honda.jpg',
  'Ferrari': '$_img/ferrari.jpg',
};

/// Photos bundled with the app that owners can pick for a car.
const carPhotos = <String>[
  '$_img/tesla.jpg',
  '$_img/bmw.jpg',
  '$_img/honda.jpg',
  '$_img/mercedes_gt.jpg',
  '$_img/ferrari.jpg',
  '$_img/lambo_orange.jpg',
  '$_img/lambo_gray.jpg',
  '$_img/lambo_night.jpg',
  '$_img/lambo_teal.jpg',
];
