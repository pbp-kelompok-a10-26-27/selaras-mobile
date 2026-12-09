# SELARAS Mobile — Architecture & Code Engineering Guidelines

> **Architecture Pattern:** Feature-First / Modular Flutter  
> **Language & Engine:** Dart 3.x / Flutter 3.x  
> **Core Principles:** Separation of Concerns (SoC) & High Cohesion, Low Coupling  

---

## 1. Feature-First Directory Structure

To promote autonomy among team members, business logic and UI are organized by **Feature Domain** rather than generic layers:

```text
lib/
├── core/                  # Domain-agnostic infrastructure
│   ├── constants/         # App constants, URLs, and Color tokens
│   ├── navigation/        # Route names, route observer, top-level switching
│   ├── utils/             # Shared date, money and time formats
│   ├── theme/             # Material 3 Theme setup
│   └── widgets/           # Global reusable widgets (AppCard, AppButton)
│
└── features/              # Business domain modules
    ├── accounts/          # Sign-in, profile and badges (Steven)
    ├── home/              # User dashboard (Beranda)
    ├── dashboard/         # Admin dashboard (Steven)
    ├── articles/          # Articles & Education domain (Callista)
    ├── challenges/        # Challenges & Weather domain (Fayyad)
    ├── feed/              # Community Feed domain (Joel)
    ├── donations/         # Green Donations domain (Neisha)
    ├── notifications/     # Notification inbox (Steven)
    └── helpdesk/          # Help Desk domain (Steven)
```

---

## 2. Navigation & Routing Principles
1. **Global Module Navigation:** Bottom navigation bar for top-level tabs, plus Beranda search (`features/home/search`) and quick-access icons to jump to any module.
2. **User Dashboard:** The quick access grid on `HomeScreen` opens each module's page; its cards open the article, challenge or campaign itself.
3. **Screen Stacking:** Standard `Navigator.push` with `MaterialPageRoute` is used to maintain native back-button navigation semantics.

---

## 3. Engineering Quality Gates
1. **Linter Enforcement:** Configured with `package:flutter_lints/flutter.yaml`.
2. **Static Code Analysis:** Every pull request must pass `flutter analyze` with 0 issues.
3. **Widget Testing:** Baseline and component regression tests reside in `test/`.
4. **Offline tests:** API classes take an injectable HTTP client so tests never reach a server.
