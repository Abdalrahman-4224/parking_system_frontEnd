# Parking Booking App — Documentation

## Overview

A **Flutter mobile app** for booking parking spots in Baghdad, Iraq. The UI is fully in **Arabic (RTL)**. Users can browse parking locations on a map, reserve spots, pay, and manage bookings.

---

## Tech Stack

| What | Tool/Library |
|------|-------------|
| Language | Dart |
| Framework | Flutter (Material Design 3) |
| Maps | `flutter_map` |
| HTTP requests | `http` |
| Local storage | `shared_preferences` |
| GPS | `geolocator` |
| QR Scanner | `mobile_scanner` |
| Notifications | `flutter_local_notifications` |
| Font | Google Fonts — Cairo (Arabic) |
| Login UI | `flutter_login` |

---

## Project Structure

```
lib/
├── main.dart                    ← App entry point
├── screens/                     ← All UI screens (12 total)
│   ├── splash_screen.dart
│   ├── login_screen.dart
│   ├── onboarding_screen.dart
│   ├── home_screen.dart         ← Main hub with bottom nav
│   ├── parking_map_screen.dart
│   ├── parking_detail_screen.dart
│   ├── booking_screen.dart
│   ├── payment_screen.dart
│   ├── ticket_screen.dart
│   ├── history_screen.dart
│   ├── notifications_screen.dart
│   └── profile_screen.dart
├── data/
│   ├── models/
│   │   ├── api_models.dart      ← User, Booking, ParkingLocation, ParkingSpot
│   │   └── notification_model.dart
│   ├── services/
│   │   ├── api_service.dart     ← All HTTP calls to backend
│   │   └── cached_tile_provider.dart
│   ├── utils/
│   │   └── parking_geometry_utils.dart  ← GeoJSON → map polygons
│   └── static/
│       ├── al_rubei_data.dart   ← GeoJSON for parking locations
│       ├── yarmouk_data.dart
│       ├── mansour_data.dart
│       └── hai_al_jamia_data.dart
└── utils/
    ├── constants.dart           ← API base URL
    ├── notification_service.dart
    └── location_service.dart
```

---

## Screens — What Each One Does

### 1. splash_screen.dart
- Shows for ~2 seconds on launch
- Checks if a token is saved locally
- Routes to **HomeScreen** (logged in) or **LoginScreen** (not logged in)

### 2. login_screen.dart
- Phone number + password login
- Also handles signup (creates new account)
- After login/signup → **OnboardingScreen**

### 3. onboarding_screen.dart
- 4-page welcome carousel shown only once after first login
- Skip or finish → **HomeScreen**

### 4. home_screen.dart
- The main hub. Has a **5-tab bottom navigation bar**:
  - Home (service cards)
  - History
  - QR Scan
  - Notifications (with unread badge)
  - Profile

### 5. parking_map_screen.dart
- Interactive map showing all parking locations
- 3 map style themes: Dark / Light / Voyager
- Tap a location → **ParkingDetailScreen**

### 6. parking_detail_screen.dart
- Shows a single parking lot on the map with GeoJSON spot visualization
- Search for a specific spot number
- Tap "Book" → **BookingScreen**

### 7. booking_screen.dart
- Select duration (1–24 hours)
- Enter vehicle plate number
- Price is auto-calculated (1000 IQD/hr)
- Confirm → **PaymentScreen**

### 8. payment_screen.dart
- Select payment method: Mastercard, Visa, or ZainCash
- Enter card details (for card payments)
- On success → **TicketScreen**

### 9. ticket_screen.dart
- Shows booking confirmation with all details
- Live countdown timer to expiry
- Option to extend the booking

### 10. history_screen.dart
- Lists all past and active bookings
- Shows summary stats

### 11. notifications_screen.dart
- Notifications feed from the backend
- Mark individual or all as read

### 12. profile_screen.dart
- View/edit name and phone number
- Shows total bookings count and loyalty points

