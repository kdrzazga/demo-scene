import re
import sys
from pathlib import Path

HERE = Path(__file__).parent


class KrisszExport:
    def __init__(self, path, charset_path):
        self.screen_address = 0x2800
        self.screen_columns = 40
        self.screen_rows = 25
        self.bytes_per_glyph = 8
        self.screen = self.screen_codes(path.read_text(encoding="utf-8"))
        self.charset = charset_path.read_bytes()

    def byte_values(self, line):
        statement = re.match(r"\s*BYTE\b(.*)", line, re.IGNORECASE)
        if not statement:
            return []
        tokens = re.findall(r"\$[0-9A-Fa-f]+|\d+", statement.group(1))
        return [int(token[1:], 16) if token.startswith("$") else int(token) for token in tokens]

    def screen_codes(self, source):
        screen_size = self.screen_columns * self.screen_rows
        has_origins = re.search(r"^\s*\*=\$", source, re.MULTILINE)
        values = []
        address = None
        for line in source.splitlines():
            origin = re.match(r"\s*\*=\$([0-9A-Fa-f]+)", line)
            if origin:
                address = int(origin.group(1), 16)
                continue
            if has_origins and address != self.screen_address:
                continue
            values += self.byte_values(line)
            if len(values) >= screen_size:
                break
        return values[:screen_size]

    def screen_code(self, row, column):
        return self.screen[row * self.screen_columns + column]

    def glyph_bits(self, screen_code):
        start = screen_code * self.bytes_per_glyph
        return int.from_bytes(self.charset[start : start + self.bytes_per_glyph], "big")


class DirectoryCharset:
    def __init__(self, export):
        self.quote = 0x22
        self.shifted_space = 0xA0
        self.line_end = 0x00
        self.executed_in_quotes = {0x0D, 0x14, 0x8D, 0x94}
        self.checkerboard = 0x66
        self.reversed_high_line = 0xC5
        self.ampersand = 0x26
        self.reversed_cross = 0xDB
        self.preferred_substitutes = {
            0xA0: self.checkerboard,
            0xE0: self.checkerboard,
            0xE3: self.reversed_high_line,
            0xA6: self.ampersand,
            0xAB: self.reversed_cross,
        }
        self.export = export
        self.petscii_by_screen_code = self.printable_in_quotes()
        self.substitutions = {}

    def printable_in_quotes(self):
        table = {}
        for screen_code in range(0x00, 0x20):
            table[screen_code] = screen_code + 0x40
        for screen_code in range(0x20, 0x40):
            table[screen_code] = screen_code
        for screen_code in range(0x40, 0x60):
            table[screen_code] = screen_code + 0x80
        table[0x60] = 0xE0
        for screen_code in range(0x61, 0x80):
            table[screen_code] = screen_code + 0x40
        for screen_code in range(0x80, 0xA0):
            table[screen_code] = screen_code - 0x80
        for screen_code in range(0xC0, 0xE0):
            table[screen_code] = screen_code - 0x40
        forbidden = self.executed_in_quotes | {self.quote, self.shifted_space, self.line_end}
        return {code: petscii for code, petscii in table.items() if petscii not in forbidden}

    def closest_printable(self, screen_code):
        wanted = self.export.glyph_bits(screen_code)
        return min(
            self.petscii_by_screen_code,
            key=lambda candidate: (bin(self.export.glyph_bits(candidate) ^ wanted).count("1"), candidate),
        )

    def petscii(self, screen_code):
        if screen_code in self.petscii_by_screen_code:
            return self.petscii_by_screen_code[screen_code]
        if screen_code not in self.substitutions:
            preferred = self.preferred_substitutes.get(screen_code, screen_code)
            is_printable = preferred in self.petscii_by_screen_code
            self.substitutions[screen_code] = preferred if is_printable else self.closest_printable(preferred)
        return self.petscii_by_screen_code[self.substitutions[screen_code]]


class DirArt:
    def __init__(self, export):
        self.name_length = 16
        self.left_columns = range(0, 16)
        self.left_rows = range(0, 25)
        self.right_columns = range(16, 32)
        self.right_rows = range(0, 4)
        self.blank = 0x20
        self.export = export
        self.charset = DirectoryCharset(export)

    def screen_lines(self):
        lines = [[self.export.screen_code(row, column) for column in self.left_columns] for row in self.left_rows]
        lines += [[self.export.screen_code(row, column) for column in self.right_columns] for row in self.right_rows]
        while lines and all(code == self.blank for code in lines[-1]):
            lines.pop()
        return lines

    def file_names(self):
        return [bytes(self.charset.petscii(code) for code in line) for line in self.screen_lines()]


