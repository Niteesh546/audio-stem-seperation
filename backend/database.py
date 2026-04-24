from sqlalchemy import create_engine, Column, String, Float, JSON, Integer
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import sessionmaker
import datetime

# SQLite database file
SQLALCHEMY_DATABASE_URL = "sqlite:///./songs.db"

engine = create_engine(SQLALCHEMY_DATABASE_URL, connect_args={"check_same_thread": False})
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

class Song(Base):
    __tablename__ = "songs"

    id = Column(String, primary_key=True, index=True)
    title = Column(String)
    created_at = Column(String, default=lambda: datetime.datetime.now().isoformat())
    
    # Metadata
    bpm = Column(Float)
    key = Column(String)
    duration = Column(Float)
    time_signature = Column(Integer, default=4)
    
    # JSON Data
    stems = Column(JSON)   
    lyrics = Column(JSON)  
    chords = Column(JSON)
    sections = Column(JSON) # NEW: Stores [{start, end, label}...]

# Create tables
Base.metadata.create_all(bind=engine)

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()