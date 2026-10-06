from sqlalchemy import (
    JSON,
    Boolean,
    Column,
    Float,
    ForeignKey,
    Integer,
    String,
    UniqueConstraint,
)

from ..config.database import Base


class User(Base):
    __tablename__ = "users"
    id = Column(String(36), primary_key=True)
    email = Column(String(254), unique=True, nullable=False)
    name = Column(String(80), nullable=False)
    password_hash = Column(String(255), nullable=False)
    role = Column(String(20), nullable=False, default="learner")
    trial_started = Column(Float)
    plan = Column(String(20))
    plan_expires = Column(Float)
    created_at = Column(Float, nullable=False)


class LoginSession(Base):
    __tablename__ = "sessions"
    token_hash = Column(String(64), primary_key=True)
    user_id = Column(
        String(36),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    expires_at = Column(Float, nullable=False, index=True)


class Course(Base):
    __tablename__ = "courses"
    id = Column(String(36), primary_key=True)
    owner_id = Column(String(36), ForeignKey("users.id"), index=True)
    data = Column(JSON, nullable=False)
    published = Column(Boolean, nullable=False, default=True)


class Saved(Base):
    __tablename__ = "saved_courses"
    user_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    course_id = Column(
        String(36),
        ForeignKey("courses.id", ondelete="CASCADE"),
        primary_key=True,
        index=True,
    )


class Enrollment(Base):
    __tablename__ = "enrollments"
    user_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    course_id = Column(
        String(36),
        ForeignKey("courses.id", ondelete="CASCADE"),
        primary_key=True,
        index=True,
    )


class Completion(Base):
    __tablename__ = "completions"
    user_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    course_id = Column(
        String(36),
        ForeignKey("courses.id", ondelete="CASCADE"),
        primary_key=True,
        index=True,
    )
    chapter = Column(Integer, primary_key=True)
    completed_at = Column(Float, nullable=False)


class Project(Base):
    __tablename__ = "projects"
    id = Column(String(36), primary_key=True)
    user_id = Column(String(36), ForeignKey("users.id"), nullable=False, index=True)
    course_id = Column(String(36), ForeignKey("courses.id"), nullable=False, index=True)
    title = Column(String(80), nullable=False)
    description = Column(String(1500), nullable=False)
    image = Column(String, nullable=False)
    uploaded = Column(Boolean, nullable=False, default=False)
    created_at = Column(Float, nullable=False, index=True)


class Comment(Base):
    __tablename__ = "comments"
    id = Column(String(36), primary_key=True)
    project_id = Column(
        String(36),
        ForeignKey("projects.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    user_id = Column(String(36), ForeignKey("users.id"), nullable=False, index=True)
    text = Column(String(500), nullable=False)
    created_at = Column(Float, nullable=False)


class Like(Base):
    __tablename__ = "project_likes"
    user_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    project_id = Column(
        String(36),
        ForeignKey("projects.id", ondelete="CASCADE"),
        primary_key=True,
        index=True,
    )


class Workshop(Base):
    __tablename__ = "workshops"
    id = Column(String(36), primary_key=True)
    data = Column(JSON, nullable=False)
    starts_at = Column(Float, nullable=False)
    capacity = Column(Integer, nullable=False)
    # Atomic counter prevents overselling even with concurrent bookings.
    booked = Column(Integer, nullable=False, default=0)


class Booking(Base):
    __tablename__ = "bookings"
    user_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    workshop_id = Column(
        String(36),
        ForeignKey("workshops.id", ondelete="CASCADE"),
        primary_key=True,
        index=True,
    )


class TeamMember(Base):
    __tablename__ = "team_members"
    owner_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    member_id = Column(
        String(36),
        ForeignKey("users.id", ondelete="CASCADE"),
        primary_key=True,
        index=True,
    )
    __table_args__ = (UniqueConstraint("member_id"),)


class PaymentOrder(Base):
    __tablename__ = "payment_orders"
    id = Column(String(36), primary_key=True)
    user_id = Column(String(36), ForeignKey("users.id"), nullable=False, index=True)
    razorpay_order_id = Column(String(100), unique=True)
    payment_id = Column(String(100), unique=True)
    plan = Column(String(20), nullable=False)
    amount = Column(Integer, nullable=False)
    currency = Column(String(3), nullable=False, default="INR")
    status = Column(String(20), nullable=False, default="created")
    created_at = Column(Float, nullable=False, index=True)
    paid_at = Column(Float)