class D64:
    def __init__(self, path):
        self.path = path
        self.sectors_per_track = [21] * 17 + [19] * 7 + [18] * 6 + [17] * 5
        self.directory_track = 18
        self.bam_sector = 0
        self.directory_sector_order = [1, 4, 7, 10, 13, 16, 2, 5, 8, 11, 14, 17, 3, 6, 9, 12, 15, 18]
        self.entries_per_sector = 8
        self.entry_size = 32
        self.closed_del = 0x80
        self.closed_type_mask = 0x80
        self.file_type_mask = 0x07
        self.del_type = 0
        self.image = bytearray(path.read_bytes())

    def offset(self, track, sector):
        return (sum(self.sectors_per_track[: track - 1]) + sector) * 256

    def sector(self, track, sector):
        start = self.offset(track, sector)
        return self.image[start : start + 256]

    def write_sector(self, track, sector, data):
        start = self.offset(track, sector)
        self.image[start : start + 256] = data

    def directory_chain(self):
        bam = self.sector(self.directory_track, self.bam_sector)
        track, sector = bam[0], bam[1]
        chain = []
        while track == self.directory_track and sector not in chain:
            chain.append(sector)
            data = self.sector(track, sector)
            track, sector = data[0], data[1]
        return chain

    def entries(self):
        result = []
        for sector in self.directory_chain():
            data = self.sector(self.directory_track, sector)
            for index in range(self.entries_per_sector):
                entry = bytearray(data[index * self.entry_size : (index + 1) * self.entry_size])
                if entry[2] != 0:
                    result.append(entry)
        return result

    def is_dirart(self, entry):
        is_del = entry[2] & self.file_type_mask == self.del_type
        blocks = int.from_bytes(entry[30:32], "little")
        return is_del and blocks == 0

    def dirart_entry(self, name):
        entry = bytearray(self.entry_size)
        entry[2] = self.closed_del
        entry[5:21] = name
        return entry

    def set_directory_sector_used(self, sector, used):
        bam_offset = self.offset(self.directory_track, self.bam_sector) + 4 * self.directory_track
        mask = 1 << (sector % 8)
        bitmap_index = bam_offset + 1 + sector // 8
        is_free = bool(self.image[bitmap_index] & mask)
        if used and is_free:
            self.image[bitmap_index] &= ~mask
            self.image[bam_offset] -= 1
        if not used and not is_free:
            self.image[bitmap_index] |= mask
            self.image[bam_offset] += 1

    def write_directory(self, entries):
        sector_count = max(1, -(-len(entries) // self.entries_per_sector))
        if sector_count > len(self.directory_sector_order):
            raise ValueError(f"{len(entries)} entries do not fit in the directory")
        for sector in self.directory_chain():
            self.set_directory_sector_used(sector, False)
            self.write_sector(self.directory_track, sector, bytes(256))
        chain = self.directory_sector_order[:sector_count]
        for position, sector in enumerate(chain):
            data = bytearray(256)
            batch = entries[position * self.entries_per_sector : (position + 1) * self.entries_per_sector]
            for index, entry in enumerate(batch):
                data[index * self.entry_size + 2 : (index + 1) * self.entry_size] = entry[2:]
            is_last = position == len(chain) - 1
            data[0], data[1] = (0x00, 0xFF) if is_last else (self.directory_track, chain[position + 1])
            self.write_sector(self.directory_track, sector, data)
            self.set_directory_sector_used(sector, True)

    def save(self):
        self.path.write_bytes(bytes(self.image))


def main():
    disk_path = Path(sys.argv[1]) if len(sys.argv) > 1 else HERE / "happynew27.d64"
    export_path = Path(sys.argv[2]) if len(sys.argv) > 2 else HERE / "dirart.asm"
    art = DirArt(KrisszExport(export_path, HERE / "dirart_charset.bin"))
    disk = D64(disk_path)
    programs = [entry for entry in disk.entries() if not disk.is_dirart(entry)]
    art_entries = [disk.dirart_entry(name) for name in art.file_names()]
    disk.write_directory(programs + art_entries)
    disk.save()
    print(f"{disk_path.name}: {len(programs)} files + {len(art_entries)} dirart lines")
    for screen_code, replacement in sorted(art.charset.substitutions.items()):
        print(f"  screen ${screen_code:02X} not printable in a directory, replaced with ${replacement:02X}")


if __name__ == "__main__":
    main()
