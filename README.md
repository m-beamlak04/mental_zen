# Mental Zen

## Team Roles

Mental Zen was developed as an individual project by me, Beamlak Mulugeta, under the team name The Solo Collective. 
I was responsible for planning, designing, implementing, testing, and documenting the application.

## Project Overview

Mental Zen is a mobile wellness journal designed to help users keep track of their moods and reflect on their daily 
experiences. The main goal is to provide a simple and private space where users can record how they feel, write journal 
entries, and better understand their mood patterns over time.

The app also allows users to explore wellness resources, set personal reminders, and receive reflection prompts based 
on their recent mood ratings.

Mental Zen uses Firebase to store and synchronize user data. The app is intended for personal reflection and wellness 
rather than medical diagnosis or advice.

## Features

- **Authentication:** Register and sign in using email and password or a Google account, with password reset support.
- **Home:** View today's mood and quickly access mood logging, journaling, and mood trends.
- **Mood Tracking:** Record or update a daily mood using a five-point scale with an optional note.
- **Journal:** Create, view, edit, and delete private journal entries with optional image attachments, draft recovery, 
and conflict handling.
- **Mood Trends:** View mood ratings, average mood, and general mood patterns over the past seven days.
- **Reflection AI:** Suggests journal prompts based on recent mood patterns without analyzing private journal content.
- **Wellness Resources:** Browse resources by category and save resources for later.
- **Settings:** Manage reminders, quiet hours, daily frequency limits, and privacy preferences, including the option to 
delete journal and mood data.

## Technologies Used

- **Flutter 3.47.2:** Used to build the app's user interface and screens.
- **Dart 3.13.2:** The programming language used to develop the app.
- **Firebase Authentication:** Used for account registration and login.
- **Cloud Firestore:** Used to store and synchronize application data.
- **Firebase Storage:** Used to store private journal image attachments.
- **Firebase Cloud Messaging:** Used to deliver reminders and general wellness notifications.
- **Cloud Functions:** Used to calculate mood summaries and manage scheduled reminders.
- **Firebase Remote Config:** Used to enable or disable Reflection AI while the app is running.
- **Firebase Analytics:** Used to track selected app interactions and mood logging completion.
- **Firebase Crashlytics:** Used to capture and report application crashes.
- **Flutter Secure Storage:** Used to preserve local journal drafts.

## Setup and Run Instructions

1. Install Flutter and set up an Android emulator or connect an Android device.
2. Clone the Mental Zen GitHub repository.
3. Open the project folder in IntelliJ IDEA, Android Studio, or VS Code.
4. Run `flutter pub get` from the project directory to install the dependencies.
5. Start the Android emulator or connect an Android device.
6. Run `flutter run` to launch the app.

Mental Zen uses the configured Firebase project. Users can create an account directly through the registration screen. 
An internet connection is required to access Firebase services.

To build the APK from source, run `flutter build apk --release`.

## APK Download

The tested Android APK is available through GitHub Releases.

[Download Mental Zen v1.0.0](https://github.com/m-beamlak04/mental_zen/releases/download/v1.0.0/app-release.apk)

Download the APK and install it on an Android device or emulator. Users can create an account through the registration screen.

## Data Storage and Security

Mental Zen uses Cloud Firestore to store user profiles, mood records, journal entries, wellness resources, bookmarks, 
and reminder information.

Firebase Storage is used for journal image attachments, while Flutter Secure Storage preserves local journal drafts.

Firestore and Storage security rules restrict access to private user data based on the authenticated user's account.

Additional information about the application architecture, data storage, and security is included in the project report.

## Featured AI Logic

Reflection AI uses a rule-based approach to suggest journal prompts based on mood ratings from the past seven days. 
When there is insufficient or invalid data, the app provides a general reflection prompt instead.

The feature was evaluated using 12 predefined mood history scenarios.

| Approach | Correct | Prompt Category Accuracy |
|---|---|---|
| Fixed Baseline | 5/12 | 41.67% |
| Reflection AI | 12/12 | 100% |

These results measure prompt category selection on the predefined test cases, not clinical accuracy. The feature does 
not analyze private journal text, mood notes, or images.

## Testing

Mental Zen was tested using an ARM64 Android emulator running Android 17 (API 37). Both debug and release builds were tested.

The following areas were tested:

- Authentication and account-based data isolation.
- Daily mood tracking and mood trend calculations.
- Journal management, image attachments, and draft recovery.
- Real-time synchronization and conflict handling.
- Wellness resource filtering and bookmarks.
- Reminder scheduling, quiet hours, and frequency limits.
- Reflection AI and live Remote Config updates.
- Privacy controls and data deletion.
- Application navigation and release APK functionality.

Run `flutter test` and `flutter analyze` from the project root.

To run the Cloud Functions tests using Node.js and npm:

```bash
cd functions
npm ci
node --test
cd ..
```

All 67 automated tests passed, including 31 Flutter tests and 36 Cloud Functions tests. Static analysis reported no 
errors or warnings, with three informational notices related to deprecated Firebase Messaging methods.

## Known Issues and Future Enhancements

**Known Issues**

- Three informational notices remain for deprecated Firebase Messaging methods.
- External wellness links launch, but webpage loading could not be fully verified during final emulator testing.

**Future Enhancements**

- Extend mood history beyond seven days.
- Allow local journal drafts to preserve unsaved image attachments.
- Improve reminders by checking whether the related daily activity has already been completed.
- Support personal reminders across multiple devices.

## Project Documentation

Additional documentation for Mental Zen includes:

- [Project Report](documentation/Project_Report.pdf): Covers the development process, application architecture, security, 
challenges, testing, and project reflection.
- [Final Presentation](documentation/Mental_Zen_The_Solo_Collective_Presentation.pptx): Includes the project overview, 
implementation, selected questions, and testing results.
- [Selected Questions](documentation/The_Solo_Collective_Project2_SelectedQuestions.pdf): Contains the four curated 
questions addressed during the presentation.
- [Reflection AI Evaluation](documentation/reflection_ai_evaluation.md): Documents the evaluation scenarios and results.
- [Supporting Screenshots](documentation/screenshots/): Includes evidence of Firebase integrations and application testing.
- [AI Usage Log](AI_Usage_Log.md): Documents how AI tools were used during the project.

ClickUp was used to organize development tasks, while GitHub was used for version control and tracking implementation 
progress.

## License

Mental Zen was developed as an individual academic project for the Mobile Development course at Georgia State University. 
No open-source license has been assigned to this project.
