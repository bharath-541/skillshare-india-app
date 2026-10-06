from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy.exc import IntegrityError
from starlette.responses import JSONResponse

from .config.database import ROOT, SessionLocal, engine, settings
from .middlewares.body_limit import BodyLimit
from .routes.auth_routes import router as auth_router
from .routes.community_routes import router as community_router
from .routes.course_routes import router as course_router
from .routes.creator_routes import router as creator_router
from .routes.membership_routes import router as membership_router
from .routes.payment_routes import router as payment_router
from .routes.state_routes import router as state_router
from .routes.workshop_routes import router as workshop_router
from .utils.seed import seed


@asynccontextmanager
async def lifespan(_):
    from alembic import command
    from alembic.config import Config

    config = Config(str(ROOT / "alembic.ini"))
    command.upgrade(config, "head")
    with SessionLocal() as db:
        seed(db)
    yield
    engine.dispose()


app = FastAPI(title="Skillshare India API", version="1.0.0", lifespan=lifespan)
app.add_middleware(BodyLimit)
app.add_middleware(
    CORSMiddleware,
    allow_origins=[s.strip() for s in settings.cors_origins.split(",")],
    allow_methods=["GET", "POST", "PUT", "DELETE"],
    allow_headers=["Authorization", "Content-Type"],
)


async def conflict(_, __):
    return JSONResponse(
        {
            "detail": "This item already exists or was changed by another request. Refresh and try again."
        },
        status_code=409,
    )


async def headers(request, call_next):
    response = await call_next(request)
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["Cache-Control"] = "no-store"
    return response


app.add_exception_handler(IntegrityError, conflict)
app.middleware("http")(headers)
app.include_router(auth_router)
app.include_router(course_router)
app.include_router(community_router)
app.include_router(workshop_router)
app.include_router(membership_router)
app.include_router(creator_router)
app.include_router(state_router)
app.include_router(payment_router)
