import hashlib
import math
import re
from dataclasses import dataclass
from pathlib import Path


@dataclass(frozen=True)
class TrackLength:
    seconds: float
    source: str
    fade_after_end: bool


@dataclass(frozen=True)
class Note:
    seconds: float
    voice: int
    waveform: int
    semitone: int


def parse_time(text):
    match = re.fullmatch(r"(?:(\d+):)?(\d+(?:\.\d+)?)", text.strip())
    if not match:
        raise ValueError(f"'{text}' is not a time, use m:ss")
    return int(match.group(1) or 0) * 60 + float(match.group(2))


def format_time(seconds):
    minutes, remainder = divmod(round(seconds), 60)
    return f"{minutes}:{remainder:02d}"


class SongLengthDatabase:
    def __init__(self, path):
        self.times_by_md5 = {}
        with open(path, encoding="latin-1") as database:
            for line in database:
                md5, separator, times = line.strip().partition("=")
                if separator and len(md5) == 32:
                    self.times_by_md5[md5.lower()] = times.split()

    def find(self, sid_path, song):
        md5 = hashlib.md5(Path(sid_path).read_bytes()).hexdigest()
        times = self.times_by_md5.get(md5, ())
        if song > len(times):
            return None
        return TrackLength(parse_time(times[song - 1]), "HVSC", True)


class NoteReader:
    def __init__(self, cycles_per_second):
        self.cycles_per_second = cycles_per_second
        self.pitch_settle_cycles = 8000
        self.gate_bit = 1
        self.registers = [0] * 25
        self.clock = 0
        self.pending = []
        self.notes = []

    def read(self, dump_lines):
        for line in dump_lines:
            fields = line.split()
            if len(fields) != 3:
                continue
            try:
                elapsed, address, value = map(int, fields)
            except ValueError:
                continue
            self.clock += elapsed
            self.collect_settled_notes()
            self.write_register(address, value)
        self.clock += self.pitch_settle_cycles
        self.collect_settled_notes()
        return self.notes

    def write_register(self, address, value):
        if not 0 <= address < len(self.registers):
            return
        voice, register = divmod(address, 7)
        if voice < 3 and register == 4:
            gate_opened = value & self.gate_bit and not self.registers[address] & self.gate_bit
            if gate_opened:
                self.pending.append((self.clock, voice, value & 0xF0))
        self.registers[address] = value

    def collect_settled_notes(self):
        while self.pending and self.pending[0][0] + self.pitch_settle_cycles <= self.clock:
            started, voice, waveform = self.pending.pop(0)
            frequency = self.registers[voice * 7] | self.registers[voice * 7 + 1] << 8
            semitone = round(12 * math.log2(frequency)) if frequency else 0
            self.notes.append(Note(started / self.cycles_per_second, voice, waveform, semitone))


class LengthDetector:
    def __init__(self):
        self.minimum_repeat_seconds = 45
        self.silence_means_end_seconds = 15
        self.timing_tolerance_seconds = 0.045
        self.final_note_seconds = 3

    def detect(self, notes, scanned_seconds):
        if not notes:
            return None
        if scanned_seconds - notes[-1].seconds > self.silence_means_end_seconds:
            seconds = notes[-1].seconds - notes[0].seconds + self.final_note_seconds
            return TrackLength(seconds, "ends", True)

        with_pitch = [(note.voice, note.waveform, note.semitone) for note in notes]
        without_pitch = [(note.voice, note.waveform) for note in notes]
        for tokens in (with_pitch, without_pitch):
            repeat_index = self.find_repeat(tokens, [note.seconds for note in notes])
            if repeat_index is not None:
                seconds = notes[repeat_index].seconds - notes[0].seconds
                return TrackLength(seconds, "loops", True)
        return None

    def find_repeat(self, tokens, times):
        count = len(tokens)
        match_lengths = self.prefix_match_lengths(tokens[::-1])
        for period in range(1, count):
            matched = match_lengths[period]
            if matched == 0:
                continue
            repeat_index = count - matched
            repeated_seconds = times[-1] - times[repeat_index]
            period_seconds = times[-1] - times[-1 - period]
            if repeated_seconds < max(self.minimum_repeat_seconds, period_seconds * 0.95):
                continue
            lags = [times[index] - times[index - period] for index in range(repeat_index, count)]
            if max(lags) - min(lags) <= self.timing_tolerance_seconds:
                return repeat_index
        return None

    def prefix_match_lengths(self, tokens):
        count = len(tokens)
        lengths = [0] * count
        left = right = 0
        for index in range(1, count):
            if index < right:
                lengths[index] = min(right - index, lengths[index - left])
            while (index + lengths[index] < count
                   and tokens[lengths[index]] == tokens[index + lengths[index]]):
                lengths[index] += 1
            if index + lengths[index] > right:
                left, right = index, index + lengths[index]
        return lengths
