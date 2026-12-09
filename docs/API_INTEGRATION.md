# SELARAS Mobile — Backend API Integration Specification

This document details the REST API endpoints exposed by `selaras-web` and consumed by `selaras-mobile`.

---

## 1. Network Environments

* **Local Machine Development:** `http://127.0.0.1:8000`
* **Android Emulator Host Loopback:** `http://10.0.2.2:8000`
* **Production Deployment (PWS):** `https://steven-dyanizha-selaras-web.pws.cs.ui.ac.id`

---

## 2. Active DRF Endpoint Specifications

### 2.0 Accounts (token authentication)
All paths are under `/api/v1/accounts/`. Authenticated calls send `Authorization: Token <key>`.

| Method | Path | Body | Success |
| :--- | :--- | :--- | :--- |
| `POST` | `register/` | `username`, `email`, `password`, `password_confirm` | `201 {token, user}` |
| `POST` | `login/` | `username`, `password` | `200 {token, user}` (`429` after 5 failures, 15 min) |
| `POST` | `logout/` | token | `204` |
| `GET` | `me/` | token | `200` user |
| `PATCH` | `me/` | token, `first_name`, `last_name`, `email`, `bio` | `200` user |
| `GET` | `me/summary/` | token | `200 {completion, stats, impact}` |
| `POST` | `me/avatar/` | token, multipart `avatar` (max 2 MB) | `200` user |
| `DELETE` | `me/avatar/` | token | `204` |
| `GET` | `me/badges/` | token | `200 {earned, locked, featured, total}` |
| `POST` | `me/badges/featured/` | token, `user_badge` (id or `null`) | `200 {featured}` |
| `POST` | `password/change/` | token, `old_password`, `new_password`, `new_password_confirm` | `200 {token, user}` (old token revoked) |
| `POST` | `password/reset/` | `email` | `200 {detail}` |

The app keeps the session in secure storage (`lib/features/accounts/data/session_store.dart`).

### 2.1 Articles & Education
* **Route:** `GET /api/v1/articles/`
* **Response Payload Structure:**
  ```json
  [
    {
      "id": 1,
      "title": "Zero-Waste Lifestyle Starter Guide",
      "slug": "zero-waste-starter-guide",
      "summary": "Practical steps to minimize residential single-use plastics.",
      "category": "Environment",
      "tags": ["zero-waste", "sustainability"],
      "image_url": "http://127.0.0.1:8000/media/articles/cover.png"
    }
  ]
  ```

### 2.2 Green Challenges
All paths are under `/api/v1/challenges/`. Endpoints marked with *Token* require `Authorization: Token <key>`; public endpoints optionally read the token to include personal status (`is_joined`, `mine`, participation progress, and leaderboard).

| Method | Path | Auth | Functionality |
| :--- | :--- | :---: | :--- |
| `GET` | `/api/v1/challenges/` | Optional | List published challenges with `?search=` and `?status=all\|active\|upcoming\|ended\|my` |
| `GET` | `/api/v1/challenges/<slug>/` | Optional | Challenge detail, progress, daily streak, check-in records, earned badge, and leaderboard |
| `POST` | `/api/v1/challenges/<slug>/join/` | Token | Join an active challenge |
| `POST` | `/api/v1/challenges/<slug>/leave/` | Token | Leave a challenge and remove participation |
| `POST` | `/api/v1/challenges/<slug>/progress/` | Token | Record or update today's check-in (`{"notes": "..."}`) for `check_in` challenges |
| `GET` | `/api/v1/challenges/history/` | Token | Personal stats, participations (`?tab=all\|ongoing\|completed`), and `user_badges` |
| `POST` | `/api/v1/challenges/badges/feature/` | Token | Set or clear featured badge (`{"user_badge_id": 12 \| null}`) |
| `GET` | `/api/v1/challenges/community-goals/` | Optional | Active shared community goals and personal contribution (`mine`) |
| `GET` | `/api/v1/challenges/weather/` | Public | Open-Meteo outdoor/indoor weather advice (`?lat=&lon=`, defaults to Jakarta) |

