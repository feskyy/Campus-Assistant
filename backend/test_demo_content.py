"""Check catalog and timetable invariants against the canonical demo fixture."""

import json
import unittest
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = json.loads((ROOT / "backend/campus_demo.json").read_text(encoding="utf-8"))


def valid_interval(lesson):
    day, start, end = (lesson[key] for key in ("weekday", "startMinutes", "endMinutes"))
    return (
        all(type(value) is int for value in (day, start, end))
        and 1 <= day <= 7
        and 0 <= start < end <= 1440
    )


def overlapping_lessons(lessons, *resource_fields):
    by_resource_and_day = defaultdict(list)
    for lesson in lessons:
        key = (lesson["weekday"], *(lesson[field] for field in resource_fields))
        by_resource_and_day[key].append(lesson)

    for entries in by_resource_and_day.values():
        entries.sort(key=lambda item: item["startMinutes"])
        for index, left in enumerate(entries):
            for right in entries[index + 1:]:
                if right["startMinutes"] >= left["endMinutes"]:
                    break
                yield left["id"], right["id"]


class DemoContentTests(unittest.TestCase):
    def test_group_catalog(self):
        groups = DATA["groups"]
        self.assertEqual(len(groups), 16)
        self.assertEqual(len({group["id"] for group in groups}), 16)
        self.assertEqual(len({group["code"] for group in groups}), 16)
        self.assertEqual(
            {(g["id"], g["code"], g["programCode"], g["year"]) for g in groups},
            {
                (f"{program.lower()}-{suffix}", f"{program}-{suffix}", program, year)
                for program in ("CS", "SE", "IS", "CY")
                for year, suffix in enumerate(("211", "221", "231", "241"), 1)
            },
        )

    def test_original_cs_221_lessons(self):
        original = json.loads(
            (ROOT / "test/fixtures/cs_221_schedule.json").read_text(encoding="utf-8")
        )
        self.assertEqual(
            [lesson for lesson in DATA["schedule"] if lesson["group"] == "CS-221"],
            original,
        )

    def test_every_group_has_a_distinct_timetable(self):
        signatures = defaultdict(Counter)
        for lesson in DATA["schedule"]:
            fields = {k: v for k, v in lesson.items() if k not in ("id", "group")}
            signatures[lesson["group"]][json.dumps(fields, sort_keys=True)] += 1
        self.assertEqual(signatures.keys(), {g["code"] for g in DATA["groups"]})
        normalized = set()
        for group, signature in signatures.items():
            with self.subTest(group=group):
                self.assertTrue(10 <= signature.total() <= 15)
                key = frozenset(signature.items())
                self.assertNotIn(key, normalized)
                normalized.add(key)

    def test_identifiers_and_references(self):
        for name in ("groups", "schedule", "subjects", "teachers", "buildings", "news", "events"):
            with self.subTest(collection=name):
                self.assertEqual(len(DATA[name]), len({item["id"] for item in DATA[name]}))
        groups = {group["code"] for group in DATA["groups"]}
        subjects = {item["id"]: item for item in DATA["subjects"]}
        teachers = {item["id"] for item in DATA["teachers"]}
        rooms = {}
        for building in DATA["buildings"]:
            numbers = [room["number"] for room in building["rooms"]]
            self.assertEqual(len(numbers), len(set(numbers)), building["id"])
            rooms[building["id"]] = set(numbers)
        for lesson in DATA["schedule"]:
            with self.subTest(lesson=lesson["id"]):
                self.assertIn(lesson["group"], groups)
                self.assertIn(lesson["subjectId"], subjects)
                self.assertIn(lesson["teacherId"], teachers)
                self.assertIn(lesson["buildingId"], rooms)
                self.assertIn(lesson["room"], rooms[lesson["buildingId"]])

    def test_intervals_and_conflicts(self):
        for lesson in DATA["schedule"]:
            self.assertTrue(valid_interval(lesson), lesson["id"])
        for fields in (("group",), ("teacherId",), ("buildingId", "room")):
            with self.subTest(resource=fields):
                self.assertEqual(list(overlapping_lessons(DATA["schedule"], *fields)), [])

    def test_overlap_checker_detects_partial_overlaps_and_allows_adjacency(self):
        first = DATA["schedule"][0]
        for fields in (("group",), ("teacherId",), ("buildingId", "room")):
            with self.subTest(resource=fields):
                second = dict(first, id="test", startMinutes=first["endMinutes"] - 1,
                              endMinutes=first["endMinutes"] + 30)
                self.assertEqual(list(overlapping_lessons([first, second], *fields)),
                                 [(first["id"], second["id"])])
                second["weekday"] += 1
                self.assertEqual(list(overlapping_lessons([first, second], *fields)), [])
                second["weekday"] = first["weekday"]
                second["startMinutes"] = first["endMinutes"]
                self.assertEqual(list(overlapping_lessons([first, second], *fields)), [])
        other_building = dict(first, id="test", buildingId="library")
        self.assertEqual(list(overlapping_lessons([first, other_building], "buildingId", "room")), [])

    def test_interval_checker_rejects_invalid_inputs(self):
        first = DATA["schedule"][0]
        for changes in (
            {"weekday": 0}, {"weekday": 8}, {"weekday": True},
            {"startMinutes": -1}, {"endMinutes": 1441},
            {"endMinutes": first["startMinutes"]},
            {"endMinutes": first["startMinutes"] - 1},
            {"startMinutes": str(first["startMinutes"])},
        ):
            with self.subTest(changes=changes):
                self.assertFalse(valid_interval(dict(first, **changes)))
