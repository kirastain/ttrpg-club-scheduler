#!/usr/bin/env python3
"""Build next week's club schedule from Telegram-style request text files."""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
from dataclasses import asdict, dataclass
from datetime import date, datetime, timedelta
from pathlib import Path
from typing import Any, Iterable


FIELD_RE = re.compile(r"(?ms)^([1-8])\.\s*(.*?)(?=^[1-8]\.\s|\Z)")
PLAYER_COUNT_RE = re.compile(r"\d+")
ALL_DAY_MARKERS = ("all-day", "all day", "весь день", "весь-день", "до 21", "до 22", "до 23")


@dataclass(frozen=True)
class Room:
    id: int
    name: str
    capacity: int


@dataclass(frozen=True)
class Request:
    source_file: str
    arrival_order: int
    telegram_username: str
    game_type: str
    system: str
    title: str
    requested_start: datetime
    player_count: int
    description: str
    additional_info: str
    dm_name: str
    slot_type: str


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--requests-dir", type=Path, default=Path("requests"))
    parser.add_argument("--output", type=Path, default=Path("schedule_next_week.json"))
    parser.add_argument(
        "--reference-date",
        type=date.fromisoformat,
        default=date.today(),
        help="Date used to find next Monday, in YYYY-MM-DD format.",
    )
    parser.add_argument(
        "--ignore-existing-bookings",
        action="store_true",
        help="Do not treat bookings already stored in MySQL as occupied.",
    )
    return parser.parse_args()


def next_week(reference_date: date) -> tuple[date, date]:
    days_until_next_monday = 7 - reference_date.weekday()
    start = reference_date + timedelta(days=days_until_next_monday)
    return start, start + timedelta(days=6)


def normalize_game_type(raw_value: str) -> str:
    normalized = raw_value.strip().casefold()
    aliases = {
        "one-shot": "one_shot",
        "one shot": "one_shot",
        "ваншот": "one_shot",
        "module": "module",
        "модуль": "module",
    }
    if normalized not in aliases:
        raise ValueError(f"unsupported game type: {raw_value!r}")
    return aliases[normalized]


def determine_slot(start: datetime, additional_info: str) -> str:
    info = additional_info.casefold()
    if any(marker in info for marker in ALL_DAY_MARKERS):
        if start.hour >= 17:
            raise ValueError("an all-day request must start before 17:00")
        return "all_day"
    if 11 <= start.hour < 17:
        return "morning"
    if 17 <= start.hour < 23:
        return "evening"
    raise ValueError("start time must be within club hours, 11:00–23:00")


def parse_request(path: Path, arrival_order: int) -> Request:
    text = path.read_text(encoding="utf-8").strip()
    lines = text.splitlines()
    if not lines or not lines[0].strip().startswith("@"):
        raise ValueError("first line must contain the sender's @telegram_username")

    telegram_username = lines[0].strip()[1:]
    fields = {int(match.group(1)): match.group(2).strip() for match in FIELD_RE.finditer(text)}
    missing = sorted(set(range(1, 9)) - fields.keys())
    if missing:
        raise ValueError(f"missing fields: {missing}")

    try:
        requested_start = datetime.strptime(fields[4], "%d.%m.%Y %H:%M")
    except ValueError as exc:
        raise ValueError("field 4 must use dd.mm.yyyy hh:mm") from exc

    player_match = PLAYER_COUNT_RE.search(fields[5])
    if not player_match:
        raise ValueError("field 5 must contain a player count")
    player_count = int(player_match.group())
    if player_count < 1:
        raise ValueError("player count must be positive")

    return Request(
        source_file=path.name,
        arrival_order=arrival_order,
        telegram_username=telegram_username,
        game_type=normalize_game_type(fields[1]),
        system=fields[2],
        title=fields[3],
        requested_start=requested_start,
        player_count=player_count,
        description=fields[6],
        additional_info=fields[7],
        dm_name=fields[8],
        slot_type=determine_slot(requested_start, fields[7]),
    )


def connect_to_database() -> Any:
    try:
        import mysql.connector  # type: ignore[import-not-found]
    except ImportError as exc:
        raise RuntimeError("install dependencies with: pip install -r requirements.txt") from exc

    return mysql.connector.connect(
        host=os.getenv("MYSQL_HOST", "127.0.0.1"),
        port=int(os.getenv("MYSQL_TEST_PORT", "3307")),
        user=os.getenv("MYSQL_TEST_USER", "ttrpg_test"),
        password=os.getenv("MYSQL_TEST_PASSWORD", "ttrpg_test"),
        database=os.getenv("MYSQL_TEST_DATABASE", "ttrpg_club_test"),
    )


def load_reference_data(
    connection: Any,
    week_start: date,
    week_end: date,
    include_existing: bool,
) -> tuple[list[Room], dict[str, str], set[str], list[dict[str, Any]]]:
    cursor = connection.cursor(dictionary=True)
    cursor.execute("SELECT id, name, capacity FROM rooms WHERE is_active = TRUE ORDER BY capacity, id")
    rooms = [Room(int(row["id"]), row["name"], int(row["capacity"])) for row in cursor.fetchall()]

    cursor.execute("SELECT name, telegram_username FROM dms WHERE telegram_username IS NOT NULL")
    dms = {row["telegram_username"].casefold(): row["name"] for row in cursor.fetchall()}

    cursor.execute(
        """
        SELECT CASE
                 WHEN edition = '' THEN name
                 ELSE CONCAT(name, ' ', edition)
               END AS display_name
        FROM ttrpg_systems
        """
    )
    systems = {row["display_name"].casefold() for row in cursor.fetchall()}

    existing: list[dict[str, Any]] = []
    if include_existing:
        cursor.execute(
            """
            SELECT rsb.booking_date, tst.code AS slot_type, rsb.room_id,
                   g.dm_id, d.telegram_username, g.title
            FROM room_slot_bookings rsb
            JOIN time_slot_types tst ON tst.id = rsb.time_slot_type_id
            JOIN games g ON g.id = rsb.game_id
            JOIN dms d ON d.id = g.dm_id
            WHERE rsb.booking_date BETWEEN %s AND %s
              AND g.status = 'scheduled'
            """,
            (week_start, week_end),
        )
        existing = list(cursor.fetchall())
    cursor.close()
    return rooms, dms, systems, existing


