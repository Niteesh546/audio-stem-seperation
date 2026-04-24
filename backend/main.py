from fastapi import FastAPI, UploadFile, File, HTTPException, Query, Depends, Form, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from sqlalchemy.orm import Session
import shutil
import uuid
import logging
import os
from pathlib import Path
from typing import List, Optional, Dict, Any
from pydantic import BaseModel

# Import internal modules
from separator import separator_instance
from analyzer import analyzer_instance
from database import get_db, Song, engine

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Mini-Moises Backend", version="3.3.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"], 
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

BASE_DIR = Path(__file__).resolve().parent
STATIC_DIR = BASE_DIR / "static"
UPLOAD_DIR = STATIC_DIR / "uploads"
STEMS_DIR = STATIC_DIR / "stems"

UPLOAD_DIR.mkdir(parents=True, exist_ok=True)
STEMS_DIR.mkdir(parents=True, exist_ok=True)

app.mount("/static", StaticFiles(directory=str(STATIC_DIR)), name="static")

class SongUpdate(BaseModel):
    bpm: Optional[float] = None
    time_signature: Optional[int] = None
    key: Optional[str] = None
    lyrics: Optional[List[Dict[str, Any]]] = None
    chords: Optional[List[Dict[str, Any]]] = None

@app.get("/songs")
def get_songs(db: Session = Depends(get_db)):
    return db.query(Song).order_by(Song.created_at.desc()).all()

@app.delete("/songs/{song_id}")
def delete_song(song_id: str, db: Session = Depends(get_db)):
    song = db.query(Song).filter(Song.id == song_id).first()
    if not song:
        raise HTTPException(status_code=404, detail="Song not found")
    shutil.rmtree(STEMS_DIR / song_id, ignore_errors=True)
    db.delete(song)
    db.commit()
    return {"message": "Deleted"}

@app.post("/process")
async def process_audio(
    request: Request,
    file: UploadFile = File(...), 
    stem_count: int = Form(4), 
    db: Session = Depends(get_db)
):
    song_id = str(uuid.uuid4())
    song_stems_dir = STEMS_DIR / song_id
    
    # Extract clean title for AI prompting
    clean_title = Path(file.filename).stem.replace("_", " ").replace("-", " ")

    file_ext = file.filename.split('.')[-1]
    input_filename = f"{song_id}.{file_ext}"
    input_path = UPLOAD_DIR / input_filename
    
    try:
        with open(input_path, "wb") as buffer:
            shutil.copyfileobj(file.file, buffer)
        
        # 1. Separate Stems
        stems_map = separator_instance.separate_audio(str(input_path), str(song_stems_dir), stems=stem_count)
        
        # 2. Analyze (Pass vocals + song title for context!)
        # FIX: Explicitly retrieve the vocals path from the separator output
        vocals_path = stems_map.get('vocals')
        
        # Pass both vocals_path AND song_title to enable the Hybrid Lyrics strategy
        analysis = analyzer_instance.analyze_song(
            str(input_path), 
            vocals_path=vocals_path, 
            song_title=clean_title
        )
        
        # 3. Generate URLs
        base_url = str(request.base_url).rstrip("/")
        stem_urls = {name: f"{base_url}/static/stems/{song_id}/{name}.mp3" for name in stems_map.keys()}

        # 4. Save
        new_song = Song(
            id=song_id,
            title=file.filename,
            bpm=analysis['bpm'],
            key=analysis['key'],
            duration=analysis['duration'],
            time_signature=analysis['time_signature'],
            sections=analysis['sections'],
            stems=stem_urls,
            lyrics=analysis['lyrics'],
            chords=analysis['chords']
        )
        db.add(new_song)
        db.commit()
        db.refresh(new_song)
        return new_song

    except Exception as e:
        logger.error(f"Process Failed: {e}")
        shutil.rmtree(song_stems_dir, ignore_errors=True)
        raise HTTPException(500, str(e))

@app.put("/songs/{song_id}")
def update_song(song_id: str, update: SongUpdate, db: Session = Depends(get_db)):
    song = db.query(Song).filter(Song.id == song_id).first()
    if not song: raise HTTPException(404, "Not Found")
    
    if update.bpm is not None: song.bpm = update.bpm
    if update.time_signature is not None: song.time_signature = update.time_signature
    if update.key is not None: song.key = update.key
    if update.lyrics is not None: song.lyrics = update.lyrics
    if update.chords is not None: song.chords = update.chords
    
    db.commit()
    db.refresh(song)
    return song

@app.get("/shift")
async def shift_pitch(request: Request, song_id: str, semitones: int = Query(...)):
    import torchaudio
    import torchaudio.functional as F
    
    base_url = str(request.base_url).rstrip("/")
    original_dir = STEMS_DIR / song_id
    shift_id = f"{song_id}_shift_{semitones}"
    shift_dir = STEMS_DIR / shift_id
    
    try:
        should_generate = True
        if shift_dir.exists():
            if len(list(shift_dir.glob("*.mp3"))) > 0:
                should_generate = False
        
        if should_generate:
            shift_dir.mkdir(parents=True, exist_ok=True)
            found_files = list(original_dir.glob("*.mp3"))
            if not found_files:
                if shift_dir.exists(): shutil.rmtree(shift_dir)
                raise HTTPException(404, "Original stems not found on server")

            for src_path in found_files:
                stem_name = src_path.name 
                wav, sr = torchaudio.load(str(src_path))
                if semitones != 0: 
                    wav = F.pitch_shift(wav, sr, n_steps=semitones)
                torchaudio.save(str(shift_dir / stem_name), wav, sr, format="mp3")

        found_stems = {}
        for f in shift_dir.glob("*.mp3"):
            found_stems[f.stem] = f"{base_url}/static/stems/{shift_id}/{f.name}"
            
        return {"stems": found_stems}

    except Exception as e:
        logger.error(f"Shift Error: {str(e)}")
        if shift_dir.exists() and should_generate:
            shutil.rmtree(shift_dir)
        raise HTTPException(500, detail=f"Shift failed: {str(e)}")

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)