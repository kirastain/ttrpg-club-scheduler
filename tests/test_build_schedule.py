import importlib.util
import sys
import unittest
from datetime import date, datetime
from pathlib import Path


MODULE_PATH = Path(__file__).parents[1] / "scripts" / "build_schedule.py"
SPEC = importlib.util.spec_from_file_location("build_schedule", MODULE_PATH)
assert SPEC and SPEC.loader
build_schedule = importlib.util.module_from_spec(SPEC)
sys.modules[SPEC.name] = build_schedule
SPEC.loader.exec_module(build_schedule)


class BuildScheduleTests(unittest.TestCase):
    def test_next_week_is_monday_through_sunday(self):
        self.assertEqual(
            build_schedule.next_week(date(2026, 7, 26)),
            (date(2026, 7, 27), date(2026, 8, 2)),
        )

    def test_all_day_overlaps_both_half_day_slots(self):
        self.assertTrue(build_schedule.slots_overlap("all_day", "morning"))
        self.assertTrue(build_schedule.slots_overlap("evening", "all_day"))
        self.assertFalse(build_schedule.slots_overlap("morning", "evening"))

    def test_all_request_fixtures_parse(self):
        request_dir = Path(__file__).parents[1] / "requests"
        paths = sorted(request_dir.glob("*.txt"))
        parsed = [
            build_schedule.parse_request(path, index)
            for index, path in enumerate(paths, start=1)
        ]
        self.assertEqual(len(parsed), 14)
        self.assertTrue(all(request.player_count > 0 for request in parsed))

    def test_first_request_wins_dm_conflict(self):
        common = {
            "telegram_username": "alina_rolls",
            "game_type": "one_shot",
            "system": "Dungeons & Dragons 5e",
            "requested_start": datetime(2026, 8, 3, 12, 0),
            "player_count": 4,
            "description": "Test",
            "additional_info": "",
            "dm_name": "Alina Volkova",
            "slot_type": "morning",
        }
        requests = [
            build_schedule.Request("01.txt", 1, title="First", **common),
            build_schedule.Request("02.txt", 2, title="Second", **common),
        ]
        result = build_schedule.build_schedule(
            requests=requests,
            rooms=[
                build_schedule.Room(1, "Room A", 4),
                build_schedule.Room(2, "Room B", 4),
            ],
            known_dms={"alina_rolls": "Alina Volkova"},
            known_systems={"dungeons & dragons 5e"},
            existing_bookings=[],
            week_start=date(2026, 8, 3),
            week_end=date(2026, 8, 9),
        )
        self.assertEqual([item["title"] for item in result["scheduled"]], ["First"])
        self.assertEqual([item["title"] for item in result["conflicts"]], ["Second"])


if __name__ == "__main__":
    unittest.main()
