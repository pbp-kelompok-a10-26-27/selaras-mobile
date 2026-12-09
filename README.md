<div align="center">

<img src="assets/images/logo.png" alt="SELARAS logo" width="96" />

# SELARAS Mobile

**Build, track and keep sustainable habits — a Flutter companion for the SELARAS platform.**

[![CI](https://github.com/pbp-kelompok-a10-26-27/selaras-mobile/actions/workflows/ci.yml/badge.svg)](https://github.com/pbp-kelompok-a10-26-27/selaras-mobile/actions/workflows/ci.yml)
[![CD](https://github.com/pbp-kelompok-a10-26-27/selaras-mobile/actions/workflows/cd.yml/badge.svg)](https://github.com/pbp-kelompok-a10-26-27/selaras-mobile/actions/workflows/cd.yml)
[![Latest release](https://img.shields.io/github/v/release/pbp-kelompok-a10-26-27/selaras-mobile?label=APK&logo=android&logoColor=white)](https://github.com/pbp-kelompok-a10-26-27/selaras-mobile/releases/latest)
![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart&logoColor=white)
![Backend](https://img.shields.io/badge/Django_REST_Framework-API_v1-092E20?logo=django&logoColor=white)

[Download the APK](https://github.com/pbp-kelompok-a10-26-27/selaras-mobile/releases/latest/download/selaras-mobile.apk) ·
[Backend repository](https://github.com/pbp-kelompok-a10-26-27/selaras-web) ·
[Live backend](https://steven-dyanizha-selaras-web.pws.cs.ui.ac.id) ·
[Documentation](#-documentation)

</div>

> [Link Figma](https://www.figma.com/design/ehFwOVTAobEXuoefdRIzAf/SELARAS?m=auto&t=sxvETIX5yQbqtG7z-6) |
> [Link SELARAS Mobile App Video Demo](https://drive.google.com/file/d/1sujB1XMQ8gvAp0vu12qVYcy5Jrxwrk9z/view?usp=sharing)



https://github.com/user-attachments/assets/fe3b1ffe-786c-4e5e-874c-342e49ef53db



SELARAS Mobile is a cross-platform app that guides people through everyday eco-friendly habits:
read short guides, join challenges and tick off their steps, share progress with the community,
fund local green initiatives and get help when stuck. It is the mobile client of the
[`selaras-web`](https://github.com/pbp-kelompok-a10-26-27/selaras-web) Django service and talks to it
through a versioned JSON API.

It is the second-half group project of **Platform-Based Programming (CSGE602022)**, Odd Semester
2026/2027, Faculty of Computer Science, Universitas Indonesia (Group A10).

## Table of contents

- [Screenshots](#-screenshots)
- [Features](#-features)
- [Architecture](#-architecture)
- [Getting started](#-getting-started)
- [Configuration](#-configuration)
- [Testing and quality](#-testing-and-quality)
- [CI/CD: from pull request to APK](#-cicd-from-pull-request-to-apk)
- [Contributing](#-contributing)
- [Roles and permissions](#-roles-and-permissions)
- [API overview](#-api-overview)
- [Documentation](#-documentation)
- [Team](#-team)
- [License](#-license)

## 📱 Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/beranda.png" width="210" alt="Beranda"/><br/><sub><b>Beranda</b><br/>search, quick access, what needs attention, trending</sub></td>
    <td align="center"><img src="docs/screenshots/feed.png" width="210" alt="Feed"/><br/><sub><b>Feed</b><br/>Instagram-style posts, composer bar</sub></td>
    <td align="center"><img src="docs/screenshots/composer.png" width="210" alt="Post composer"/><br/><sub><b>Post composer</b><br/>photos, counter, draft guard</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/challenge-todo.png" width="210" alt="Challenge TODO checklist"/><br/><sub><b>Challenge TODO</b><br/>steps to tick off with live progress</sub></td>
    <td align="center"><img src="docs/screenshots/celebration.png" width="210" alt="Appreciation screen"/><br/><sub><b>Appreciation</b><br/>confetti and a kind word after each step</sub></td>
    <td></td>
  </tr>
</table>

<sub>Screens are rendered from the widget tests' fake data, so names and numbers are samples.
Headings use the Transcity display face at runtime; the screenshots use the bundled body face.</sub>

## ✨ Features

| Area | What you can do |
| :--- | :--- |
| **Beranda** (home) | Global search with debounce across tasks, articles and challenges · quick access to every module · "Perlu kamu cek" reminders · trending feeds, articles, challenges and donations (3–5 each) · suggestions tuned to your profile |
| **Personalization** | A short, optional flow right after sign-up (photo, gender, age, profession, interests) with a live preview card of how you will appear |
| **Articles** | Catalog with category, tag and keyword filters · reader mode · reading history · author tools for editors |
| **Challenges** | Daily check-ins and streaks · activity-tracked goals · **TODO checklists per challenge** with an animated appreciation screen · badges · leaderboard · weather advice for outdoor challenges |
| **Feed** | Instagram/Twitter-style posts with multi-photo swipe, double-tap like, optimistic likes · composer page · Twitter-style comments with replies |
| **Donations** | Campaign catalog with progress · multi-step donation with payment proof upload · donor wall · history |
| **Help desk** | Tickets with priority, conversation thread, FAQ |
| **Accounts** | Register, sign in, reset password, profile, avatar crop, badge showcase; token kept in secure storage |
| **Admin** | Dashboard of what is waiting and weekly numbers · users, tickets, challenges, badges, community goals and feed moderation |

Design follows the SELARAS design system (tokens, Plus Jakarta Sans / Transcity, Material 3) and
Shneiderman's eight golden rules. All UI text is Bahasa Indonesia in a friendly, everyday tone.

## 🏗️ Architecture

The app is **feature-first**: each domain owns its screens, state and data layer, and only shared
infrastructure lives in `core/`.

```mermaid
flowchart LR
    subgraph App["selaras-mobile (Flutter)"]
        UI["Screens and widgets"] --> State["Controllers (ChangeNotifier)"]
        State --> Data["API classes (injectable http.Client)"]
        Core["core/: theme, widgets, navigation, constants"]
        UI --- Core
    end
    Data -- "JSON over HTTPS, DRF token" --> API["selaras-web: /api/v1/..."]
    API --> DB[("Database")]
    Data -. "tests" .-> Fake["MockClient fakes"]
```

```text
lib/
├── core/                    # theme, shared widgets, navigation, constants, utils
└── features/
    ├── accounts/            # auth, profile, avatar, badges
    ├── personalization/     # post-registration flow and live preview
    ├── home/                # Beranda, global search, trending
    ├── articles/            # catalog, reader, editor
    ├── challenges/          # challenges, check-ins, TODO checklist, badges
    ├── feed/                # posts, composer, comments
    ├── donations/           # campaigns, donations, donor wall
    ├── helpdesk/            # tickets and conversations
    ├── notifications/       # inbox and unread count
    └── dashboard/           # admin dashboard
test/                        # mirrors lib/, with fakes in test/support/
docs/                        # PRD, architecture, design system, API integration
```

**Conventions**

- API classes take an injectable `http.Client`, so tests never touch a network.
- State is a small `ChangeNotifier` per screen; sessions come from `AuthScope`.
- Navigation uses named routes (`AppRoutes`) with a bottom bar for top-level tabs; every other page has a back arrow.
- Mutations that can fail (likes, TODO ticks) update the UI first and roll back with a message.
- Tests come first (TDD); see [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

## 🚀 Getting started

**Prerequisites:** Flutter **3.47+** (Dart 3.13+), Android Studio with an Android SDK (or Chrome), Git.

```bash
git clone https://github.com/pbp-kelompok-a10-26-27/selaras-mobile.git
cd selaras-mobile
flutter pub get
flutter run                      # pick a connected device or emulator
```

By default the app expects a backend on your own machine (`10.0.2.2:8000` inside the Android
emulator, `127.0.0.1:8000` elsewhere). To run the backend, follow the
[`selaras-web`](https://github.com/pbp-kelompok-a10-26-27/selaras-web) README, then:

```bash
python manage.py migrate
python manage.py seed_demo       # demo accounts, challenges with TODO steps, feed posts
python manage.py runserver
```

Point the app at the live service instead, or at a phone on your network, with a build-time define:

```bash
flutter run --dart-define=API_BASE_URL=https://steven-dyanizha-selaras-web.pws.cs.ui.ac.id
```

Other targets: `flutter run -d chrome` for the web build.

## ⚙️ Configuration

| Setting | Where | Default | Purpose |
| :--- | :--- | :--- | :--- |
| `API_BASE_URL` | `--dart-define` at build/run time | local server (see above) | Backend the app talks to |
| `API_BASE_URL` | repository **variable** (CI) | live PWS service | Backend baked into released APKs |
| Signing secrets | repository **secrets** (CI) | debug key | Signs released APKs, see [Signing](#signing-the-release-apk) |

## ✅ Testing and quality

```bash
dart format --output=none --set-exit-if-changed .   # formatting gate
flutter analyze                                       # static analysis, must be clean
flutter test                                          # about 500 offline tests
```

Tests use fakes (`test/support/`) instead of a live server, so they run anywhere. Every pull request
must pass all three.

## 🔄 CI/CD: from pull request to APK

Nothing reaches `main` except through a pull request, and every change that does is turned into an
installable APK automatically.

```mermaid
flowchart LR
    A["feat/* branch"] -->|pull request| D["develop"]
    D -->|pull request| M["main"]
    subgraph PR["On every pull request into main"]
        CI["CI: format, analyze, test"]
        B1["CD: build release APK (preview artifact)"]
    end
    subgraph Merge["On merge to main"]
        B2["CD: analyze, test, build APK"] --> R["GitHub Release build-N with selaras-mobile.apk"]
    end
    D -. opens .-> PR
    M --> Merge
```

| Workflow | Trigger | What it does |
| :--- | :--- | :--- |
| [`ci.yml`](.github/workflows/ci.yml) | push and pull request to `main` | format check, `flutter analyze`, `flutter test` |
| [`cd.yml`](.github/workflows/cd.yml) | pull request to `main` | same gates, then builds the release APK and attaches it to the run (14 days) so reviewers can install it |
| [`cd.yml`](.github/workflows/cd.yml) | merge / push to `main`, or manual | same gates, builds the APK with `--build-name` from `pubspec.yaml` and `--build-number` = run number, then publishes a **GitHub Release** `build-N` |

Both workflows pin Flutter to **3.47.9** (`FLUTTER_VERSION` at the top of each file), because a newer
stable release can add lints that fail `flutter analyze`. Bump both together when upgrading.

Installing the newest build: open the
[latest release](https://github.com/pbp-kelompok-a10-26-27/selaras-mobile/releases/latest) or use the
stable link `…/releases/latest/download/selaras-mobile.apk`, then allow "install unknown apps" on
the phone. APKs not signed with your own key are signed with the debug key, which is fine for
testing but cannot be published to the Play Store.

### Signing the release APK

Add these **repository secrets** (Settings, Secrets and variables, Actions). Without them the APK
is debug-signed.

| Secret | Value |
| :--- | :--- |
| `ANDROID_KEYSTORE_BASE64` | your `.jks` file encoded with `base64` |
| `ANDROID_KEYSTORE_PASSWORD` | keystore password |
| `ANDROID_KEY_ALIAS` | key alias |
| `ANDROID_KEY_PASSWORD` | key password |

```bash
keytool -genkey -v -keystore release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias selaras
base64 -w0 release.jks     # paste the output into ANDROID_KEYSTORE_BASE64
```

Never commit the keystore or `android/key.properties`; both are git-ignored. To point released APKs
at another backend, set the repository **variable** `API_BASE_URL`.

## 🤝 Contributing

1. Branch from `develop`: `feat/<area>-<short-name>` (or `fix/…`, `docs/…`).
2. Write the test first, then the code. Keep UI text in Bahasa Indonesia and use the design tokens.
3. Run the [quality gates](#-testing-and-quality) locally.
4. Open a pull request into `develop`; once approved it is merged with a merge commit.
5. Releases go `develop` → `main` through a pull request, which triggers the CD pipeline.

Commit messages follow [Conventional Commits](https://www.conventionalcommits.org/)
(`feat(feed): …`, `fix(auth): …`, `docs: …`). Backend changes belong in
[`selaras-web`](https://github.com/pbp-kelompok-a10-26-27/selaras-web) on their own branch and merge
first, because the app depends on them.

## 🔐 Roles and permissions

| Feature / screen | Guest | Registered user | Administrator |
| :--- | :---: | :---: | :---: |
| Beranda, search, trending | ✅ | ✅ | ✅ |
| Browse and read articles | ✅ | ✅ | ✅ |
| View donation campaigns and donor wall | ✅ | ✅ | ✅ |
| See challenge details and their TODO steps | ✅ | ✅ | ✅ |
| Join challenges, check in, tick TODO steps | ❌ | ✅ | ✅ |
| Post, like and comment on the feed | ❌ | ✅ | ✅ |
| Donate and upload payment proof | ❌ | ✅ | ✅ |
| File help desk tickets | ❌ | ✅ | ✅ |
| Moderation, user and content management | ❌ | ❌ | ✅ |

## 🌐 API overview

All routes live under `/api/v1/` of the backend and use DRF token authentication
(`Authorization: Token <key>`). The most used ones:

| Module | Endpoint | Purpose |
| :--- | :--- | :--- |
| Accounts | `POST accounts/login/` · `register/` · `logout/` · `GET/PATCH accounts/me/` | session and profile |
| Personalization | `GET accounts/personalization/options/` · `PATCH accounts/me/personalization/` | sign-up interests and profile |
| Home | `GET dashboard/home/` · `dashboard/search/` · `dashboard/trending/` | Beranda, global search, trending |
| Articles | `GET articles/` | catalog, categories, tags |
| Challenges | `GET challenges/` · `…/<slug>/join/` · `…/<slug>/progress/` | catalog, join, check-in |
| Challenge TODO | `GET challenges/<slug>/todos/` · `POST/DELETE …/todos/<id>/` · `GET challenges/my-todos/` | checklist and tracker |
| Feed | `GET/POST feed/posts/` · `POST/DELETE feed/posts/<id>/like/` · `…/comments/` | posts, likes, comments |
| Donations | `GET donations/campaigns/` | campaigns and progress |
| Help desk | `GET/POST helpdesk/tickets/` · `…/<id>/messages/` | tickets and conversations |
| Notifications | `GET notifications/` · `…/unread-count/` | inbox and bell |

The complete catalog with request and response shapes is in
[`docs/API_INTEGRATION.md`](docs/API_INTEGRATION.md).

## 📚 Documentation

| Document | Contents |
| :--- | :--- |
| [`docs/PRD.md`](docs/PRD.md) | product vision, module boundaries, requirements |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | folder structure, navigation, engineering gates |
| [`docs/DESIGN_SYSTEM.md`](docs/DESIGN_SYSTEM.md) | tokens, components, interaction patterns |
| [`docs/API_INTEGRATION.md`](docs/API_INTEGRATION.md) | endpoints and payloads used by the app |

## 👥 Team

**Group A10, Platform-Based Programming 2026/2027**

| Name | NPM | Module |
| :--- | :--- | :--- |
| Callista Putri Anjola | 2506603740 | Articles and education |
| Joel Sheldy Sucipto | 2506622494 | Community feed |
| Asfara Quaneisha Syafaziel | 2506603532 | Donations and environmental action |
| Fayyad Mohammad Madani | 2506622720 | Challenges and weather advice |
| Steven Dyanizha Ananda | 2506616112 | Accounts, help desk, core, CI/CD |

## 📄 License

This is a university course project and **no open-source license has been chosen yet**, so all
rights are reserved by the authors until the team adds a `LICENSE` file. Third-party assets keep
their own licenses (for example the Plus Jakarta Sans font under the SIL OFL, see
`assets/fonts/OFL.txt`).
