#!/usr/bin/env python3
"""Create a small demo data file in the app's JSON format.

Used by the CI smoke test to exercise a populated dashboard, and handy for
screenshots. It only writes to the path passed with --output, so it can never
silently overwrite a real user's data unless that path is given explicitly.

Usage:
  python3 scripts/make_demo_data.py
  python3 scripts/make_demo_data.py --output /tmp/countdowns.json
"""

from __future__ import annotations

import argparse
import json
import sys
import uuid
from datetime import datetime, timedelta, timezone
from pathlib import Path


def iso(moment: datetime) -> str:
    return moment.astimezone(timezone.utc).replace(microsecond=0).strftime("%Y-%m-%dT%H:%M:%SZ")


def build_events(now: datetime) -> list[dict]:
    future_specs = [
        ("产品发布", "🎯", timedelta(hours=3, minutes=20), "深呼吸，然后按下发布键。"),
        ("元旦旅行", "✈️", timedelta(days=5, hours=6), "高铁票和酒店已经订好啦。"),
        ("妈妈生日", "🎂", timedelta(days=12, hours=2), "提前订蛋糕，别忘了康乃馨。"),
    ]

    events: list[dict] = []
    for title, emoji, delta, note in future_specs:
        target = now + delta
        # Show a visible, realistic time-progress fill (~25%) in the hero card.
        created = now - delta * 0.33
        events.append(
            {
                "id": str(uuid.uuid4()).upper(),
                "title": title,
                "targetDate": iso(target),
                "note": note,
                "emoji": emoji,
                "reminderOffsets": [],
                "createdAt": iso(created),
            }
        )

    # One finished countdown so the "已结束" section is exercised as well.
    target = now - timedelta(hours=2)
    created = target - timedelta(days=7)
    events.append(
        {
            "id": str(uuid.uuid4()).upper(),
            "title": "读完这本书",
            "targetDate": iso(target),
            "note": "",
            "emoji": "📚",
            "reminderOffsets": [],
            "createdAt": iso(created),
        }
    )

    events.sort(key=lambda event: event["targetDate"])
    return events


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", "-o", help="write JSON to this file instead of stdout")
    args = parser.parse_args()

    now = datetime.now(timezone.utc).replace(microsecond=0)
    document = {"schemaVersion": 1, "events": build_events(now)}
    text = json.dumps(document, ensure_ascii=False, indent=2) + "\n"

    if args.output:
        output = Path(args.output).expanduser()
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text(text, encoding="utf-8")
        print(f"Wrote demo data to {output}")
    else:
        sys.stdout.write(text)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