def slots_overlap(left: str, right: str) -> bool:
    return left == "all_day" or right == "all_day" or left == right


def serialize_request(request: Request) -> dict[str, Any]:
    result = asdict(request)
    result["requested_start"] = request.requested_start.isoformat(timespec="minutes")
    return result


def build_schedule(
    requests: Iterable[Request],
    rooms: list[Room],
    known_dms: dict[str, str],
    known_systems: set[str],
    existing_bookings: list[dict[str, Any]],
    week_start: date,
    week_end: date,
) -> dict[str, Any]:
    occupied_rooms: list[tuple[date, str, int]] = []
    occupied_dms: list[tuple[date, str, str]] = []
    for booking in existing_bookings:
        booking_date = booking["booking_date"]
        occupied_rooms.append((booking_date, booking["slot_type"], int(booking["room_id"])))
        occupied_dms.append(
            (booking_date, booking["slot_type"], booking["telegram_username"].casefold())
        )

    scheduled: list[dict[str, Any]] = []
    conflicts: list[dict[str, Any]] = []
    invalid: list[dict[str, Any]] = []
    outside_period: list[dict[str, Any]] = []

    for request in requests:
        payload = serialize_request(request)
        game_date = request.requested_start.date()

        if not week_start <= game_date <= week_end:
            payload["reason"] = "request is outside the selected next week"
            outside_period.append(payload)
            continue

        username_key = request.telegram_username.casefold()
        expected_dm_name = known_dms.get(username_key)
        validation_errors: list[str] = []
        if expected_dm_name is None:
            validation_errors.append("Telegram sender is not a known DM")
        elif expected_dm_name.casefold() != request.dm_name.casefold():
            validation_errors.append(
                f"DM name does not match sender; expected {expected_dm_name!r}"
            )
        if request.system.casefold() not in known_systems:
            validation_errors.append("TTRPG system is not present in the database")
        if validation_errors:
            payload["reasons"] = validation_errors
            invalid.append(payload)
            continue

        dm_is_busy = any(
            date_value == game_date
            and sender == username_key
            and slots_overlap(slot, request.slot_type)
            for date_value, slot, sender in occupied_dms
        )
        if dm_is_busy:
            payload["reason"] = "DM already has a game in this time slot"
            conflicts.append(payload)
            continue

        suitable_rooms = [room for room in rooms if room.capacity >= request.player_count]
        available_room = next(
            (
                room
                for room in suitable_rooms
                if not any(
                    date_value == game_date
                    and room_id == room.id
                    and slots_overlap(slot, request.slot_type)
                    for date_value, slot, room_id in occupied_rooms
                )
            ),
            None,
        )
        if available_room is None:
            payload["reason"] = (
                "no suitable room exists"
                if not suitable_rooms
                else "all suitable rooms are occupied in this time slot"
            )
            conflicts.append(payload)
            continue

        occupied_rooms.append((game_date, request.slot_type, available_room.id))
        occupied_dms.append((game_date, request.slot_type, username_key))
        payload["room"] = asdict(available_room)
        scheduled.append(payload)

    return {
        "period": {
            "start": week_start.isoformat(),
            "end": week_end.isoformat(),
            "timezone": "club local time",
        },
        "scheduled": scheduled,
        "conflicts": conflicts,
        "invalid_requests": invalid,
        "outside_period": outside_period,
        "summary": {
            "scheduled": len(scheduled),
            "conflicts": len(conflicts),
            "invalid_requests": len(invalid),
            "outside_period": len(outside_period),
        },
    }


def main() -> int:
    args = parse_args()
    week_start, week_end = next_week(args.reference_date)
    paths = sorted(args.requests_dir.glob("*.txt"), key=lambda path: path.name.casefold())

    parsed_requests: list[Request] = []
    parse_failures: list[dict[str, str]] = []
    for arrival_order, path in enumerate(paths, start=1):
        try:
            parsed_requests.append(parse_request(path, arrival_order))
        except (OSError, ValueError) as exc:
            parse_failures.append({"source_file": path.name, "reason": str(exc)})

    try:
        connection = connect_to_database()
        rooms, dms, systems, existing = load_reference_data(
            connection,
            week_start,
            week_end,
            include_existing=not args.ignore_existing_bookings,
        )
    except Exception as exc:
        print(f"Database error: {exc}", file=sys.stderr)
        return 1
    finally:
        if "connection" in locals() and connection.is_connected():
            connection.close()

    result = build_schedule(
        parsed_requests,
        rooms,
        dms,
        systems,
        existing,
        week_start,
        week_end,
    )
    result["invalid_requests"] = parse_failures + result["invalid_requests"]
    result["summary"]["invalid_requests"] = len(result["invalid_requests"])

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(
        json.dumps(result, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"Wrote {args.output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
