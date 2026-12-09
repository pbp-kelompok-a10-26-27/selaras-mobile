# SELARAS Mobile — Design System

This document specifies the design tokens, color palette, typography, and reusable component guidelines for the SELARAS Flutter mobile application, directly mirroring the web design system in `selaras-web/docs/DESIGN_SYSTEM.md`.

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

### 1.5 Accents
`warningSurface` / `warningBorder` / `warningText` for things coming up,
`goldSurface` / `gold` / `goldText` for gold badges, `water` / `waterSurface`
for water-themed article covers. Errors and destructive actions use the dark
rose `tertiary900`.

### 1.6 The theme does the work
`lib/core/theme/app_theme.dart` styles app bars, buttons, cards, inputs, chips,
sheets, dialogs and snackbars from these tokens. Screens should not restyle
them: no per-screen header colour, button shape or `Color(0x...)` literal. A
local button `textStyle` must name `AppFonts.sans`, or it drops the brand font.

---

## 2. Typography Guidelines
* **Typeface:** Plus Jakarta Sans (bundled in `assets/fonts/`, SIL OFL)
* **Display face:** Transcity for headings, fetched at runtime from the same CDN as the web (`lib/core/theme/app_fonts.dart`); falls back to Plus Jakarta Sans offline
* **AppBar:** plain bar in the page colour (`neutralSurface`), back arrow + 18px bold title in `secondary900`, left-aligned. Beranda has none.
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
| `AppMessageState` (`.error` for failed loads) | Empty and error states |
| `AppListSkeleton`, `AppSkeleton` | Loading states; spinners only inside buttons |
| `showToast`, `FormBanner` | Feedback; a toast can offer "Batalkan" |
| `SmoothSize`, `Reveal`, `Shake` | Motion that respects reduce-motion |
| `Pressable` | Press-down feedback; already built into tappable `AppCard`s |
| `AppSegmented` | Sliding switch between sections of one page |
| `AppQuickAction` | Round shortcut with its name underneath and an optional count |
| `CountUp` | A number that runs up to its value |
| `AppNetworkImage` | A web picture with a placeholder |

### 3.2 Feature components
* **Accounts (`lib/features/accounts/widgets/`):** `AuthScaffold`, `AuthSwitchLink`, `PasswordStrengthMeter`, `PasswordChecklist`, `RecoverySteps`, `SuccessCheck`, `FloatingArt`, `FallingLeaves`, `ProfileAvatar`, `BadgeMedal`, `AccountIdentity`, `WalletCard`, `AccountActivity`, `AccountSettings`, and the badge sheets in `badge_actions.dart`.
* **Navigation:** no drawer. The bottom bar switches top-level tabs; Beranda holds the search bar and quick-access 3D icons (`lib/core/widgets/home_icons.dart`, `assets/icons/home/`); every other page has a back arrow.

* **Help desk (`lib/features/helpdesk/widgets/`):** `StatusOverview`, `TicketCard`, `TicketPill`, `TicketDetailView`, `MessageBubble`, `ReplyComposer`, `AttachmentImage`.
* **`AppBackdrop`** (`lib/core/widgets/app_backdrop.dart`) is the green header shared by the module pages.

* **Notifications (`lib/features/notifications/widgets/`):** `NotificationTile` (swipe or hold to mark read), `NotificationAvatar`, `NotificationDetail`.

* **Home (`lib/features/home/widgets/home_cards.dart`):** `CardRail`, `ChallengeCard`, `ArticleCard`, `CampaignCard`, `GoalCard`.
* **Admin (`lib/features/dashboard/widgets/`):** `AdminList` (numbers, search, filter sheets, paging), `AdminGrid`, `AdminMetric`, `AdminPill`, `AdminLoader`, `AdminPage`.

