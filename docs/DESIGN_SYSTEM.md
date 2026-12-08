# SELARAS Mobile — Design System

This document specifies the design tokens, color palette, typography, and reusable component guidelines for the SELARAS Flutter mobile application, directly mirroring the web design system in [`selaras-web/docs/DESIGN_SYSTEM.md`](file:///C:/Users/HP/Obsidian/academic-vault/05-PBP/selaras-web/docs/DESIGN_SYSTEM.md).

---

## 1. Color Palette & Design Tokens

Color tokens are codified in `lib/core/constants/app_colors.dart`:

### 1.1 Primary Scale (Fresh Eco Green)
* `primary300`: `#AAC46D`
* `primary400`: `#99B062`
* `primary500` *(Brand Main Seed)*: `#889D57`
* `primary600`: `#809352`
* `primary700`: `#667641`

### 1.2 Secondary Scale (Deep Forest Green)
* `secondary300`: `#5F7A4F`
* `secondary500`: `#4C623F`
* `secondary700`: `#39492F`
* `secondary800`: `#2B3724`

### 1.3 Tertiary Scale (Soft Rose Pink)
* `tertiary300`: `#F3C5CF`
* `tertiary500`: `#C29EA6`
* `tertiary700`: `#92767C`

### 1.4 Neutral & Surface Scale
* `neutralBackground`: `#FFFFFE`
* `neutralSurface`: `#F7F9F0`
* `neutralBorder`: `#E6E4DF`
* `foreground` (Primary Body Text): `#252710`
* `textMuted` (Secondary Body Text): `#595957`

---

## 2. Typography Guidelines
* **Typeface:** Plus Jakarta Sans (bundled in `assets/fonts/`, SIL OFL)
* **Display face:** Transcity for auth headings, fetched at runtime from the same CDN as the web (`lib/core/theme/app_fonts.dart`); falls back to Plus Jakarta Sans offline
* **AppBar Title:** 20px, Bold, Contrast White
* **Section Heading:** 18px, Bold, Foreground Dark
* **Card Titles:** 12px, Bold
* **Body Text:** 13–14px, Regular, Muted Text

---

## 3. Reusable Component Catalog

### 3.1 Shared mobile components (`lib/core/widgets/`)
Use these before writing a new one.

| Component | Use it for |
| :--- | :--- |
| `AppButton` | Pill button: `primary`, `outline`, `ghost`, `danger`; large or small; loading state |
| `AppTextField` | Outlined input with icon, error, helper, optional counter and password toggle |
| `AppSelectField` | Dropdown that opens its choices in a bottom sheet |
| `showAppSheet`, `showConfirmSheet`, `showOptionSheet` | Bottom sheets, in place of dialogs |
| `AppBottomNav` | Bottom bar: Beranda, Bantuan, Notifikasi (with the unread count), Akun |
| `AppChoiceChips` | Pill filters |
| `AppCard`, `AppSectionTitle`, `AppMenuRow` | Panels, headings and menu lists |
| `AppProgressBar` | Progress with a spoken percentage |
| `AppMessageState`, `AppSkeleton` | Empty, error and loading states |
| `showToast`, `FormBanner` | Feedback; a toast can offer "Batalkan" |
| `SmoothSize`, `Reveal`, `Shake` | Motion that respects reduce-motion |
| `Pressable` | Press-down feedback; already built into tappable `AppCard`s |
| `AppSegmented` | Sliding switch between sections of one page |
| `AppQuickAction` | Round shortcut with its name underneath and an optional count |
| `CountUp` | A number that runs up to its value |
| `AppNetworkImage` | A web picture with a placeholder |

### 3.2 Feature components
* **Accounts (`lib/features/accounts/widgets/`):** `AuthScaffold`, `AuthSwitchLink`, `PasswordStrengthMeter`, `PasswordChecklist`, `RecoverySteps`, `SuccessCheck`, `FloatingArt`, `FallingLeaves`, `ProfileAvatar`, `BadgeMedal`, `AccountIdentity`, `WalletCard`, `AccountActivity`, `AccountSettings`, and the badge sheets in `badge_actions.dart`.
* **LeftDrawer (`lib/core/widgets/left_drawer.dart`):** Global drawer navigation presenting brand headers and unified routing entries for each domain module.

* **Help desk (`lib/features/helpdesk/widgets/`):** `StatusOverview`, `TicketCard`, `TicketPill`, `TicketDetailView`, `MessageBubble`, `ReplyComposer`, `AttachmentImage`.
* **`AppBackdrop`** (`lib/core/widgets/app_backdrop.dart`) is the green header shared by the module pages.

* **Notifications (`lib/features/notifications/widgets/`):** `NotificationTile` (swipe or hold to mark read), `NotificationAvatar`, `NotificationDetail`.

* **Home (`lib/features/home/widgets/home_cards.dart`):** `CardRail`, `ChallengeCard`, `ArticleCard`, `CampaignCard`, `GoalCard`.
* **Admin (`lib/features/dashboard/widgets/`):** `AdminList` (numbers, search, filter sheets, paging), `AdminGrid`, `AdminMetric`, `AdminPill`, `AdminLoader`, `AdminPage`.

### 3.3 Responsive layout
* From `Breakpoints.wide` (720px, in `lib/core/theme/breakpoints.dart`) the account and photo-crop pages use two panes.
* Content columns stop at a readable width (560px; 720px for the badge grid).
* Grids choose their column count from the space and the user's text size.
* Account and help desk pages use `AppColors.secondary700` for their headers.
* The help desk shows the list and the open ticket side by side from the same breakpoint.

---

## 4. Interaction Principles (Shneiderman's 8 Golden Rules)

| Rule | How the account pages apply it |
| :--- | :--- |
| 1. Strive for consistency | One set of shared components, colour tokens and wording |
| 2. Seek universal usability | 48px targets, screen reader labels, large text, reduce motion; the completion card jumps to the missing field |
| 3. Offer informative feedback | Loading states, inline errors, toasts, a live profile preview and a count of unsaved changes |
| 4. Design dialogs to yield closure | Every task ends with a confirmation and returns to where it started |
| 5. Prevent errors | "Simpan" is disabled until something changes; character limits; checks before sending |
| 6. Permit easy reversal | "Balikin" restores the form, "Batalkan" undoes a badge change, the crop can be cancelled |
| 7. Keep users in control | Confirmation before signing out, removing the photo or discarding edits; nothing is forced |
| 8. Reduce short-term memory load | Current values are prefilled, choices are listed, locked badges say where to get them |

## 5. Voice and Tone
Interface text is Bahasa Indonesia in a friendly, everyday register: address the
reader as "kamu", prefer "udah", "nggak", "yuk", keep sentences short, and say
what to do next when something fails. Messages that come from the server are shown
as the server writes them.
