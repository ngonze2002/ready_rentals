# ReadyRentals 🏠

> **Digital rental marketplace for Kenya** — Find your home. Skip the walk.

Flutter + Firebase app connecting tenants and landlords across Nairobi and beyond.

---

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Mobile UI | Flutter 3.x (Dart) |
| Auth | Firebase Authentication (Phone OTP + Email) |
| Database | Cloud Firestore |
| Storage | Firebase Storage |
| Maps | Google Maps Flutter |
| State | Provider |
| Images | Cached Network Image + Image Picker |
| Messaging | Firebase Cloud Messaging |

---

## Project Structure

```
lib/
├── main.dart                          # App entry + routing
├── core/
│   ├── constants/app_constants.dart   # Routes, strings, Nairobi estates
│   ├── services/
│   │   ├── auth_service.dart          # Firebase Auth
│   │   ├── property_service.dart      # Firestore CRUD + search
│   │   ├── chat_service.dart          # Real-time messaging
│   │   └── app_provider.dart          # Central state (Provider)
│   └── theme/app_theme.dart           # Colors, text styles, theme
├── models/
│   ├── user_model.dart
│   ├── property_model.dart
│   └── chat_model.dart
├── features/
│   ├── auth/screens/
│   │   ├── splash_screen.dart
│   │   ├── login_screen.dart
│   │   ├── otp_verify_screen.dart
│   │   └── register_screen.dart
│   ├── home/screens/home_screen.dart
│   ├── property/screens/
│   │   ├── search_screen.dart
│   │   └── property_detail_screen.dart
│   ├── map/screens/map_view_screen.dart
│   ├── chat/screens/
│   │   ├── chat_screen.dart
│   │   └── chat_list_screen.dart
│   ├── favorites/screens/favorites_screen.dart
│   ├── landlord/screens/
│   │   ├── landlord_dashboard_screen.dart
│   │   ├── add_listing_screen.dart
│   │   └── boost_listing_screen.dart
│   └── profile/screens/
│       ├── profile_screen.dart
│       ├── edit_profile_screen.dart
│       └── notifications_screen.dart
└── widgets/common_widgets.dart        # Shared UI components
```

---

## Setup Instructions

### 1. Prerequisites

```bash
# Install Flutter SDK (3.x+)
flutter doctor

# Install Firebase CLI
npm install -g firebase-tools
firebase login
```

### 2. Clone and install

```bash
cd readyrentals
flutter pub get
```

### 3. Firebase project setup

1. Go to [Firebase Console](https://console.firebase.google.com)
2. Create a new project → name it **readyrentals**
3. Enable these services:
   - **Authentication** → Phone, Email/Password, Google
   - **Cloud Firestore** → Start in production mode
   - **Firebase Storage** → Default bucket
   - **Cloud Messaging** → Default

### 4. Add Android app to Firebase

1. In Firebase Console → Project Settings → Add app → Android
2. Package name: `com.readyrentals.app`
3. Download `google-services.json`
4. Place it in `android/app/google-services.json`

### 5. Google Maps setup

1. Go to [Google Cloud Console](https://console.cloud.google.com)
2. Enable **Maps SDK for Android** and **Maps SDK for iOS**
3. Create an API key → restrict to your app
4. Add to `android/app/src/main/AndroidManifest.xml`:

```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="YOUR_MAPS_API_KEY"/>
```

### 6. Android configuration

`android/app/build.gradle`:
```gradle
android {
    compileSdkVersion 34
    defaultConfig {
        applicationId "com.readyrentals.app"
        minSdkVersion 21
        targetSdkVersion 34
        multiDexEnabled true
    }
}

dependencies {
    implementation 'com.google.firebase:firebase-bom:32.7.0'
    implementation platform('com.google.firebase:firebase-bom:32.7.0')
}
```

`android/build.gradle`:
```gradle
buildscript {
    dependencies {
        classpath 'com.google.gms:google-services:4.4.0'
    }
}
```

`android/app/src/main/AndroidManifest.xml` — add permissions:
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
```

### 7. Deploy Firestore rules

```bash
firebase deploy --only firestore:rules
firebase deploy --only storage
```

### 8. Run the app

```bash
flutter run
```

---

## Firestore Collections

### `users/{uid}`
```json
{
  "fullName": "Amina Wanjiru",
  "phone": "+254712345678",
  "email": "amina@email.com",
  "role": "tenant",
  "isVerified": false,
  "photoUrl": null,
  "createdAt": "timestamp"
}
```

### `properties/{id}`
```json
{
  "landlordId": "uid",
  "landlordName": "John Kamau",
  "title": "Spacious 1-bedroom, Zimmerman",
  "rent": 12000,
  "deposit": 12000,
  "propertyType": "oneBedroom",
  "county": "Nairobi",
  "town": "Roysambu",
  "estate": "Zimmerman",
  "latitude": -1.2345,
  "longitude": 36.8765,
  "imageUrls": ["https://..."],
  "amenities": ["Running water", "Parking"],
  "status": "vacant",
  "isVerified": false,
  "isBoosted": false,
  "viewCount": 0,
  "createdAt": "timestamp"
}
```

### `chats/{id}` + `chats/{id}/messages/{msgId}`
```json
{
  "tenantId": "uid",
  "landlordId": "uid",
  "propertyId": "id",
  "lastMessage": "Is it still available?",
  "lastMessageAt": "timestamp",
  "unreadCount": 1
}
```

---

## Monetization Features

| Feature | Description | Price |
|---------|-------------|-------|
| Bronze Boost | 7-day top placement | KSh 500 |
| Silver Boost | 14-day top placement | KSh 800 |
| Gold Boost | 30-day + social promo | KSh 1,200 |
| Verified badge | Physical inspection | Custom |

---

## Build for Production

```bash
# Android APK
flutter build apk --release

# Android App Bundle (Play Store)
flutter build appbundle --release

# Run on physical device
flutter run --release
```

---

## Phase 2 Roadmap

- [ ] M-Pesa payment integration (Daraja API)
- [ ] AI property recommendations
- [ ] Tenant reviews & ratings
- [ ] 360° virtual tours
- [ ] SMS fallback for OTP
- [ ] Admin verification portal
- [ ] Multi-language support (Swahili)

---

*Built with ❤️ for Kenya 🇰🇪*
