import subprocess
import tempfile
import time
import wave
from dataclasses import dataclass
from pathlib import Path

from track_length import LengthDetector, NoteReader, TrackLength, format_time


class ConversionError(Exception):
    pass


class ConversionCancelled(Exception):
    pass


@dataclass(frozen=True)
class ConversionOptions:
    vsid_path: Path
    ffmpeg_path: Path
    output_folder: Path
    output_format: str
    bitrate: str
    chip: str
    fade_seconds: float
    fallback_seconds: float
    detect_length: bool


class ToolRunner:
    def __init__(self, cancel_event):
        self.cancel_event = cancel_event
        self.poll_seconds = 0.1

    def run(self, command, timeout_seconds, log_path):
        deadline = time.monotonic() + timeout_seconds
        with open(log_path, "wb") as log:
            process = subprocess.Popen(
                [str(part) for part in command],
                stdin=subprocess.DEVNULL,
                stdout=log,
                stderr=subprocess.STDOUT,
                creationflags=subprocess.CREATE_NO_WINDOW,
            )
            try:
                while process.poll() is None:
                    if self.cancel_event.is_set():
                        raise ConversionCancelled()
                    if time.monotonic() > deadline:
                        raise ConversionError(f"{Path(command[0]).name} did not finish in time")
                    time.sleep(self.poll_seconds)
            finally:
                if process.poll() is None:
                    process.kill()
                    process.wait()
        return process.returncode


class Converter:
    def __init__(self, options, song_lengths, cancel_event, report):
        self.options = options
        self.song_lengths = song_lengths
        self.cancel_event = cancel_event
        self.report = report
        self.runner = ToolRunner(cancel_event)
        self.length_detector = LengthDetector()
        self.scan_stages_seconds = (240, 720)
        self.startup_seconds = 10
        self.sample_rate = 44100
        self.render_speed = 2
        self.wav_header_bytes = 44
        self.chip_models = {"6581": "256", "8580": "257"}

    def resolve_length(self, sid, song):
        if self.song_lengths:
            known_length = self.song_lengths.find(sid.path, song)
            if known_length:
                return known_length
        if self.options.detect_length:
            for scan_seconds in self.scan_stages_seconds:
                self.report(f"finding length ({scan_seconds // 60} min scan)")
                detected_length = self.scan_length(sid, song, scan_seconds)
                if detected_length:
                    return detected_length
        return TrackLength(self.options.fallback_seconds, "default", False)

    def scan_length(self, sid, song, scan_seconds):
        with self.temporary_folder() as folder:
            dump_path = Path(folder) / "registers.txt"
            sound_arguments = ("-warp", "-sounddev", "dump", "-soundarg", dump_path)
            self.run_vsid(sid, song, scan_seconds, sound_arguments, folder)
            if not dump_path.exists():
                raise ConversionError("vsid did not write a register dump")
            with open(dump_path, encoding="latin-1") as dump:
                reader = NoteReader(sid.cycles_per_second)
                notes = reader.read(self.cancellable(dump))
            if notes and notes[-1].seconds > scan_seconds * 1.1:
                raise ConversionError("vsid register dump has unexpected timing")
            return self.length_detector.detect(notes, scan_seconds)

    def cancellable(self, lines):
        for line in lines:
            if self.cancel_event.is_set():
                raise ConversionCancelled()
            yield line

    def convert(self, sid, song, length, output_path):
        fade_seconds = min(self.options.fade_seconds, length.seconds)
        total_seconds = length.seconds + (fade_seconds if length.fade_after_end else 0)
        with self.temporary_folder() as folder:
            wav_path = Path(folder) / "render.wav"
            render_seconds = total_seconds + self.startup_seconds
            sound_arguments = (
                "-sounddev", "dump",
                "-soundarg", Path(folder) / "registers.txt",
                "-soundrecdev", "wav",
                "-soundrecarg", wav_path,
                "-soundrate", self.sample_rate * self.render_speed,
                "-speed", self.render_speed * 100,
                "-soundoutput", "1",
            )
            self.report(f"rendering (about {format_time(render_seconds / self.render_speed)})")
            self.run_vsid(sid, song, render_seconds, sound_arguments, folder)
            self.check_render(wav_path, total_seconds)
            self.report("encoding")
            self.encode(sid, song, wav_path, output_path, total_seconds, fade_seconds, folder)

    def run_vsid(self, sid, song, seconds, sound_arguments, folder):
        command = [
            self.options.vsid_path, "-default", "-console", "-minimized",
            *sound_arguments, *self.chip_arguments(sid),
            "-limitcycles", int(seconds * sid.cycles_per_second),
            "-tune", song, sid.path,
        ]
        self.runner.run(command, seconds * 2 + 60, Path(folder) / "vsid.log")

    def chip_arguments(self, sid):
        model = self.chip_models.get(self.options.chip)
        if not model:
            return ()
        video_standard = ("-ntsc",) if sid.is_ntsc else ()
        return ("-keepenv", *video_standard, "-sidenginemodel", model)

    def check_render(self, wav_path, needed_seconds):
        try:
            with wave.open(str(wav_path), "rb") as recording:
                frame_bytes = recording.getnchannels() * recording.getsampwidth()
                audio_bytes = wav_path.stat().st_size - self.wav_header_bytes
                frames = min(recording.getnframes(), audio_bytes // frame_bytes)
                rendered_seconds = frames / self.sample_rate
        except (OSError, EOFError, wave.Error, ZeroDivisionError) as error:
            raise ConversionError(f"vsid did not write a usable WAV ({error})") from error
        if rendered_seconds < needed_seconds:
            raise ConversionError(
                f"vsid stopped after {rendered_seconds:.0f}s of {needed_seconds:.0f}s")

    def encode(self, sid, song, wav_path, output_path, total_seconds, fade_seconds, folder):
        filters = [
            f"asetrate={self.sample_rate}",
            "silenceremove=start_periods=1:start_threshold=-60dB",
            f"atrim=duration={total_seconds:.3f}",
        ]
        if fade_seconds > 0:
            fade_start = total_seconds - fade_seconds
            filters.append(f"afade=t=out:st={fade_start:.3f}:d={fade_seconds:.3f}")
        encoded_path = Path(folder) / f"encoded{output_path.suffix}"
        codec_arguments = ("-c:a", "pcm_s16le")
        if self.options.output_format == "mp3":
            codec_arguments = ("-c:a", "libmp3lame", "-b:a", self.options.bitrate,
                               "-id3v2_version", "3")
        title = sid.title if sid.song_count == 1 else f"{sid.title} ({song}/{sid.song_count})"
        command = [
            self.options.ffmpeg_path, "-y", "-hide_banner", "-loglevel", "error",
            "-i", wav_path, "-af", ",".join(filters), *codec_arguments,
            "-metadata", f"title={title}",
            "-metadata", f"artist={sid.author}",
            "-metadata", f"copyright={sid.released}",
            "-metadata", f"track={song}/{sid.song_count}",
            encoded_path,
        ]
        log_path = Path(folder) / "ffmpeg.log"
        if self.runner.run(command, total_seconds + 60, log_path) != 0:
            message = log_path.read_text(encoding="utf-8", errors="replace").strip()
            raise ConversionError(f"ffmpeg failed: {message[-200:]}")
        output_path.parent.mkdir(parents=True, exist_ok=True)
        output_path.write_bytes(encoded_path.read_bytes())

    def temporary_folder(self):
        return tempfile.TemporaryDirectory(prefix="sid2mp3-", ignore_cleanup_errors=True)
