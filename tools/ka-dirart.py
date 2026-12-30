import argparse
import re
import sys
from pathlib import Path


class DirArtText:
    def __init__(self):
        self.line_length = 16
        self.last_letter_code = 0x5F
        self.invert_mark = "~"
        self.invert_offset = 0x40
        self.invertible_codes = (set(range(0x41, 0x60)) | set(range(0xC0, 0xE0))) - {0x4D, 0x54, 0xCD}
        self.inverted_codes = {code - self.invert_offset for code in self.invertible_codes}
        self.printable_codes = set(range(0x20, 0x80)) | set(range(0xA1, 0x100)) | self.inverted_codes
        self.quote = 0x22
        self.graphics = {
            "╱": 0xCE,
            "╲": 0xCD,
            "╳": 0xD6,
            "▔": 0xB7,
            "▁": 0xAF,
            "▎": 0xB4,
            "▕": 0xAA,
            "─": 0xC0,
            "│": 0xDD,
            "┼": 0xDB,
            "├": 0xAB,
            "┤": 0xB3,
            "┬": 0xB2,
            "┴": 0xB1,
            "┌": 0xB0,
            "┐": 0xAE,
            "└": 0xAD,
            "┘": 0xBD,
            "╭": 0xD5,
            "╮": 0xC9,
            "╰": 0xCA,
            "╯": 0xCB,
            "⌊": 0xCC,
            "⌋": 0xBA,
            "▒": 0xA6,
            "▌": 0xA1,
            "▄": 0xA2,
            "▖": 0xBB,
            "▗": 0xAC,
            "▘": 0xBE,
            "▝": 0xBC,
            "▚": 0xBF,
            "●": 0xD1,
            "○": 0xD7,
            "♠": 0xC1,
            "♥": 0xD3,
            "♦": 0xDA,
            "♣": 0xD8,
            "£": 0x5C,
            "↑": 0x5E,
            "←": 0x5F,
        }
        self.symbols = {code: symbol for symbol, code in self.graphics.items()}

    def petscii(self, token):
        if len(token) > 1:
            return int(token[1:-1], 16)
        if token in self.graphics:
            return self.graphics[token]
        code = ord(token.upper())
        if 0x20 <= code <= self.last_letter_code:
            return code
        raise ValueError(f"no PETSCII code for '{token}', write it as {{hex}}")

    def inverted(self, token):
        code = self.petscii(token)
        if code not in self.invertible_codes:
            raise ValueError(f"'{token}' cannot be inverted in a C64 directory")
        return code - self.invert_offset

    def encode_tokens(self, tokens):
        codes = []
        is_inverted = False
        for token in tokens:
            if token == self.invert_mark:
                is_inverted = not is_inverted
            else:
                codes.append(self.inverted(token) if is_inverted else self.petscii(token))
        if is_inverted:
            raise ValueError(f"closing {self.invert_mark} is missing")
        return codes

    def encode_line(self, line, line_number):
        tokens = re.findall(r"\{[0-9A-Fa-f]{2}\}|.", line)
        try:
            codes = self.encode_tokens(tokens)
        except ValueError as error:
            raise ValueError(f"line {line_number}: {error}") from None
        if len(codes) > self.line_length:
            raise ValueError(f"line {line_number}: {len(codes)} characters, the limit is {self.line_length}")
        for code in codes:
            if code == self.quote or code not in self.printable_codes:
                raise ValueError(f"line {line_number}: ${code:02X} cannot be shown in a directory")
        return bytes(codes).ljust(self.line_length, b" ")

    def encode(self, text):
        lines = text.rstrip().splitlines()
        return [self.encode_line(line.rstrip(), number) for number, line in enumerate(lines, 1)]

    def decode(self, name):
        shown = ""
        for code in name:
            if code in self.inverted_codes:
                shown += f"{self.invert_mark}{self.decode([code + self.invert_offset])}{self.invert_mark}"
            elif code in self.symbols:
                shown += self.symbols[code]
            elif 0x20 <= code <= self.last_letter_code:
                shown += chr(code)
            elif code == 0xA0:
                shown += " "
            else:
                shown += f"{{{code:02X}}}"
        return shown.replace(self.invert_mark * 2, "")


