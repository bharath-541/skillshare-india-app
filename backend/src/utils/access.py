import time

from fastapi import HTTPException
from sqlalchemy import select

from ..models.orm import Course, Project, TeamMember, User


def has_access(db, user):
    if (
        user.plan
        and user.plan_expires
        and (user.plan_expires > time.time())
        or (user.trial_started and user.trial_started + 7 * 86400 > time.time())
    ):
        return True
    owner = db.scalar(
        select(User)
        .join(TeamMember, User.id == TeamMember.owner_id)
        .where(
            TeamMember.member_id == user.id,
            User.plan == "Team",
            User.plan_expires > time.time(),
        )
    )
    return owner is not None


def require_access(db, user):
    if not has_access(db, user):
        raise HTTPException(403, "Start your trial or activate a membership first.")


def published_course(db, course_id):
    course = db.get(Course, course_id)
    if course is None or not course.published:
        raise HTTPException(404, "Class not found.")
    return course


def project_or_404(db, project_id):
    project = db.get(Project, project_id)
    if project is None:
        raise HTTPException(404, "Project not found.")
    return project
