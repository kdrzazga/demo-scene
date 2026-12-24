import struct
from dataclasses import dataclass
from pathlib import Path

PAL_CYCLES_PER_SECOND = 985248
NTSC_CYCLES_PER_SECOND = 1022730


class InvalidSidFile(Exception):
    pass


@dataclass(frozen=True)
class SidFile:
    path: Path
    title: str
    author: str
    released: str
    song_count: int
    start_song: int
    is_ntsc: bool
    chip: str

    @property
    def cycles_per_second(self):
        return NTSC_CYCLES_PER_SECOND if self.is_ntsc else PAL_CYCLES_PER_SECOND


def decode_text(raw):
    return raw.split(b"\0", 1)[0].decode("latin-1").strip()


def read_sid_file(path):
    path = Path(path)
    data = path.read_bytes()
    if len(data) < 0x76 or data[:4] not in (b"PSID", b"RSID"):
        raise InvalidSidFile(f"{path.name} is not a PSID/RSID file")

    version = struct.unpack_from(">H", data, 4)[0]
    song_count, start_song = struct.unpack_from(">HH", data, 14)
    has_flags = version >= 2 and len(data) >= 0x78
    flags = struct.unpack_from(">H", data, 0x76)[0] if has_flags else 0
    chip_names = ("unknown", "6581", "8580", "6581/8580")

    return SidFile(
        path=path,
        title=decode_text(data[0x16:0x36]) or path.stem,
        author=decode_text(data[0x36:0x56]),
        released=decode_text(data[0x56:0x76]),
        song_count=max(1, song_count),
        start_song=max(1, start_song),
        is_ntsc=(flags >> 2) & 3 == 2,
        chip=chip_names[(flags >> 4) & 3],
    )
