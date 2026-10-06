import uuid

from fastapi import Depends, HTTPException
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from ..config.database import get_db
from ..middlewares.auth import current_user
from ..models.orm import Completion, Course, Enrollment, Project
from ..models.schemas import DraftInput


def draft(body: DraftInput, user=Depends(current_user), db: Session = Depends(get_db)):
    user.role = "teacher"
    data = body.model_dump()
    cid = str(uuid.uuid4())
    data.update(
        id=cid,
        teacher=user.name,
        role="Course creator",
        bio=f"Creative courses by {user.name}.",
        image={"Photography": "photography", "Writing": "writing"}.get(body.category, "design"),
        project=body.description,
        students=0,
        rating=0.0,
        sample=False,
    )
    db.add(Course(id=cid, owner_id=user.id, data=data, published=False))
    db.commit()
    return {"id": cid}


def edit_draft(
    course_id: str,
    body: DraftInput,
    user=Depends(current_user),
    db: Session = Depends(get_db),
):
    course = db.get(Course, course_id)
    if course is None or course.owner_id != user.id:
        raise HTTPException(404, "Your class was not found.")
    if course.published:
        raise HTTPException(409, "Published classes cannot be edited in this version.")
    course.data = {**course.data, **body.model_dump()}
    db.commit()
    return {"saved": True}


def publish(course_id: str, user=Depends(current_user), db: Session = Depends(get_db)):
    course = db.get(Course, course_id)
    if course is None or course.owner_id != user.id:
        raise HTTPException(404, "Your class was not found.")
    if not course.data.get("lessons"):
        raise HTTPException(
            422, "Add at least one chapter with a hosted HTTPS video before publishing."
        )
    course.published = True
    db.commit()
    return {"published": True}


def analytics(user=Depends(current_user), db: Session = Depends(get_db)):
    ids = list(db.scalars(select(Course.id).where(Course.owner_id == user.id)))
    return {
        "students": db.scalar(
            select(func.count(func.distinct(Enrollment.user_id))).where(
                Enrollment.course_id.in_(ids)
            )
        ),
        "projects": db.scalar(
            select(func.count()).select_from(Project).where(Project.course_id.in_(ids))
        ),
        "completedChapters": db.scalar(
            select(func.count()).select_from(Completion).where(Completion.course_id.in_(ids))
        ),
        "courses": len(ids),
    }


def read_draft(course_id: str, user=Depends(current_user), db: Session = Depends(get_db)):
    course = db.get(Course, course_id)
    if course is None or course.owner_id != user.id:
        raise HTTPException(404, "Your class was not found.")
    return {**course.data, "published": course.published}
