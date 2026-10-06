import base64
import io
import time
import uuid

from fastapi import Depends, HTTPException, Response
from PIL import Image, UnidentifiedImageError
from sqlalchemy import delete
from sqlalchemy.orm import Session

from ..config.database import get_db
from ..middlewares.auth import current_user
from ..models.orm import Comment, Like, Project
from ..models.schemas import CommentInput, ProjectInput
from ..utils.access import project_or_404, published_course, require_access


def submit(body: ProjectInput, user=Depends(current_user), db: Session = Depends(get_db)):
    course = published_course(db, body.courseId)
    if not course.data.get("externalCourse"):
        require_access(db, user)
    image = course.data["image"]
    if body.uploaded:
        try:
            raw = base64.b64decode(body.image, validate=True)
            if len(raw) > 500 * 1024:
                raise ValueError()
            with Image.open(io.BytesIO(raw)) as check:
                if (
                    check.format not in ("PNG", "JPEG", "WEBP")
                    or check.width * check.height > 16000000
                ):
                    raise ValueError()
                check.verify()
            image = base64.b64encode(raw).decode()
        except (
            ValueError,
            UnidentifiedImageError,
            OSError,
            Image.DecompressionBombError,
        ):
            raise HTTPException(
                422, "Upload a valid PNG, JPG or WebP up to 500 KB and 16 megapixels."
            ) from None
    item = Project(
        id=str(uuid.uuid4()),
        user_id=user.id,
        course_id=body.courseId,
        title=body.title,
        description=body.description,
        image=image,
        uploaded=body.uploaded,
        created_at=time.time(),
    )
    db.add(item)
    db.commit()
    return {"id": item.id}


def like(project_id: str, user=Depends(current_user), db: Session = Depends(get_db)):
    project_or_404(db, project_id)
    if db.get(Like, (user.id, project_id)) is None:
        db.add(Like(user_id=user.id, project_id=project_id))
    db.commit()
    return {"liked": True}


def unlike(project_id: str, user=Depends(current_user), db: Session = Depends(get_db)):
    db.execute(delete(Like).where(Like.user_id == user.id, Like.project_id == project_id))
    db.commit()
    return Response(status_code=204)


def comment(
    project_id: str,
    body: CommentInput,
    user=Depends(current_user),
    db: Session = Depends(get_db),
):
    project_or_404(db, project_id)
    db.add(
        Comment(
            id=str(uuid.uuid4()),
            user_id=user.id,
            project_id=project_id,
            text=body.text,
            created_at=time.time(),
        )
    )
    db.commit()
    return {"created": True}


def project_image(project_id: str, db: Session = Depends(get_db)):
    project = project_or_404(db, project_id)
    if not project.uploaded:
        raise HTTPException(404, "No uploaded image for this project.")
    raw = base64.b64decode(project.image)
    with Image.open(io.BytesIO(raw)) as image:
        media_type = Image.MIME[image.format]
    return Response(content=raw, media_type=media_type)
