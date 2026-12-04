#!/usr/bin/env python3
"""Convert the public-domain Free Exercise DB into LiftLog's seed assets.

Source: https://github.com/yuhonas/free-exercise-db (public domain, Unlicense).

Usage:
    git clone --depth 1 https://github.com/yuhonas/free-exercise-db.git
    python3 tool/build_exercise_seed.py free-exercise-db assets/exercises

Writes:
    assets/exercises/exercises.json      one record per exercise
    assets/exercises/images/<slug>.webp  start-position photo, max 400 px

Needs Pillow with WebP support. The output is committed, so this only runs
when the seed is refreshed. test/data/exercise_seed_asset_test.dart checks
the output against the app's enums.
"""

import json
import re
import sys
import uuid
from pathlib import Path

from PIL import Image

# Fixed namespace: seeded exercise IDs are stable across builds and installs,
# so backups and CSV imports keep pointing at the same exercise.
SEED_NAMESPACE = uuid.UUID("6f1c2b0e-8a3d-4f5e-9b7a-2c4d6e8f0a1b")
SEED_VERSION = 1
IMAGE_MAX_PX = 400
WEBP_QUALITY = 65

MUSCLES = {
    "abdominals": "abs",
    "abductors": "abductors",
    "adductors": "adductors",
    "biceps": "biceps",
    "calves": "calves",
    "chest": "chest",
    "forearms": "forearms",
    "glutes": "glutes",
    "hamstrings": "hamstrings",
    "lats": "lats",
    "lower back": "lowerBack",
    "middle back": "upperBack",
    "neck": "neck",
    "quadriceps": "quads",
    "shoulders": "shoulders",
    "traps": "traps",
    "triceps": "triceps",
}

EQUIPMENT = {
    "barbell": "barbell",
    "dumbbell": "dumbbell",
    "cable": "cable",
    "machine": "machine",
    "kettlebells": "kettlebell",
    "bands": "band",
    "body only": "bodyweight",
    "medicine ball": "medicineBall",
    "exercise ball": "exerciseBall",
    "foam roll": "foamRoller",
    "e-z curl bar": "ezBar",
    "other": "other",
    None: "other",
}

DISTANCE_CARDIO = re.compile(r"Bicycl|Bike|Jogging|Running|Walking|Rowing|Skating|Prowler")
CARRIES = re.compile(r"Farmer|Yoke|Rickshaw Carry|Sled|Drag")
WEIGHTED_BODYWEIGHT = {"Weighted Pull Ups", "Weighted Bench Dip"}


def exercise_type(e):
    """Pick one of LiftLog's eight exercise types for a source record."""
    name, equipment, category = e["name"], e["equipment"], e["category"]
    if category == "cardio":
        return "distanceDuration" if DISTANCE_CARDIO.search(name) else "duration"
    if category == "stretching" or e["force"] == "static" or equipment == "foam roll":
        return "duration"
    if CARRIES.search(name):
        return "weightDistance"
    if "Assisted" in name:
        return "assistedBodyweight"
    if name in WEIGHTED_BODYWEIGHT:
        return "weightedBodyweight"
    if equipment == "bands":
        return "repsOnly"
    if equipment in ("body only", "exercise ball") and "Weighted" not in name:
        return "bodyweightReps"
    return "weightReps"


def slug(source_id):
    return re.sub(r"[^a-z0-9_-]+", "_", source_id.lower()).strip("_")


def main(source_dir, out_dir):
    source_dir, out_dir = Path(source_dir), Path(out_dir)
    records = json.loads((source_dir / "dist" / "exercises.json").read_text())
    images_dir = out_dir / "images"
    images_dir.mkdir(parents=True, exist_ok=True)
    for old in images_dir.glob("*.webp"):
        old.unlink()

    out = []
    for e in sorted(records, key=lambda r: r["name"].lower()):
        primaries = [MUSCLES[m] for m in e["primaryMuscles"]]
        secondaries = [MUSCLES[m] for m in e["secondaryMuscles"]]
        # One exercise lists two primary muscles; we keep one primary.
        primary, extra = primaries[0], primaries[1:]
        secondaries = [m for m in dict.fromkeys(extra + secondaries) if m != primary]

        image = None
        if e["images"]:
            name = slug(e["id"]) + ".webp"
            with Image.open(source_dir / "exercises" / e["images"][0]) as im:
                im = im.convert("RGB")
                im.thumbnail((IMAGE_MAX_PX, IMAGE_MAX_PX))
                im.save(images_dir / name, "WEBP", quality=WEBP_QUALITY, method=6)
            image = "assets/exercises/images/" + name

        out.append({
            "id": str(uuid.uuid5(SEED_NAMESPACE, e["id"])),
            "sourceId": e["id"],
            "name": e["name"],
            "type": exercise_type(e),
            "category": e["category"],
            "equipment": EQUIPMENT[e["equipment"]],
            "primaryMuscle": primary,
            "secondaryMuscles": secondaries,
            "instructions": [s.strip() for s in e["instructions"] if s.strip()],
            "image": image,
        })

    payload = {"version": SEED_VERSION, "source": "free-exercise-db", "exercises": out}
    (out_dir / "exercises.json").write_text(
        json.dumps(payload, ensure_ascii=False, indent=1) + "\n"
    )
    print(f"{len(out)} exercises, {sum(1 for r in out if r['image'])} images")


if __name__ == "__main__":
    main(*sys.argv[1:3])