* **Challenge List Item Payload Structure (mirrors `apps/challenges/serializers.py`):**
  ```json
  [
    {
      "id": 1,
      "title": "7 Hari Tanpa Plastik",
      "slug": "7-hari-tanpa-plastik",
      "description": "Bawa tumbler dan kantong belanja sendiri setiap hari.",
      "start_date": "2026-12-01",
      "end_date": "2026-12-07",
      "goal_type": "check_in",
      "goal_target": null,
      "badge": {
        "id": 3,
        "name": "Pejuang Tanpa Plastik",
        "slug": "pejuang-tanpa-plastik",
        "description": "Selesaikan 7 hari bebas plastik sekali pakai.",
        "icon": "recycle",
        "tone": "gold"
      },
      "status": "active",
      "duration_days": 7,
      "participants_count": 14,
      "is_joined": true
    }
  ]
  ```

### 2.3 Environmental Donations
* **Route:** `GET /api/v1/donations/campaigns/`
* **Response Payload Structure:**
  ```json
  [
    {
      "id": 1,
      "title": "Mangrove Conservation Initiative",
      "target_amount": 10000000,
      "current_amount": 4500000,
      "image_url": "http://127.0.0.1:8000/media/donations/mangrove.png"
    }
  ]
  ```

### 2.4 Community Feed
* **Routes** (under `/api/v1/feed/`): `GET`/`POST posts/`, `DELETE posts/<id>/`,
  `POST`/`DELETE posts/<id>/like/`, `GET`/`POST posts/<id>/comments/`.
* **Auth:** the app's session token (`Authorization: Token <token>`). Reading is
  public; sending the token fills in `liked_by_me` and `is_owner`.
* **Response Payload Structure** (`GET posts/`):
  ```json
  {
    "data": [
      {
        "id": "0b7c5a52-3f0e-4d1e-9a53-6d9a3f1c2b10",
        "content": "Completed my 5th consecutive day of cycling to university!",
        "image_url": null,
        "images": [],
        "author": {"id": "user-id", "name": "Steven", "username": "steven", "avatar_url": ""},
        "challenge": null,
        "like_count": 12,
        "comment_count": 3,
        "liked_by_me": false,
        "is_owner": false,
        "created_at": "2026-11-20T10:00:00+07:00",
        "updated_at": "2026-11-20T10:00:00+07:00"
      }
    ],
    "meta": {"page": 1, "per_page": 10, "total_items": 1, "total_pages": 1}
  }
  ```

### 2.5 Help Desk & Support
Every route needs the `Authorization: Token <key>` header. Users see their own tickets; admins see all of them.

| Method | Route | Purpose |
| :--- | :--- | :--- |
| `GET` | `/api/v1/helpdesk/tickets/` | Paginated list. Query: `status`, `priority`, `search`, `sort` (`-created_at`, `created_at`, `-priority`, `priority`), `page` |
| `POST` | `/api/v1/helpdesk/tickets/` | Multipart: `subject`, `description`, `priority`, repeated `attachments` files and `image_links` |
| `GET` | `/api/v1/helpdesk/tickets/stats/` | Counts per status and priority |
| `GET`, `DELETE` | `/api/v1/helpdesk/tickets/<uuid>/` | Detail with attachments and `can_reply`; delete |
| `GET`, `POST` | `/api/v1/helpdesk/tickets/<uuid>/messages/` | Conversation (a plain list); reply with `message` and optional `reply_to` |
| `GET` | `/api/v1/helpdesk/attachments/<id>/` | Bytes of an uploaded screenshot |

Limits: subject 200 characters, description and reply 5000, 5 attachments per ticket, 5 MB each (JPG, PNG, WebP, GIF), links 500 characters (`http` or `https`).

`status` is one of `open`, `in_progress`, `resolved`, `closed`; `priority` is `low`, `normal` or `high`. A reply to a ticket that no longer accepts them is answered with `403` or `409`.

The app sends the token only to `ApiEndpoints.baseUrl`: uploaded screenshots are fetched by path on that host, and image links load without it. Uploads get two minutes before timing out.

### 2.6 Notifications
Every route needs the `Authorization: Token <key>` header and only reaches your own notifications.

