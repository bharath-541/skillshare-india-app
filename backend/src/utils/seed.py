import json
import time

from ..config.database import ROOT
from ..models.orm import Course, Workshop


def seed(db):
    for data in json.loads((ROOT / "src/utils/catalog.json").read_text()):
        if db.get(Course, data["id"]) is None:
            db.add(Course(id=data["id"], data=data, published=True))
    day = int(time.time() // 86400) * 86400
    for i, title, teacher, category, image, offset in [
        (
            "w1",
            "Your first brand moodboard",
            "Ananya Mehta",
            "Design",
            "design",
            2 * 86400 + 45000,
        ),
        (
            "w2",
            "A photo walk, wherever you are",
            "Rohan Kapoor",
            "Photography",
            "photography",
            4 * 86400 + 37800,
        ),
        (
            "w3",
            "Write your opening paragraph",
            "Mira Sen",
            "Writing",
            "writing",
            6 * 86400 + 48600,
        ),
    ]:
        if db.get(Workshop, i) is None:
            db.add(
                Workshop(
                    id=i,
                    starts_at=day + offset,
                    capacity=30,
                    booked=0,
                    data={
                        "id": i,
                        "title": title,
                        "teacher": teacher,
                        "category": category,
                        "image": image,
                        "minutes": 60,
                        "meetingUrl": None,
                    },
                )
            )
    db.commit()