class D64:
    def __init__(self, path):
        self.sectors_per_track = [21] * 17 + [19] * 7 + [18] * 6 + [17] * 10
        self.valid_sizes = {174848, 175531, 196608, 197376}
        self.sector_size = 256
        self.directory_track = 18
        self.bam_sector = 0
        self.directory_sector_order = [1, 4, 7, 10, 13, 16, 2, 5, 8, 11, 14, 17, 3, 6, 9, 12, 15, 18]
        self.entries_per_sector = 8
        self.entry_size = 32
        self.file_types = ["DEL", "SEQ", "PRG", "USR", "REL"]
        self.closed_del = 0x80
        self.disk_name_offset = 0x90
        self.path = path
        self.image = bytearray(path.read_bytes())
        if len(self.image) not in self.valid_sizes:
            raise ValueError(f"{path} is not a D64 image")

    def offset(self, track, sector):
        return (sum(self.sectors_per_track[: track - 1]) + sector) * self.sector_size

    def sector(self, track, sector):
        start = self.offset(track, sector)
        return self.image[start : start + self.sector_size]

    def write_directory_sector(self, sector, data):
        start = self.offset(self.directory_track, sector)
        self.image[start : start + self.sector_size] = data

    def disk_name(self):
        header = self.sector(self.directory_track, self.bam_sector)
        return bytes(header[self.disk_name_offset : self.disk_name_offset + 16])

    def directory_chain(self):
        track, sector = self.directory_track, self.directory_sector_order[0]
        chain = []
        while track != 0:
            if track != self.directory_track or sector in chain or sector >= 19:
                raise ValueError("the directory of this disk is damaged or not standard")
            chain.append(sector)
            track, sector = self.sector(track, sector)[:2]
        return chain

    def entries(self):
        found = []
        for sector in self.directory_chain():
            data = self.sector(self.directory_track, sector)
            for start in range(0, self.sector_size, self.entry_size):
                entry = bytearray(data[start : start + self.entry_size])
                if entry[2] != 0:
                    found.append(entry)
        return found

    def blocks(self, entry):
        return int.from_bytes(entry[30:32], "little")

    def type_name(self, entry):
        index = entry[2] & 0x07
        return self.file_types[index] if index < len(self.file_types) else "???"

    def is_dirart(self, entry):
        return self.type_name(entry) == "DEL" and self.blocks(entry) == 0

    def dirart_entry(self, name):
        entry = bytearray(self.entry_size)
        entry[2] = self.closed_del
        entry[5:21] = name
        return entry

    def bam_position(self, sector):
        track_entry = self.offset(self.directory_track, self.bam_sector) + 4 * self.directory_track
        return track_entry, track_entry + 1 + sector // 8, 1 << (sector % 8)

    def is_free(self, sector):
        _, bitmap, mask = self.bam_position(sector)
        return bool(self.image[bitmap] & mask)

    def mark_sector(self, sector, free):
        if self.is_free(sector) == free:
            return
        free_count, bitmap, mask = self.bam_position(sector)
        self.image[bitmap] ^= mask
        self.image[free_count] += 1 if free else -1

    def write_entries(self, entries):
        old_chain = self.directory_chain()
        first_sector = self.directory_sector_order[0]
        usable = [
            sector
            for sector in self.directory_sector_order
            if sector == first_sector or sector in old_chain or self.is_free(sector)
        ]
        sector_count = max(1, -(-len(entries) // self.entries_per_sector))
        if sector_count > len(usable):
            raise ValueError(f"{len(entries)} entries do not fit, there is room for {len(usable) * self.entries_per_sector}")
        for sector in old_chain:
            self.write_directory_sector(sector, bytes(self.sector_size))
            self.mark_sector(sector, True)
        chain = usable[:sector_count]
        for position, sector in enumerate(chain):
            data = bytearray(self.sector_size)
            first = position * self.entries_per_sector
            for index, entry in enumerate(entries[first : first + self.entries_per_sector]):
                start = index * self.entry_size
                data[start + 2 : start + self.entry_size] = entry[2:]
            is_last = position == len(chain) - 1
            data[0:2] = bytes([0, 0xFF]) if is_last else bytes([self.directory_track, chain[position + 1]])
            self.write_directory_sector(sector, data)
            self.mark_sector(sector, False)

    def replace_dirart(self, names):
        files = [entry for entry in self.entries() if not self.is_dirart(entry)]
        self.write_entries(files + [self.dirart_entry(name) for name in names])
        return len(files)

    def save(self):
        unfinished = self.path.with_name(self.path.name + ".tmp")
        try:
            unfinished.write_bytes(bytes(self.image))
            unfinished.replace(self.path)
        except PermissionError:
            raise ValueError(f"{self.path} is locked or read-only, close it in DirMaster or the emulator and try again") from None
        finally:
            unfinished.unlink(missing_ok=True)


def show(disk, art_text):
    print(f'0 "{art_text.decode(disk.disk_name())}"')
    for entry in disk.entries():
        print(f'{disk.blocks(entry):<4} "{art_text.decode(entry[5:21])}" {disk.type_name(entry)}')


def main():
    default_art = Path(__file__).with_suffix(".txt")
    parser = argparse.ArgumentParser(
        description="Puts directory art on a D64 disk image. "
        "Files on the disk are kept, art that is already there is replaced."
    )
    parser.add_argument("disk", type=Path, help="D64 image to change")
    parser.add_argument(
        "art",
        type=Path,
        nargs="?",
        default=default_art,
        help=f"UTF-8 text file with up to 16 characters per line, {{hex}} gives any PETSCII code, ~TEXT~ inverts (default: {default_art.name})",
    )
    action = parser.add_mutually_exclusive_group()
    action.add_argument("-c", "--clean", action="store_true", help="remove all directory art, keep the files")
    action.add_argument("--show", action="store_true", help="only show the directory, change nothing")
    arguments = parser.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")
    art_text = DirArtText()
    try:
        disk = D64(arguments.disk)
        if not arguments.show:
            names = [] if arguments.clean else art_text.encode(arguments.art.read_text(encoding="utf-8-sig"))
            file_count = disk.replace_dirart(names)
            disk.save()
            result = "art removed" if arguments.clean else f"{len(names)} art lines written"
            print(f"{arguments.disk.name}: {file_count} files kept, {result}")
        show(disk, art_text)
    except (OSError, ValueError) as error:
        sys.exit(f"Error: {error}")


if __name__ == "__main__":
    main()
