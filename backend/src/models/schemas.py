from typing import Literal

from pydantic import BaseModel, ConfigDict, EmailStr, Field, field_validator


class Input(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)


class Login(Input):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=False)
    email: EmailStr
    password: str = Field(min_length=10, max_length=128)


class Register(Login):
    name: str = Field(min_length=2, max_length=80)

    @field_validator("name", mode="before")
    @classmethod
    def trim_name(cls, value):
        return value.strip() if isinstance(value, str) else value


class PlanInput(Input):
    plan: Literal["Monthly", "Annual", "Team"]


class MemberInput(Input):
    email: EmailStr


class ProjectInput(Input):
    title: str = Field(min_length=3, max_length=80)
    description: str = Field(min_length=20, max_length=1500)
    courseId: str
    image: str = Field(default="", max_length=700000)
    uploaded: bool = False


class CommentInput(Input):
    text: str = Field(min_length=1, max_length=500)


class LessonInput(Input):
    title: str = Field(min_length=3, max_length=100)
    minutes: int = Field(ge=1, le=240)
    videoUrl: str

    @field_validator("videoUrl")
    @classmethod
    def https_video(cls, value):
        from urllib.parse import urlparse

        if urlparse(value).scheme != "https" or not urlparse(value).netloc:
            raise ValueError("Provide a hosted HTTPS video URL.")
        return value


class DraftInput(Input):
    title: str = Field(min_length=5, max_length=100)
    description: str = Field(min_length=20, max_length=1000)
    category: Literal["Design", "Photography", "Writing", "Marketing"]
    level: Literal["Beginner", "Intermediate", "Advanced"]
    lessons: list[LessonInput] = Field(default_factory=list, max_length=100)
