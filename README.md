# TravelMate

TravelMate is a Flutter app for planning trips. Each trip keeps its itinerary, packing list, budget and expenses, saved places with maps and directions, a parking spot, safety info, and reminders in one place.

CSCI 3101U Mobile Devices · Final Project Submission

**Group members:** Nabiha Shah, Selena Bradshaw, Firdous Hemani, Sruthika Kunapalan, Zoha Murtuza, Mariyam Sohail

## Submission contents

| Folder | What's inside |
| --- | --- |
| `code/` | The Flutter project |
| `report/` | Final project report (PDF) |
| `video/` | Demo video (MP4) |

## How to run

1. Install the Flutter SDK and start an Android emulator (or connect an Android phone).
2. Open the `code/` folder and run `flutter pub get`.
3. Add the API keys (see below).
4. Run `flutter run` and pick the Android device.
5. Allow notifications and location when Android asks.

Run the app on **Android**. Notifications and Google Maps do not work in Chrome.

### API keys

The keys are in the [TravelMate API keys doc](https://docs.google.com/document/d/1EFPI4Ot6vKcft36gDnRCSx0w7oayZ8c0h2X6pYyUuEE/edit?usp=drivesdk).

- **Google Maps key:** paste it into `android/app/src/main/AndroidManifest.xml` where it says `API_KEY_HERE`.
- **Routes API key:** paste it into `lib/config/secrets.dart`.

Without the keys the map shows a grey area and directions show an error, but the rest of the app works.

### Test account

- Email: `travelmate.test01@example.com`
- Password: `TravelTest123!`

You can also tap **Continue as guest** on the login screen.

### Services

- **Firebase** (Authentication and data storage) is already set up through `android/app/google-services.json` and `lib/firebase_options.dart`.
- **Google Maps SDK for Android** and **Google Routes API** need the keys above.

## Main features

- Login, registration and guest mode (Firebase Auth)
- My Trips home screen, Trip Dashboard and navigation drawer
- Create/edit trips with validation and date pickers
- Itinerary by day, with optional 30-minute activity reminders
- Packing list by category with progress
- Expenses with budget, total spent and remaining
- Places on Google Maps, add by address (geocoding), directions over HTTP (Routes API)
- Save your parking spot and get directions back to it
- Travel safety: trusted contacts and a daily check-in reminder
- Trip reminder notifications
- Dark mode in Settings

See `report/` for the full feature mapping, architecture diagram, testing and each member's contribution.

## Generative AI use

Claude (Anthropic) was used by Mariyam Sohail to help generate and explain code for the packing, expenses and notification features, to add file header comments, with Git/GitHub steps, and to draft the progress and final reports. Prompts asked it to build those parts from the team's task list and repo, and to draft the reports from the assignment instructions. Other members' AI use is listed in the report. Every member reviewed, tested and can explain the work they submitted.
