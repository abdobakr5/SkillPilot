# SkillPilot

**Navigate Your Code Journey** — A Flutter application built to help developers bridge skill gaps, sync their GitHub repositories, extract skills from their CVs, and follow structured career roadmaps and real-world projects.

---

## What Was Built (Features)

- **Splash & Interactive Onboarding**
  - Branded splash screen and a 3-slide onboarding experience showcasing **Interactive Roadmaps**, **Real-World Projects**, and **Skill Gap & Readiness**.
- **Authentication & Deep Linking**
  - Email/password registration and login, email confirmation, and forgot/reset password flows.
  - Social OAuth authentication via **Google** and **GitHub** with deep-link handling.
  - Automatic JWT access/refresh token persistence and transparent `401` token refresh via Dio interceptors.
- **3-Step Account Setup**
  - **Step 1 — Terms & Conditions:** Fetch and accept platform terms.
  - **Step 2 — Track Selection:** Choose an engineering career track.
  - **Step 3 — Profile & CV Extraction:** Complete profile details and upload a CV file to automatically extract skills via the backend.
- **GitHub Repositories Sync**
  - Fetch user repositories, trigger a GitHub sync, and mark repositories as featured.
- **Skill Gap & Readiness Analysis**
  - View the latest readiness and skill gap analysis and trigger on-demand analysis refreshes.
- **Roadmaps, Projects & Profile**
  - Dedicated screens for **Home**, **Roadmaps**, **Projects**, **Analysis**, **Profile**, and **Security & Privacy**.

---

## Tech Stack & Packages Used

### Core & Architecture
- **Flutter & Dart** (`sdk: ^3.11.5`) — Cross-platform UI with a custom Material dark theme (`AppTheme.darkTheme`).
- **Feature-First Clean Architecture** — Organized into `core/` and `features/` (`data`, `domain`, `presentation` layers).
- **[dartz](https://pub.dev/packages/dartz) (`^0.10.1`)** — Functional error handling using `Either<Failure, T>`.
- **[get_it](https://pub.dev/packages/get_it) (`^9.3.0`)** — Service locator for dependency injection (`lib/core/di/service_locator.dart`).

### State Management
- **[flutter_bloc](https://pub.dev/packages/flutter_bloc) (`^9.1.1`)** — Cubit-based state management (`AuthCubit`, `AnalysisCubit`).
- **[equatable](https://pub.dev/packages/equatable) (`^3.0.0`)** — Value equality for states and domain entities.

### Networking & Storage
- **[dio](https://pub.dev/packages/dio) (`^5.11.1`)** — HTTP client wrapped in `ApiConsumer` / `DioConsumer` with `AppInterceptors` (Bearer token injection & refresh-token retry) and `LogInterceptor`.
- **[flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) (`^11.2.0`)** — Encrypted storage for JWT access and refresh tokens.
- **[shared_preferences](https://pub.dev/packages/shared_preferences) (`^2.5.6`)** — Lightweight key-value caching via `CacheHelper`.

### Auth, Deep Linking & Utilities
- **[google_sign_in](https://pub.dev/packages/google_sign_in) (`^6.2.2`)** — Native Google Sign-In integration.
- **[flutter_web_auth_2](https://pub.dev/packages/flutter_web_auth_2) (`^5.1.0`)** — Web-based OAuth flow (GitHub OAuth).
- **[app_links](https://pub.dev/packages/app_links) (`^7.0.0`)** — Universal links and custom URI scheme handling (`DeepLinkService`).
- **[url_launcher](https://pub.dev/packages/url_launcher) (`^6.3.1`)** — Launching external URLs.
- **[file_picker](https://pub.dev/packages/file_picker) (`^13.1.0`)** — Selecting CV files for profile extraction.
- **[cupertino_icons](https://pub.dev/packages/cupertino_icons) (`^1.0.8`)** — iOS-style iconography.

### Testing & Code Quality
- **`flutter_test`** — Unit tests covering core utilities (`ErrorModel`, `JwtHelper`, extensions), data models, remote data sources, repositories, and cubits.
- **[flutter_lints](https://pub.dev/packages/flutter_lints) (`^6.0.0`)** — Recommended Dart & Flutter lint rules.

---

## Project Structure

```text
lib/
├── core/
│   ├── databases/       # CacheHelper (SharedPreferences) & SecureStorageHelper
│   ├── di/              # GetIt service locator
│   ├── errors/          # ErrorModel, Exceptions, Failures
│   ├── network/         # ApiConsumer, DioConsumer, AppInterceptors, EndPoints
│   ├── routes/          # AppRoutes & AppRouter
│   ├── services/        # DeepLinkService & AppIconService
│   ├── theme/           # AppColors, AppTextStyles, AppTheme
│   ├── utils/           # Constants, strings, extensions, JwtHelper
│   └── widgets/         # Reusable UI components (logo, dialogs, loaders)
├── features/
│   ├── analysis/        # Skill gap & readiness analysis (data + cubit + UI)
│   ├── auth/            # Auth (data + domain + cubit + OAuth + UI)
│   ├── home/            # Home dashboard
│   ├── onboarding/      # 3-slide onboarding flow
│   ├── profile/         # Profile & security/privacy screens
│   ├── projects/        # Real-world projects screen
│   ├── repositories/    # GitHub repositories data source & models
│   ├── roadmaps/        # Interactive roadmaps screen
│   ├── setup/           # 3-step account setup (terms, tracks, profile/CV)
│   └── splash/          # Splash screen
└── main.dart            # App entry point

test/
├── core/                # Unit tests for ErrorModel, JwtHelper, extensions
└── features/            # Unit tests for auth, analysis, repositories, setup
```

---

## Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (with Dart `^3.11.5`)
- An Android/iOS emulator, physical device, or desktop/web target

### Installation & Setup

1. **Clone the repository**
   ```bash
   git clone https://github.com/abdobakr5/SkillPilot.git
   cd SkillPilot
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure the API Base URL (optional)**
   Check `.env.example` for the expected `BASE_URL` variable. You can override the default backend URL at build/run time using `--dart-define`:
   ```bash
   flutter run --dart-define=BASE_URL=http://your-backend-url:8080
   ```

4. **Run the app**
   ```bash
   flutter run
   ```

5. **Run unit tests**
   ```bash
   flutter test
   ```