### 3.3 Responsive layout
* From `Breakpoints.wide` (720px, in `lib/core/theme/breakpoints.dart`) the account and photo-crop pages use two panes.
* Content columns stop at a readable width (560px; 720px for the badge grid).
* Grids choose their column count from the space and the user's text size.
* Hero areas use `AppColors.secondary700`, from the theme.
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

## 5. Names and formats
* Modules are named as on the website: Beranda, Artikel, Challenge, Feed, Donasi, Bantuan.
* Money: `Rp 1.250.000` (`lib/core/utils/rupiah.dart`).
* Dates: `17 Agustus 2026`, or `17 Agu 2026` on cards (`lib/core/utils/dates.dart`).
* Recent activity: `5 menit lalu` (`lib/core/utils/relative_time.dart`).

## 6. Voice and Tone
Interface text is Bahasa Indonesia in a friendly, everyday register: address the
reader as "kamu", prefer "udah", "nggak", "yuk", keep sentences short, and say
what to do next when something fails. Messages that come from the server are shown
as the server writes them.

## Comments (Twitter-style)
* `UserAvatar` (`lib/core/widgets/user_avatar.dart`): profile photo, or initials on a name-derived colour when missing/unloadable.
* `FeedCommentTile`: avatar, name, `@username`, relative time, content; replies indented with a thread line. Help desk `MessageBubble` shows the same header. `username`/`avatar_url` are optional in the API; the UI degrades gracefully.

## Search, trending and personalisation
* **Search** (`features/home/screens/search_screen.dart`): pages of the app match instantly on-device; articles (by title) and challenges (by name) come from `/dashboard/search/`, asked only after a 350 ms pause, never for fewer than 2 characters or the same words twice, and a slow answer to an older query is ignored (`GlobalSearchController`).
* **Lagi ramai** (`TrendingSection`): the popular feeds, articles, challenges and donations (from `home.trending`), one kind at a time, each row opens its page. Also shown on the search page before typing.
* **Personalisation** (`features/personalization`): five optional steps after sign-up (profile, gender, age, profession, interests) with a live `ProfilePreview` ("Kamu akan ditampilkan seperti ini di SELARAS!"). The button reads Lewati until something is picked. Members who skipped see a "Bikin Berandamu makin pas" card on Beranda.
* **Feed terpopuler** (`PopularFeeds`): up to five cards (avatar, name, @username, excerpt, likes, comments) ranked by likes + comments; shown on Beranda and on the search page. Interest names come from the server in Title Case ("Makanan Berkelanjutan"). Each trending kind (articles, challenges, donations) lists up to five; when too little is popular, the newest fill the rest. The app also Title-Cases interest names itself (`titleCase`).
* **Feed (Instagram/Twitter style)**: `FeedComposerBar` at the top opens `PostComposerScreen` (full page, keyboard open, 2000-character counter near the limit, up to 10 photos, "Posting" enabled once there is text, asks "Buang postingan ini?" before dropping a draft). `FeedPostCard` shows avatar, name, @username, swipeable photos with `1/N` counter, heart and comment actions, "N suka", a caption folded after 140 characters ("selengkapnya"), "Lihat semua N komentar" and relative time. Likes are optimistic (rolled back with a message on failure), a quick second tap is ignored while one is in flight, and a double tap on a photo only ever adds a like with a heart burst.
* **Challenge TODO**: admins list steps per challenge (one per line in the challenge form). `TodoChecklistSection` on the challenge page shows them with "N dari M selesai"; ticking is optimistic and rolls back with a message on failure, a guest is sent to sign in and someone who has not joined is asked to join ("Gabung dulu, ya"). The first tick of a step opens `TodoCelebrationScreen` (check pops in, confetti falls, a supportive line from `todoCheer`, progress and the next step); finishing the last step shows the bigger "Challenge selesai!" version with the badge. With reduced motion the confetti is left out. `MyTodosSection` ("TODO challenge-mu") on "Challenge Saya" tracks every joined challenge that has steps.
