import os
import torch
import torchaudio
import logging
from demucs.apply import apply_model
from demucs.pretrained import get_model

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

try:
    torchaudio.set_audio_backend("soundfile")
except:
    pass

class AudioSeparator:
    def __init__(self):
        self.device = self._get_device()
        self.models = {} # Cache models

    def _get_device(self):
        if torch.backends.mps.is_available(): return torch.device("mps")
        elif torch.cuda.is_available(): return torch.device("cuda")
        return torch.device("cpu")

    def get_or_load_model(self, model_name):
        if model_name not in self.models:
            logger.info(f"Loading model: {model_name}...")
            model = get_model(name=model_name)
            model.to(self.device)
            model.eval()
            self.models[model_name] = model
        return self.models[model_name]

    def separate_audio(self, input_path: str, output_dir: str, stems=4):
        """
        Separates audio. 
        stems=4 -> htdemucs_ft (Drums, Bass, Other, Vocals)
        stems=6 -> htdemucs_6s (Drums, Bass, Other, Vocals, Guitar, Piano)
        """
        model_name = 'htdemucs_6s' if stems == 6 else 'htdemucs_ft'
        model = self.get_or_load_model(model_name)
        
        try:
            logger.info(f"Starting separation ({model_name}) for: {input_path}")
            
            file_ext = input_path.split('.')[-1].lower()
            format_hint = 'mp4' if file_ext == 'm4a' else file_ext
            wav, sr = torchaudio.load(input_path, format=format_hint)
            
            ref = wav.mean(0)
            wav = (wav - ref.mean()) / ref.std()
            
            with torch.no_grad():
                sources = apply_model(
                    model,
                    wav[None],
                    device=self.device,
                    shifts=1,
                    split=True,
                    overlap=0.25,
                    progress=False
                )[0]

            sources = sources * ref.std() + ref.mean()
            stem_names = model.sources
            output_files = {}
            
            os.makedirs(output_dir, exist_ok=True)

            for source, name in zip(sources, stem_names):
                stem_filename = f"{name}.mp3"
                stem_path = os.path.join(output_dir, stem_filename)
                
                # Normalize volume
                max_vol = source.abs().max()
                if max_vol > 0:
                    source = source / max_vol * 0.9
                
                torchaudio.save(stem_path, source, sr, format="mp3")
                output_files[name] = stem_path
                logger.info(f"Saved {name}: {stem_path}")

            return output_files

        except Exception as e:
            logger.error(f"Separation Error: {str(e)}")
            raise e

separator_instance = AudioSeparator()
