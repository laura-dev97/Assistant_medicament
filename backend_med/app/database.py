import os
from pathlib import Path
from sqlalchemy import create_engine
from sqlalchemy.orm import declarative_base, sessionmaker

BASE_DIR = Path(__file__).resolve().parent.parent
database_url = os.getenv("DATABASE_URL")

if os.getenv("RENDER") and not database_url:
    raise RuntimeError(
        "DATABASE_URL doit pointer vers une base persistante sur Render "
        "(PostgreSQL ou SQLite sur disque persistant)."
    )

DATABASE_URL = (database_url or f"sqlite:///{BASE_DIR / 'medecine.db'}").strip()
if not DATABASE_URL:
    raise RuntimeError("DATABASE_URL ne peut pas être vide.")

if DATABASE_URL.startswith("postgres://"):
    DATABASE_URL = DATABASE_URL.replace("postgres://", "postgresql+psycopg://", 1)
elif DATABASE_URL.startswith("postgresql://"):
    DATABASE_URL = DATABASE_URL.replace("postgresql://", "postgresql+psycopg://", 1)

engine_options = {"pool_pre_ping": True}
if DATABASE_URL.startswith("sqlite:"):
    engine_options["connect_args"] = {"check_same_thread": False}

engine = create_engine(DATABASE_URL, **engine_options)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