| Method | Route | Purpose |
| :--- | :--- | :--- |
| `GET` | `/api/v1/notifications/` | Paginated inbox, newest first, with the total `unread`. Query: `show=unread`, `page` |
| `GET` | `/api/v1/notifications/unread-count/` | `{"unread": n}` |
| `POST` | `/api/v1/notifications/<uuid>/read/` | Mark one read; answers with the remaining `unread` |
| `POST` | `/api/v1/notifications/read-all/` | Mark all read |

`url` is a website path (or empty). The app maps it to its own page in `notification_target.dart` and ignores anything else. The unread count is checked every minute while the app is on screen; there are no push notifications.

### 2.7 User Dashboard
`GET /api/v1/dashboard/home/` powers Beranda. A token is optional: guests get `profile` and `todo` as `null` and the public sections; a wrong token is answered with `401`.

| Field | Content |
| :--- | :--- |
| `profile` | `completion`, `featured_badge`, `stats`, `impact` |
| `todo` | `open_tickets`, `pending_donations` |
| `challenges` | Joined, running challenges with progress and `checked_in_today` |
| `recent_reads`, `articles` | Articles finished reading, and published ones not read yet |
| `campaigns` | Campaigns taking donations now, ending soonest first |
| `goals` | Running community goals with your share (`mine`) |

"Finished reading" is recorded by the website's article page, once per article. The app has no article reader or check-in API yet, so tapping a card shows a preview that leads to the module's page.

### 2.8 Admin Dashboard
Everything under `/api/v1/dashboard/` apart from `home/` needs an admin's token (`401` without one, `403` for other users). Lists are paginated (`count`, `next`, `results`, sometimes `metrics`) and take `page` and `search`.

| Route | Methods |
| :--- | :--- |
| `overview/`, `helpdesk/tickets/stats/` | `GET` |
| `helpdesk/tickets/`, `helpdesk/tickets/<uuid>/` | `GET`; `PATCH` status and `DELETE` on one ticket |
| `helpdesk/tickets/<uuid>/assign/`, `.../messages/` | `POST`; messages also `GET` |
| `challenges/`, `badges/`, `goals/` (and `<slug or id>/`) | `GET`, `POST`, `PATCH`, `DELETE` |
| `users/`, `users/<uuid>/` | `GET`; `PATCH` `role` and `is_active` |
| `articles/`, `donations/campaigns/` | `GET` |
| `feeds/posts/`, `feeds/comments/` (and `<id>/`) | `GET`; `DELETE` with an optional `reason` |

Refusals such as deleting a badge someone holds are `409` with a `detail` the app shows as it is.

## Personalisation, search and trending
* `GET /api/v1/accounts/personalization/options/` (public): `genders`, `age_groups`, `professions` (`value`/`label`) and curated `interests` (`slug`/`name`).
* `PATCH /api/v1/accounts/me/personalization/`: any of `gender`, `age_group`, `profession`, `interests` (slugs); an empty body is "skip". Both mark the user `personalized`. The user payload gained `gender`, `age_group`, `profession`, `interests`, `personalized`.
* `GET /api/v1/dashboard/search/?q=` (public): `{articles: [{slug,title,category}], challenges: [{slug,title,days_left}]}`; under 2 characters returns empty lists.
* `GET /api/v1/dashboard/trending/` (public), also `trending` inside `/dashboard/home/`: `feeds`, `articles`, `challenges`, `campaigns` (top 5 each, last 30 days). Home also carries `personalized`; its `articles` favour the member's interests and age (`age_category` on articles).

## Challenge TODO

* `GET /api/v1/challenges/<slug>/todos/` (public): `{joined, completed, todos:[{id,title,done}], progress:{done,total,percent}}`.
* `POST` / `DELETE /api/v1/challenges/<slug>/todos/<id>/` (token): tick / untick. Returns `{todo, newly_done, progress, challenge_completed, newly_earned_badge, todos}`. 403 when not joined, 400 when the challenge is not running. Only `newly_done` is celebrated. The last tick completes the challenge and awards its badge; unticking does not undo it.
* `GET /api/v1/challenges/my-todos/` (token): `{results:[{slug,title,status,end_date,completed,progress,next_todo}]}`, only challenges that have steps.

