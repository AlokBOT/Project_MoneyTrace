# MoneyTrace 💸

MoneyTrace is a premium, feature-packed Flutter application designed to simplify personal expense tracking, debt management, and bill splitting. It features a state-of-the-art **Auto-Reconciliation Engine** that listens to background UPI payment notifications and automatically updates debt ledgers, combined with a robust **Smart Split Engine** implementing the custom "Lock and Recalculate" algorithm.

Built with Flutter, Firebase, and Riverpod, the app is styled with a gorgeous, customizable AMOLED dark mode to provide a premium and modern user experience.

---

## 🚀 Key Features

### 1. 🤖 Background Auto-Reconciliation
* **Real-time SMS/Notification Interception**: Intercepts push notifications from major Indian UPI payment apps (PhonePe, Paytm, Google Pay, Super Money) using a background Android service.
* **Smart Regex Parsing**: Automatically extracts the sender's name and payment amount from notification text.
* **Automated Ledger Matching**: Matches incoming payment values against the user's **Whitelist** of trusted contacts and pending debts (within a 24-hour ledger window) to auto-mark debts as paid in Firestore.

### 2. 🧮 Smart Split Engine ("Lock & Recalculate")
* **Equal & Custom Splits**: Instantly splits bills equally among participants.
* **Lock & Recalculate Algorithm**: Allows users to manually adjust and **lock** specific amounts for individuals. The engine automatically locks the value and redistributes the remaining balance among unlocked participants.
* **Rounding Failsafes**: Rounds all balances to two decimal places, assigning any leftover rounding cents to the first unlocked participant to guarantee the total sum perfectly matches the bill.
* **Real-Time Validation**: Warns the user and disables the "Save" action if the locked amounts exceed the total bill.

### 3. 🎨 Premium AMOLED Dark Theme
* **Modern Typography & Layout**: Built on Google Fonts' Outfit typeface with clean, borderless list architectures.
* **Custom Accent Swatches**: Offers a custom theme controller allowing users to select their favorite accent color directly from the drawer (Neon Green, Electric Blue, Hot Pink, or Amber).
* **Micro-Animations**: Features smooth Slide/Fade entries for header cards, elastic scale animations for padlock toggles, and responsive state transitions.

### 4. 🔒 Cloud Firebase Backend
* **Secure Auth Gate**: User accounts are secured using Firebase Authentication and Google Sign-in.
* **Privacy-Scoped Collections**: Firestore rules and client services restrict reads/writes strictly to sub-collections nested under the authenticated user's unique identifier (`/users/{uid}/...`).
* **Offline Cache & Streams**: Leverages Firestore streams to provide real-time updates and seamless offline capabilities.

### 5. 👥 Group Templates & Contact Lookup
* **Contacts Integration**: Uses `flutter_contacts` to lookup phone contacts directly.
* **Smart Group Templates**: Analyzes the last 20 split transactions to suggest up to 5 of the most frequently/recently used splitting circles as one-tap group templates.

### 6. 📊 Reports & Sharing
* **Multi-Format Export**: Generates clean CSV ledgers and professional PDF receipt summaries filtered by custom date ranges.
* **Native System Sharing**: Shares reports instantly using native share sheets.

---

## 🛠 Tech Stack

* **Core Platform**: Flutter & Dart (SDK `^3.11.0`)
* **State Management**: Flutter Riverpod (`flutter_riverpod`, `riverpod_annotation`, `riverpod_generator`)
* **Database & Auth**: Firebase Auth, Cloud Firestore, Google Sign-In
* **Android Services**: `notification_listener_service` for background notification capturing
* **Contacts Access**: `flutter_contacts`
* **File Exporting**: `pdf`, `csv`, `path_provider`, `share_plus`
* **UI Elements**: `google_fonts`, `intl`, `permission_handler`

---

## 📂 Project Architecture

The codebase follows a modular feature-and-service-oriented folder structure under `lib/`:

```text
lib/
├── config/
│   ├── constants/       # AppConstants (UPI app package IDs, Regex, and defaults)
│   ├── routes/          # Navigation paths
│   └── theme/           # AppTheme configuration & color swatches
├── features/            # Feature-specific workflows and components
│   ├── auth/            # Auth gates & Google Login Screen
│   ├── dashboard/       # Main Home view with AMOLED dashboard & theme settings
│   ├── history/         # Tab logic for transactions
│   └── transaction/     # Bill input & Adjustment (Lock & Recalculate) UI
├── models/              # Immutable Data Models (Participant, Transaction, SplitUser, WhitelistContact)
├── providers/           # Riverpod state providers (Auth, Theme, Transactions, Splits)
├── screens/             # Multi-screen application flows
│   ├── add_split_screen.dart       # Interactive bill-splitting form
│   ├── split_details_screen.dart   # Interactive settlement view (checkboxes)
│   ├── history_screen.dart         # Historical splits and monthly summaries
│   └── main_screen.dart            # Bottom navigation layout
├── services/            # Core business & computation logic
│   ├── auth_service.dart                  # Google & Firebase Sign-In Wrapper
│   ├── contact_service.dart               # Native contacts aggregator
│   ├── export_service.dart                # CSV & PDF generation engines
│   ├── firestore_service.dart             # Queries scoped strictly under user UIDs
│   ├── notification_listener_service.dart # Background notification parser
│   ├── reconciliation_service.dart        # Whitelist matching mechanism
│   └── split_engine_service.dart          # Lock & Recalculate bill splitter
├── utils/               # App helper functions
└── widgets/             # Reusable UI elements (sheets, inputs, tiles)
```

---

## ⚙️ Getting Started

### 📋 Prerequisites
1. Install [Flutter SDK](https://docs.flutter.dev/get-started/install) (`>= 3.11.0`).
2. Set up an Android/iOS emulator or connect a physical debugging device.
3. Configure a Firebase Project and generate:
   * **Android**: `android/app/google-services.json`
   * **iOS**: `ios/Runner/GoogleService-Info.plist`

### 💻 Installation Steps
1. Clone this repository and navigate to the application folder:
   ```bash
   cd moneytrace/application
   ```

2. Retrieve Flutter dependencies:
   ```bash
   flutter pub get
   ```

3. Run code generation for serialization and state providers:
   ```bash
   flutter pub run build_runner build --delete-conflicting-outputs
   ```

4. Launch the application on your connected device:
   ```bash
   flutter run
   ```

### 🧪 Running Unit Tests
MoneyTrace is built using TDD principles. Run unit tests to verify the Split Engine's logic:
```bash
flutter test
```

---

## 🔒 Permissions & Security Requirements

To leverage full automation, the application requests the following Android permissions:
* **Notification Access**: Enabling this permission is required to allow the `NotificationListenerService` to process UPI messages.
* **Read Contacts**: Requested when fetching friends' details for split transactions.
* **Storage / Document Directory Access**: Required to download and save exported PDF/CSV reports.
