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
* **Route:** `GET /api/v1/feeds/posts/`
* **Response Payload Structure:**
  ```json
  [
    {
      "id": 1,
      "author": "steven",
      "content": "Completed my 5th consecutive day of cycling to university!",
      "likes_count": 12,
      "comments_count": 3,
      "created_at": "2026-11-20T10:00:00Z"
    }
  ]
  ```

### 2.5 Help Desk & Support
* **Route:** `GET /api/v1/helpdesk/tickets/`
* **Response Payload Structure:**
  ```json
  [
    {
      "id": 1,
      "title": "Inquiry regarding point calculation",
      "status": "OPEN",
      "priority": "MEDIUM",
      "created_at": "2026-11-20T11:00:00Z"
    }
  ]
  ```
