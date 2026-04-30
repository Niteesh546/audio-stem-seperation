from fastapi import FastAPI, UploadFile, File, HTTPException, Query, Depends, Form, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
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
EXPORTS_DIR = STATIC_DIR / "exports"

UPLOAD_DIR.mkdir(parents=True, exist_ok=True)
STEMS_DIR.mkdir(parents=True, exist_ok=True)
EXPORTS_DIR.mkdir(parents=True, exist_ok=True)

app.mount("/static", StaticFiles(directory=str(STATIC_DIR)), name="static")

class SongUpdate(BaseModel):
    bpm: Optional[float] = None
    time_signature: Optional[int] = None
    key: Optional[str] = None
    lyrics: Optional[List[Dict[str, Any]]] = None
    chords: Optional[List[Dict[str, Any]]] = None

def _ensure_shifted_stems(song_id: str, semitones: int) -> Path:
    if semitones == 0:
        original_dir = STEMS_DIR / song_id
        if not original_dir.exists():
            raise HTTPException(404, "Original stems not found on server")
        return original_dir

    import torchaudio
    import torchaudio.functional as F

    original_dir = STEMS_DIR / song_id
    shift_id = f"{song_id}_shift_{semitones}"
    shift_dir = STEMS_DIR / shift_id

    if shift_dir.exists() and len(list(shift_dir.glob("*.mp3"))) > 0:
        return shift_dir

    shift_dir.mkdir(parents=True, exist_ok=True)
    found_files = list(original_dir.glob("*.mp3"))
    if not found_files:
        shutil.rmtree(shift_dir, ignore_errors=True)
        raise HTTPException(404, "Original stems not found on server")

    try:
        for src_path in found_files:
            wav, sr = torchaudio.load(str(src_path))
            wav = F.pitch_shift(wav, sr, n_steps=semitones)
            torchaudio.save(str(shift_dir / src_path.name), wav, sr, format="mp3")
    except Exception:
        shutil.rmtree(shift_dir, ignore_errors=True)
        raise

    return shift_dir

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
    base_url = str(request.base_url).rstrip("/")
    shift_id = f"{song_id}_shift_{semitones}"

    try:
        shift_dir = _ensure_shifted_stems(song_id, semitones)

        found_stems = {}
        for f in shift_dir.glob("*.mp3"):
            url_id = shift_id if semitones != 0 else song_id
            found_stems[f.stem] = f"{base_url}/static/stems/{url_id}/{f.name}"
            
        return {"stems": found_stems}

    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Shift Error: {str(e)}")
        raise HTTPException(500, detail=f"Shift failed: {str(e)}")

@app.get("/export")
async def export_mix(
    song_id: str,
    stems: List[str] = Query(...),
    semitones: int = Query(0),
):
    import torch
    import torchaudio
    import torchaudio.functional as F

    if not stems:
        raise HTTPException(400, "Select at least one stem to export")

    try:
        stem_dir = _ensure_shifted_stems(song_id, semitones)
        selected_paths = []

        for stem in stems:
            safe_stem = Path(stem).stem
            candidate = stem_dir / f"{safe_stem}.mp3"
            if candidate.exists():
                selected_paths.append(candidate)

        if not selected_paths:
            raise HTTPException(404, "Selected stems not found on server")

        mix = None
        sample_rate = None

        for path in selected_paths:
            wav, sr = torchaudio.load(str(path))
            if sample_rate is None:
                sample_rate = sr
            elif sr != sample_rate:
                wav = F.resample(wav, sr, sample_rate)

            if wav.shape[0] == 1:
                wav = wav.repeat(2, 1)
            elif wav.shape[0] > 2:
                wav = wav[:2, :]

            if mix is None:
                mix = wav
                continue

            max_len = max(mix.shape[1], wav.shape[1])
            if mix.shape[1] < max_len:
                mix = torch.nn.functional.pad(mix, (0, max_len - mix.shape[1]))
            if wav.shape[1] < max_len:
                wav = torch.nn.functional.pad(wav, (0, max_len - wav.shape[1]))
            mix = mix + wav

        if mix is None or sample_rate is None:
            raise HTTPException(500, "Unable to render mix")

        peak = torch.max(torch.abs(mix))
        if peak > 1:
            mix = mix / peak

        export_name = f"{song_id}_{uuid.uuid4().hex[:8]}_mix.mp3"
        export_path = EXPORTS_DIR / export_name
        torchaudio.save(str(export_path), mix, sample_rate, format="mp3")

        return FileResponse(
            str(export_path),
            media_type="audio/mpeg",
            filename=f"{song_id}_mix.mp3",
        )

    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Export Error: {str(e)}")
        raise HTTPException(500, detail=f"Export failed: {str(e)}")

@app.get("/waveform")
async def get_waveform(
    song_id: str,
    stem: str,
    semitones: int = Query(0),
    points: int = Query(120, ge=24, le=1000),
):
    import torch
    import torchaudio

    try:
        stem_dir = _ensure_shifted_stems(song_id, semitones)
        stem_path = stem_dir / f"{Path(stem).stem}.mp3"
        if not stem_path.exists():
            raise HTTPException(404, "Stem not found on server")

        wav, _ = torchaudio.load(str(stem_path))
        mono = wav.mean(dim=0).abs()
        if mono.numel() == 0:
            return {"waveform": []}

        chunk_size = max(1, mono.numel() // points)
        padded_len = chunk_size * points
        if mono.numel() < padded_len:
            mono = torch.nn.functional.pad(mono, (0, padded_len - mono.numel()))
        else:
            mono = mono[:padded_len]

        values = mono.reshape(points, chunk_size).amax(dim=1)
        peak = torch.max(values)
        if peak > 0:
            values = values / peak

        return {"waveform": [round(float(value), 4) for value in values]}

    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Waveform Error: {str(e)}")
        raise HTTPException(500, detail=f"Waveform failed: {str(e)}")

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
