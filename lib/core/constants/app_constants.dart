class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String otpVerify = '/otp-verify';

  static const String home = '/home';
  static const String search = '/search';
  static const String propertyDetail = '/property-detail';
  static const String mapView = '/map-view';

  static const String favorites = '/favorites';

  static const String chat = '/chat';
  static const String chatList = '/chat-list';

  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
  static const String notifications = '/notifications';
  static const String notificationPreferences = '/notification-preferences';
  static const String locationSettings = '/location-settings';
  static const String appearance = '/appearance';
  static const String becomeALandlord = '/become_a_landlord';

  // Landlord
  static const String landlordDashboard = '/landlord-dashboard';
  static const String addListing = '/add-listing';
  static const String editListing = '/edit-listing';
  static const String listingAnalytics = '/listing-analytics';
  static const String boostListing = '/boost-listing';
  static const String paymentHistory  = '/payment-history';
  static const String helpCentre      = '/help-centre';
  static const String contactUs       = '/contact-us';
  static const String reportAFakeListing = '/report-a-fake-listing';
  static const String rateReadyRentals = '/rate-readyrentals';
}

class AppStrings {
  static const String appName = 'ReadyRentals';
  static const String tagline = 'Find your home. Skip the walk.';

  static const String kenyaCode = '+254';
  static const String currency = 'KSh';

  static const String mpesaBackendUrl = String.fromEnvironment(
    'MPESA_BACKEND_URL',
    defaultValue: 'https://readyrentals-admin-3blx.vercel.app',
  );

  // Firestore Collections
  static const String usersCollection = 'users';
  static const String propertiesCollection = 'properties';
  static const String chatsCollection = 'chats';
  static const String messagesCollection = 'messages';
  static const String favoritesCollection = 'favorites';
  static const String boostsCollection = 'boosts';

  // Storage folders
  static const String propertyImagesFolder = 'property_images';
  static const String profileImagesFolder = 'profile_images';
  static const String propertyVideosFolder = 'property_videos';

  // Nairobi estates
  static const List<String> nairobiEstates = [
    'Zimmerman',
    'Roysambu',
    'Kahawa West',
    'Kahawa Wendani',
    'Kasarani',
    'Mwiki',
    'Githurai',
    'Ruiru',
    'Thika Road',
    'Westlands',
    'Parklands',
    'Ngong Road',
    'Karen',
    'Langata',
    'South B',
    'South C',
    'Embakasi',
    'Donholm',
    'Utawala',
    'Kitengela',
    'Rongai',
    'Kikuyu',
    'Ruaka',
    'Kiambu Road',
    'Eastleigh',
    'Buruburu',
    'Umoja',
    'Kayole',
    'Komarock',
    'Pipeline',
    'Imara Daima',
    'Syokimau',
    'Athi River',
  ];

  static const List<String> counties = [
    'Baringo',
    'Bomet',
    'Bungoma',
    'Busia',
    'Elgeyo-Marakwet',
    'Embu',
    'Garissa',
    'Homa Bay',
    'Isiolo',
    'Kajiado',
    'Kakamega',
    'Kericho',
    'Kiambu',
    'Kilifi',
    'Kirinyaga',
    'Kisii',
    'Kisumu',
    'Kitui',
    'Kwale',
    'Laikipia',
    'Lamu',
    'Machakos',
    'Makueni',
    'Mandera',
    'Marsabit',
    'Meru',
    'Migori',
    'Mombasa',
    'Murang\'a',
    'Nairobi',
    'Nakuru',
    'Nandi',
    'Narok',
    'Nyamira',
    'Nyandarua',
    'Nyeri',
    'Samburu',
    'Siaya',
    'Taita-Taveta',
    'Tana River',
    'Tharaka-Nithi',
    'Trans Nzoia',
    'Turkana',
    'Uasin Gishu',
    'Vihiga',
    'Wajir',
    'West Pokot',
  ];

  static const List<String> propertyTypes = [
    'Single Room',
    'Bedsitter',
    'Studio',
    '1 Bedroom',
    '2 Bedroom',
    '3 Bedroom',
    '3+ Bedroom',
    'Shop',
    'Office',
  ];

  static const List<String> amenities = [
    'Running water',
    'Electricity',
    'WiFi',
    'Parking',
    '24hr security',
    'CCTV',
    'Balcony',
    'Furnished',
    'Generator',
    'Borehole water',
    'Garden',
    'Servant quarter',
  ];
}

class AppAssets {
  static const String logo = 'assets/images/logo.png';
  static const String splashBg = 'assets/images/splash_bg.png';

  static const String emptyFavorites =
      'assets/lottie/empty_favorites.json';
  static const String emptySearch =
      'assets/lottie/empty_search.json';
  static const String loadingDots =
      'assets/lottie/loading.json';
  static const String successCheck =
      'assets/lottie/success.json';

  static const String mapPin = 'assets/icons/map_pin.png';
}