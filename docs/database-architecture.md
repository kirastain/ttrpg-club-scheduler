# Database architecture

## Overview

The local database uses MySQL 8.4 and is initialized from
`db/init/001_schema.sql`. The model separates a Telegram game request, the
scheduled session it becomes, room-slot reservations, participation, and
payments. All text supports Unicode through `utf8mb4`.

The authoritative monetary type is `DECIMAL(10,2)`, not floating point.
Dates and times are stored in the club's local time. The application should
use one configured timezone consistently when parsing Telegram messages.

## Main relationships

```text
dms ───────< games >─────── ttrpg_systems
               │
game_types ────┤
               ├────< game_players >──── players
               │                              │
               ├────< room_slot_bookings      ├────< weekly_payment_requests
               │                              │
game_series ───┘                              ├────< game_charges >──── games
  └────< series_players >──── players         │
                                              └────< deposit_transactions
```

## Tables

| Table | Purpose |
|---|---|
| `dms` | DM identity, Telegram username, and free-form scheduling preferences. |
| `players` | Player identity. Deposit is derived from its ledger, not duplicated here. |
| `rooms` | Rooms and their player capacity. |
| `game_types` | Seeded with one-shot and module. |
| `ttrpg_systems` | Normalized system and edition names; an empty edition means unspecified. |
| `time_slot_types` | Seeded with morning (11:00–17:00), evening (17:00–23:00), and all-day (11:00–23:00). |
| `game_series` | Reusable module definition shared by multiple sessions. |
| `games` | An individual request/session, including requested time, actual times, requested player count, Telegram source, and lifecycle status. |
| `game_players` | Many-to-many session registration plus attendance state. |
| `series_players` | Persistent module membership. |
| `room_slot_bookings` | Exclusive reservation of a room for one morning or evening slot. |
| `weekly_payment_requests` | One weekly payment notice per player. |
| `game_charges` | Exact price and payment state for one player in one game. |
| `deposit_transactions` | Immutable-style deposit ledger of top-ups, deductions, refunds, and corrections. |

## Scheduling rules

A scheduled game stores its real playing interval in `actual_start_at` and
`actual_end_at`. It separately reserves a morning, evening, or all-day period
through `room_slot_bookings`. A game using both halves receives one `all_day`
booking.

The generated `morning_room_id` and `evening_room_id` occupancy keys make an
all-day booking conflict with both half-day types. Consequently, a room cannot
have an all-day game alongside a morning or evening game, while separate
morning and evening games remain valid. The seeded time-slot IDs (`1`, `2`,
and `3`) are stable because these generated expressions depend on them.

The service layer must validate rules that depend on several tables:

- each booking date equals the date of the game's actual start;
- the actual interval stays within 11:00–23:00 and intersects every reserved
  slot;
- a game crossing 17:00 uses an all-day reservation;
- confirmed/attending players do not exceed room capacity;
- a DM, player, and game cannot be double-booked at overlapping real times;
- a scheduled game has at least one room booking.

These rules are intentionally outside SQL `CHECK` constraints because they
require cross-table reads and transactional locking.

## Payments and deposits

For the next week, create one `weekly_payment_requests` row for each player and
attach that player's `game_charges`. A charge records the amount, currency,
chosen settlement method, and status, so payment history remains attributable
to both the player and game.

For a deposit payment, insert a negative `deposit_transactions` entry linked
to the charge and mark the charge paid in the same transaction. Top-ups and
refunds are positive. The current deposit balance is:

```sql
SELECT COALESCE(SUM(amount), 0) AS deposit_balance
FROM deposit_transactions
WHERE player_id = ?;
```

The application must prevent a deduction from making the balance negative
unless the club explicitly decides to support credit.

## Local operation

Copy `.env.example` to `.env` if custom credentials or a different port are
needed, then start the database:

```sh
docker compose up -d
```

The schema and lookup rows are loaded only when the Docker volume is first
created. Subsequent schema changes should be added as numbered migration files
and applied with a migration tool; editing the initial schema does not update
an existing volume.

Connect with the defaults:

```sh
mysql -h 127.0.0.1 -P 3306 -u ttrpg -pttrpg_local ttrpg_club
```

The example credentials are for local development only.

## Test database

The test database is isolated in a separate container, volume, database, user,
and host port. Start it with:

```sh
docker-compose --profile test up -d mysql-test
```

It listens on port `3307` by default and initializes both the schema and
`db/test/002_test_data.sql`. Connect with:

```sh
mysql -h 127.0.0.1 -P 3307 -u ttrpg_test -pttrpg_test ttrpg_club_test
```

The deterministic fixtures cover scheduled, requested, cancelled, and
completed games; morning, evening, and all-day reservations; one-shots and
modules; registration and attendance states; weekly payment states; direct
and deposit settlement; and positive and negative deposit transactions.

Initialization runs only for a new test volume. To rebuild the test database
from scratch, remove only its dedicated volume and recreate the service:

```sh
docker-compose --profile test down
docker volume rm ttrpg-club-scheduler_mysql_test_data
docker-compose --profile test up -d mysql-test
```

Removing the test volume permanently deletes its current test data. It does
not affect the normal `mysql_data` volume.
