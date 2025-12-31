# 🌱 EcoLoop - Campus Circular Economy App

<div align="center">

> **"Scan. Recycle. Earn."** 

*Transform campus waste into rewards with AI-powered recycling*

[![Flutter](https://img.shields.io/badge/Flutter-3.6.0+-02569B?logo=flutter)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Firestore-FFCA28?logo=firebase)](https://firebase.google.com)
[![Gemini AI](https://img.shields.io/badge/Gemini-2.5%20Flash-4285F4?logo=google)](https://ai.google.dev)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

</div>

---

## 📖 Overview

**EcoLoop** is a gamified recycling rewards platform designed for campus sustainability initiatives. Students scan recyclable items using their phone camera, receive instant AI-powered classification via Google Gemini 2.5 Flash, and earn points toward a campus-wide leaderboard. Built with robust anti-exploitation measures to ensure fair play.

### ✨ Key Features

#### 🤖 AI-Powered Recycling
- **Gemini Vision API Integration** - Multi-item detection with unique educational facts
- **Smart Classification** - Identifies up to 5 items per scan across 6 material categories
- **Instant Feedback** - Real-time AI analysis with detailed results

#### 🔐 Security & Authentication
- **College Email Authentication** - Domain-restricted Google Sign-In (@smvec.ac.in)
- **Profile Completion** - Department and year tracking for campus insights
- **Differentiated Login** - Smart flow for new vs. returning users

#### 🛡️ Anti-Fraud Systems (Advanced 7-Layer Protection)
- **Perceptual Image Hashing** - 85% similarity detection catches re-scanned items
- **7-Day Duplicate Window** - Prevents re-scanning same items within a week
- **50-Image Comparison** - Checks against recent scans for thorough fraud prevention
- **Scan Cooldown** - 60-second timer between scans
- **Daily Limits** - Max 3 scans per day (aligned with daily achievements)
- **Point Caps** - Max 500 points/day, 100 points/scan
- **Item Limits** - Max 5 items per scan
- **Streak Validation** - 7-day consecutive scan tracking
- **Image Compression** - <10KB file size requirement

#### 🏆 Competitive Features
- **Three-Category Leaderboards:**
  - 🌍 Overall Campus Rankings
  - 🏢 Department Rankings (with Firestore composite indexing)
  - 👥 Friends-Only Rankings
- **Real-time Updates** - Firestore sync with proper loading states
- **Personal Stats Dashboard** - Track your environmental impact

#### 🎁 Rewards System
- **Coupon Redemption** - Earn random 1000-point coupons
- **Validity Tracking** - 7-day expiration with color-coded canteen icons
- **Expiry Notifications** - In-app reminders for coupons expiring tomorrow

#### 🏅 Achievements System
- **Daily Achievements (4):**
  - Early Bird - Complete 1 scan (+10 pts)
  - Getting Started - Complete 2 scans (+15 pts)
  - Daily Champion - Complete 3 scans (+30 pts)
  - Point Collector - Earn 30 points (+20 pts)
- **Monthly Achievements (5):**
  - Weekly Warrior - 7-day streak (+200 pts)
  - Century Club - 100 total points (+50 pts)
  - Eco Champion - 500 total points (+100 pts)
  - Scan Master - 30 total scans (+150 pts)
  - Social Butterfly - Add 5 friends (+75 pts)
- **Progress Tracking** - Visual progress bars for all achievements

#### 👥 Social Features
- **QR Friend System** - Share and scan profile QR codes
- **Friends List** - Track connections with point totals
- **Friends Leaderboard** - Compete with your network

#### 🔔 Notification System
- **Streak Reminders** - Daily notifications to maintain streaks
- **Coupon Expiry Alerts** - Warnings for coupons expiring tomorrow
- **Action Navigation** - Quick links to scan or rewards screens

#### 👤 Profile Management
- **Profile Photo Upload** - Change profile picture with Firebase Storage integration
- **Image Processing** - Auto-resize to 512x512, 85% quality compression
- **SMVEC Departments** - Complete list of 30+ departments across all schools
- **Clean Name Display** - Automatic removal of department abbreviations from names
- **Welcome Back Dialog** - Personalized greeting for returning users
- **Department & Year Tracking** - Campus-wide insights and categorization

#### 🎯 Additional Features
- **Streak Rewards** - +200 bonus points every 7 consecutive days
- **Educational Facts** - AI-generated unique facts for each scan
- **Material 3 Design** - Modern UI with lavender and coral orange theme
- **Responsive Navigation** - Bottom navigation with Impact as default tab

---

## 🚀 Quick Start

### Prerequisites

- **Flutter SDK** ^3.6.0 ([Install Flutter](https://docs.flutter.dev/get-started/install))
- **Firebase Project** with Authentication & Firestore enabled
- **Gemini API Key** ([Get yours here](https://aistudio.google.com))
- **Git** for version control

### Installation

1. **Clone the repository:**
   ```bash
   git clone https://github.com/Kirthidass/ecoloop.git
   cd ecoloop
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase:**
   
   - Create a Firebase project at [console.firebase.google.com](https://console.firebase.google.com)
   - Enable **Google Sign-In** in Authentication → Sign-in methods
   - Enable **People API** in Google Cloud Console
   - Create a **Cloud Firestore** database (start in test mode, then deploy rules)
   
   **For Web:**
   - Add your OAuth Client ID to `web/index.html`:
     ```html
     <meta name="google-signin-client_id" content="YOUR_CLIENT_ID.apps.googleusercontent.com">
     ```
   - Update Firebase config in `web/index.html` and `lib/main.dart`
   
   **For Android:**
   - Download `google-services.json` → place in `android/app/`
   
   **For iOS:**
   - Download `GoogleService-Info.plist` → place in `ios/Runner/`

4. **Deploy Firestore Security Rules & Indexes:**
   ```bash
   # Install Firebase CLI (if not already installed)
   npm install -g firebase-tools
   
   # Login to Firebase
   firebase login
   
   # Initialize Firebase (select Firestore)
   firebase init firestore
   
   # Deploy rules and indexes
   firebase deploy --only firestore
   ```
   
   **Note:** The composite index for department leaderboard (`department` + `totalPoints`) will take 2-5 minutes to build after deployment.

5. **Run the app:**
   ```bash
   # For web (Chrome)
   flutter run -d chrome --dart-define=GEMINI_API_KEY=your_api_key_here
   
   # For Android
   flutter run -d android --dart-define=GEMINI_API_KEY=your_api_key_here
   ```

---

## 📁 Project Structure

```
ecoloop/
├── lib/
│   ├── main.dart                      # App entry + Firebase initialization
│   ├── theme/
│   │   └── app_theme.dart             # Material 3 theme (Lavender + Orange)
│   ├── models/
│   │   ├── scan_result.dart           # Multi-item scan data model
│   │   ├── user_profile.dart          # User stats & streaks model
│   │   └── achievement_models.dart    # Daily & monthly achievements
│   ├── services/
│   │   ├── auth_service.dart          # Google OAuth + domain validation
│   │   ├── firestore_service.dart     # Atomic transactions & leaderboard
│   │   ├── gemini_vision_service.dart # AI waste classification + unique facts
│   │   ├── achievements_service.dart  # Achievement progress tracking
│   │   ├── friends_service.dart       # QR friend system
│   │   └── notification_service.dart  # Streak & coupon reminders
│   ├── screens/
│   │   ├── welcome_screen.dart        # 4-page onboarding for new users
│   │   ├── login_screen.dart          # Differentiated login flow
│   │   ├── home_screen.dart           # Bottom nav shell with notifications
│   │   ├── scan_screen.dart           # Camera capture + AI analysis
│   │   ├── stats_screen.dart          # Personal dashboard (Impact tab)
│   │   ├── leaderboard_screen.dart    # 3-category rankings
│   │   ├── rewards_screen.dart        # Coupons with expiry tracking
│   │   ├── achievements_screen.dart   # Achievement cards with progress
│   │   └── friends_screen.dart        # QR sharing & friends list
│   └── utils/
│       ├── cooldown_manager.dart      # 60-second anti-spam timer
│       ├── limits_manager.dart        # Daily caps enforcement (3 scans)
│       └── image_compressor.dart      # <10KB compression + MD5 hashing
├── web/
│   ├── index.html                     # Firebase & OAuth config
│   └── manifest.json                  # PWA metadata
├── firestore.rules                    # Database security rules
├── firestore.indexes.json             # Composite indexes (department+points)
├── firebase.json                      # Firebase configuration
├── pubspec.yaml                       # Dependencies
└── README.md                          # You are here!
```

---

## 🎮 How It Works

### 1️⃣ **Onboarding Flow**
- **New Users:** 4-page welcome screen explaining rules → profile completion (department/year)
- **Returning Users:** Direct login with welcome toast message
- Sign in with college Google account (@smvec.ac.in only)
- Auto-profile creation in Firestore with default stats

### 2️⃣ **Scanning Recyclables**
1. Navigate to Scan tab (60-second cooldown between scans)
2. Capture or upload an image of recyclable items
3. Image compressed to <10KB and hashed with MD5
4. Gemini AI analyzes and identifies items (up to 5 per scan)
5. Points awarded based on material type + unique educational fact
6. Daily limit: 3 scans (aligned with achievements)

### 3️⃣ **Earning Points & Achievements**

#### Point Values
| Material | Points per Item |
|----------|----------------|
| Plastic  | 10             |
| Paper    | 5              |
| Metal    | 15             |
| Glass    | 12             |
| E-Waste  | 25             |
| Organic  | 3              |

#### Daily Achievements (Reset 24h)
- **Early Bird:** 1 scan → +10 pts
- **Getting Started:** 2 scans → +15 pts  
- **Daily Champion:** 3 scans → +30 pts
- **Point Collector:** 30 points → +20 pts

#### Monthly Achievements (Reset 30 days)
- **Weekly Warrior:** 7-day streak → +200 pts
- **Century Club:** 100 total points → +50 pts
- **Eco Champion:** 500 total points → +100 pts
- **Scan Master:** 30 total scans → +150 pts
- **Social Butterfly:** 5 friends → +75 pts

### 4️⃣ **Social & Competitive Features**

#### Leaderboards (3 Categories)
1. **Overall Campus** - All users ranked by total points
2. **Department Rankings** - Filter by your department (requires profile completion)
3. **Friends Only** - Compete with your network

#### Friends System
- Generate your profile QR code
- Scan friend QR codes to connect
- View friends list with point totals
- Friends leaderboard updates in real-time

### 5️⃣ **Rewards System**
- Earn coupons worth 1000 points (random selection)
- 7-day validity period from redemption
- Color-coded canteen icons:
  - 🟢 Green - Valid (3+ days left)
  - 🟡 Yellow - Expiring soon (1-2 days)
  - 🔴 Red - Expires tomorrow
  - ⚫ Gray - Expired
- Expiry notifications on app launch

### 6️⃣ **Streak & Notification System**
- **7-Day Streaks:** +200 bonus points
- **Streak Reminders:** Daily notification if you haven't scanned
- **Coupon Alerts:** Notification for coupons expiring tomorrow
- Quick actions navigate to Scan or Rewards tabs

### 7️⃣ **Anti-Exploitation Protection**
✅ **Perceptual Image Hashing** - Detects similar photos, not just exact duplicates  
✅ **85% Similarity Threshold** - Catches re-photographed items from different angles  
✅ **7-Day Duplicate Window** - Prevents re-scanning same waste within a week  
✅ **50-Image Comparison** - Checks against recent scans thoroughly  
✅ **60-second Cooldown** - Timer between scans  
✅ **Max 3 scans per day** - Daily scan limit  
✅ **Max 500 points per day** - Point accumulation cap  
✅ **Max 100 points per scan** - Single scan limit  
✅ **Max 5 items per scan** - Item detection limit  
✅ **Streak Validation** - Consecutive day tracking

**How Duplicate Detection Works:**
- Resizes images to 32x32 pixels for comparison
- Calculates color distance using Euclidean formula
- Compares against last 50 images from past 7 days
- Even if you take a NEW photo of the SAME item, it's blocked!
- Allows legitimate recycling after 7 days (different items, similar appearance)

---

## 🔒 Security & Rules

### Domain Restriction
Only `@smvec.ac.in` emails can sign up. To change the domain, edit:

```dart
// lib/services/auth_service.dart
static const String allowedDomain = 'smvec.ac.in'; // Change this
```

### Firestore Rules
Located in `firestore.rules`:
- Users can read any profile but only write their own
- Transactions are user-scoped (uid filtering)
- Campus stats readable/writable by authenticated users

Deploy rules:
```bash
firebase deploy --only firestore:rules
```

---

## 🛠️ Tech Stack

| Category | Technology |
|----------|-----------|
| **Framework** | Flutter 3.6.0+ |
| **Language** | Dart |
| **UI** | Material 3, Custom Themes |
| **Backend** | Firebase (Auth + Firestore + Storage) |
| **AI** | Google Gemini 2.5 Flash |
| **Authentication** | Google OAuth 2.0 |
| **Storage** | Firebase Storage, SharedPreferences |
| **Image Processing** | Image package, Image Picker |
| **Camera** | Camera plugin |
| **Fraud Detection** | Perceptual Hashing, Pixel Comparison |

### Key Dependencies
```yaml
firebase_core: ^3.8.0
firebase_auth: ^5.3.3
cloud_firestore: ^5.5.0
firebase_storage: ^12.3.4
google_sign_in: ^6.2.2
google_generative_ai: ^0.4.6
camera: ^0.11.0+2
image: ^4.3.0
image_picker: ^1.0.7
crypto: ^3.0.6
shared_preferences: ^2.3.4
qr_flutter: ^4.1.0           # QR code generation
qr_code_scanner: ^1.0.1      # QR code scanning
google_fonts: ^6.2.1         # Outfit & Poppins fonts
```

---

## 🎨 Branding

- **Primary Color:** `#A57ACE` (Lavender)
- **Secondary Color:** `#FF8A65` (Coral Orange)
- **Typography:**
  - Headers: **Outfit** (Bold, 600)
  - Body: **Poppins** (Regular, Medium)
- **Theme:** Material 3 with gradient backgrounds

---

## 🐛 Troubleshooting

### Firebase & Authentication

**"FirebaseOptions cannot be null"**
- Ensure `web/index.html` has Firebase config
- Check `lib/main.dart` has `FirebaseOptions` for web platform

**"ClientID not set" (Google Sign-In)**
- Add OAuth client ID meta tag to `web/index.html`
- Enable People API in Google Cloud Console

**Firestore permission denied**
- Deploy rules: `firebase deploy --only firestore`
- Ensure user is authenticated before scanning

### Scanning & Anti-Fraud

**"Duplicate scan detected" error**
- Working as intended! Same image cannot be scanned twice
- Each image hash is stored permanently
- Scan a different item or angle

**"Please wait X seconds before scanning again"**
- 60-second cooldown is active between scans
- Prevents rapid-fire exploitation
- Timer resets after cooldown expires

**"Daily scan limit reached"**
- Max 3 scans per day (resets at midnight local time)
- Aligned with daily achievement structure
- Try again tomorrow to continue earning

**"Daily point limit reached"**
- Max 500 points per day cap enforced
- Prevents point farming
- Counter resets at midnight

### Leaderboards & Social

**Department leaderboard shows "Building index..."**
- Firestore composite index is being created
- First-time setup takes 2-5 minutes
- Check Firebase Console → Firestore → Indexes for status
- Ensure you've run `firebase deploy --only firestore`

**Department leaderboard shows "No users found"**
- Ensure your profile has department field set
- Other users need to complete profile (department + year)
- Check that you're not the only user in your department

**Friends leaderboard is empty**
- Scan friend QR codes from Friends tab
- Both users must be registered in the system
- Friends list updates in real-time once connected

**QR scanner not working**
- Grant camera permissions when prompted
- Ensure good lighting for QR code clarity
- Try repositioning QR code in camera frame

### Rewards & Achievements

**Coupons not appearing**
- Ensure you have 1000+ points to redeem
- Random coupon selection (8 different options)
- Check Rewards tab for active coupons

**Achievement progress not updating**
- Achievements update in real-time via Firestore streams
- Try refreshing the Achievements tab
- Check that scan was successful (not duplicate/limit exceeded)

**Notifications not showing**
- Notifications appear as in-app snackbars on Home tab load
- Streak reminder: Shows if last scan was >24h ago
- Coupon expiry: Shows if any coupon expires tomorrow

### Profile & Customization

**Profile photo upload fails**
- Enable Firebase Storage in Firebase Console
- Go to Firebase Console → Storage → Get Started
- Check browser permissions for file access
- Ensure image size is reasonable (<5MB recommended)

**Department not in dropdown list**
- All 30+ SMVEC departments are included
- Scroll through the complete list organized by category
- Includes Engineering, Management, Architecture, Arts & Science, Health Sciences

**Name shows department abbreviation (e.g., "John IT")**
- System automatically cleans common abbreviations (CSE, IT, ECE, etc.)
- If not removed, it may be part of the actual name
- Contact admin to update display name in Firebase Auth

### General Issues

**"Could not find a file named 'pubspec.yaml'"**
- Navigate to project root: `cd ecoloop`
- Ensure you're in the correct directory
- Run `flutter pub get`

**App crashes on scan**
- Verify Gemini API key is set correctly
- Check device camera permissions
- Ensure stable internet connection

**Points not syncing**
- Check internet connection
- Verify Firestore rules are deployed
- Look for errors in Firebase Console logs

---

## 📝 Environment Variables

Pass the Gemini API key at runtime:

```bash
flutter run --dart-define=GEMINI_API_KEY=AIzaSy...
```

**Security Note:** Never commit API keys to version control!

### Configuration Files Checklist

Before running, ensure these are configured:

- [ ] **web/index.html** - Firebase config + OAuth Client ID
- [ ] **lib/services/auth_service.dart** - Domain restriction (`allowedDomain`)
- [ ] **firestore.rules** - Security rules deployed
- [ ] **firestore.indexes.json** - Composite indexes deployed
- [ ] **Gemini API Key** - Passed via `--dart-define`

---

## 🎯 Feature Roadmap

### ✅ Completed
- AI waste classification with unique facts
- Advanced perceptual hashing anti-fraud (85% similarity, 7-day window)
- Three-category leaderboards with Firestore indexing
- Friends system with QR codes
- Rewards with expiry tracking
- 9 achievements (4 daily, 5 monthly) with progress bars
- Streak notifications and coupon expiry alerts
- Profile completion flow with 30+ SMVEC departments
- Profile photo upload with Firebase Storage
- Welcome back dialogs for returning users
- Clean name display (removes department abbreviations)
- Department-specific leaderboards

### 🚀 Future Enhancements
- [ ] Push notifications (FCM integration)
- [ ] Profile photo cropping/editing tools
- [ ] Weekly challenges with bonus rewards
- [ ] Waste impact calculator (CO2 saved, trees planted)
- [ ] Campus-wide sustainability dashboard
- [ ] Offline mode with sync
- [ ] Multi-language support (Tamil, Hindi, English)
- [ ] Admin dashboard for coupon management
- [ ] Recycling bin location map
- [ ] Team competitions (department vs department)
- [ ] Export personal stats as PDF/image
- [ ] Gamification badges and titles
- [ ] Social sharing of achievements

---

## 🤝 Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

---

## 📄 License

MIT License - see [LICENSE](LICENSE) for details

---

## 🙏 Acknowledgments

- **Google Gemini AI** for waste classification and educational facts
- **Firebase** for real-time backend infrastructure
- **Flutter Team** for the amazing framework
- **SMVEC Campus Community** for sustainability inspiration
- **QR Code Libraries** for friend system implementation

---

## 📊 Project Stats

- **30+ SMVEC Departments** across Engineering, Management, Architecture, Arts & Science, Health Sciences
- **9 Achievements** (4 daily + 5 monthly)
- **6 Material Types** classified by AI
- **3 Leaderboard Categories** for healthy competition
- **Advanced Anti-Fraud** with perceptual hashing (85% similarity detection)
- **7-Day Duplicate Window** prevents exploitation
- **50-Image Comparison** for thorough fraud checking
- **8 Coupon Options** with 7-day validity
- **60-Second Cooldown** between scans
- **3 Scans/Day Limit** aligned with achievements
- **1000-Point Rewards** for coupon redemption
- **Profile Photo Upload** with Firebase Storage
- **Welcome Back Dialogs** for personalized UX

---

<div align="center">

**Made with 💚 for a sustainable future**

[Report Bug](https://github.com/Kirthidass/ecoloop/issues) · [Request Feature](https://github.com/Kirthidass/ecoloop/issues)

</div>