---

## Navigation Flow

```
SplashScreen
├── [has token]  → HomeScreen
└── [no token]   → LoginScreen
                      └── OnboardingScreen → HomeScreen

HomeScreen (bottom tabs)
├── Home tab → ParkingMapScreen
│                 └── ParkingDetailScreen
│                       └── BookingScreen
│                             └── PaymentScreen
│                                   └── TicketScreen
├── History tab
├── QR Scan tab
├── Notifications tab
└── Profile tab
```

---

## Data Models

Defined in `lib/data/models/api_models.dart`:

```dart
User          { id, username, phoneNumber }
ParkingSpot   { id, spotNumber, status, hourlyRate }
ParkingLocation { id, name, address, totalSpots, availableSpots,
                  latitude, longitude, rating, spots, geoJson }
Booking       { id, spotNumber, startTime, endTime, totalAmount,
                status, vehicleNumber }
```

Local storage (SharedPreferences) keys:
- `token` — auth token
- `user_name`, `user_phone`, `user_id`

---

## Backend API

**Base URL:** `https://nahdataliraq.org/api/v1`

| Method | Endpoint | Description | Auth? |
|--------|----------|-------------|-------|
| POST | `/auth/login` | Login with phone + password | No |
| POST | `/auth/register` | Create new account | No |
| GET | `/locations` | Get all parking locations | No |
| POST | `/bookings` | Create a new booking | Yes |
| GET | `/bookings` | Get user's booking history | Yes |
| POST | `/bookings/{id}/extend` | Extend a booking | Yes |
| GET | `/notifications` | Get notifications | Yes |
| PATCH | `/notifications/{id}/read` | Mark one as read | Yes |
| PATCH | `/notifications/read-all` | Mark all as read | Yes |
| GET | `/users/profile` | Get profile | Yes |
| PATCH | `/users/profile` | Update profile | Yes |

All authenticated requests send: `Authorization: Bearer {token}`

All API calls live in `lib/data/services/api_service.dart`.

---

## Authentication Flow

1. On launch, SplashScreen reads the saved token from SharedPreferences
2. If token exists → go to HomeScreen
3. If not → go to LoginScreen
4. After login/signup, token and user info are saved locally
5. Logout clears all SharedPreferences and goes back to LoginScreen

---

## Parking Map & GeoJSON

- Parking spot positions are stored as **GeoJSON** in `lib/data/static/` (one file per parking location)
- The GeoJSON uses `LineString` geometry — each line segment represents a row of spots
- `lib/data/utils/parking_geometry_utils.dart` converts these into colored polygons rendered on the map
- Zone boundaries are rendered as a separate outline polygon

---

## Notifications

- When a booking is created, two **local notifications** are automatically scheduled:
  - A warning 5 minutes before expiry
  - An expiration notification at end time
- Handled by `lib/utils/notification_service.dart`

---

## Key Constants

| Constant | Value |
|----------|-------|
| Hourly rate | 1000 IQD |
| Duration options | 1, 2, 3, 4, 6, 8, 12, 24 hours |
| Payment methods | mastercard, visa, zaincash |
| Primary color | `#5B4DFF` (purple) |
| Language | Arabic (ar_AE), RTL |

---

## Where to Start When Adding Features

| Task | Files to touch |
|------|---------------|
| Add a new screen | Create in `lib/screens/`, add route in `home_screen.dart` or wherever you navigate from |
| Add a new API call | Add a method in `api_service.dart` |
| Change UI colors/theme | `main.dart` (ThemeData) |
| Add a new data field | Update model in `api_models.dart` + `fromJson` factory |
| Add a new parking location | Add GeoJSON file in `lib/data/static/`, reference it in `parking_map_screen.dart` |
| Add a notification | Use `NotificationService` in `lib/utils/notification_service.dart` |
| Change bottom nav tabs | Edit `home_screen.dart` |
