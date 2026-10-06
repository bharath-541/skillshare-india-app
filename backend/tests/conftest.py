import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, event
from sqlalchemy.orm import sessionmaker

from src.app import app
from src.config.database import Base, get_db
from src.middlewares.auth import attempts
from src.utils.seed import seed


@pytest.fixture
def setup(tmp_path):
    engine = create_engine(
        f"sqlite:///{tmp_path / 'test.db'}",
        connect_args={"check_same_thread": False, "timeout": 30},
    )

    @event.listens_for(engine, "connect")
    def constraints(connection, _):
        connection.execute("PRAGMA foreign_keys=ON")

    Base.metadata.create_all(engine)
    factory = sessionmaker(engine, expire_on_commit=False)
    with factory() as db:
        seed(db)

    def database():
        with factory() as db:
            yield db

    app.dependency_overrides[get_db] = database
    attempts.clear()
    # No lifespan: tests use a disposable database and never migrate the user's data.
    client = TestClient(app)
    yield client, factory
    client.close()
    app.dependency_overrides.clear()
    engine.dispose()


def register(client, name="Aarav", email="aarav@example.com"):
    result = client.post(
        "/api/auth/register",
        json={"name": name, "email": email, "password": "Strong password 123!"},
    )
    assert result.status_code == 201, result.text
    data = result.json()
    return {"Authorization": "Bearer " + data["token"]}, data["user"]["id"]
