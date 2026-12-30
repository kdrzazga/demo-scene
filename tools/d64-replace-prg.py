import argparse
import sys
from pathlib import Path


class D64:
    def __init__(self, path):
        self.sectors_per_track = [21] * 17 + [19] * 7 + [18] * 6 + [17] * 5
        self.valid_sizes = {174848, 175531}
        self.sector_size = 256
        self.data_bytes_per_sector = 254
        self.directory_track = 18
        self.data_tracks = list(range(17, 0, -1)) + list(range(19, 36))
        self.interleave = 10
        self.entry_size = 32
        self.prg_type = 2
        self.padding = 0xA0
        self.path = path
        self.image = bytearray(path.read_bytes())
        if len(self.image) not in self.valid_sizes:
            raise ValueError(f"{path} is not a 35-track D64 image")

    def offset(self, track, sector):
        if not 1 <= track <= len(self.sectors_per_track) or sector >= self.sectors_per_track[track - 1]:
            raise ValueError(f"{self.path.name} is damaged, it links to track {track} sector {sector}")
        return (sum(self.sectors_per_track[: track - 1]) + sector) * self.sector_size

    def chain(self, track, sector):
        visited = []
        while track != 0:
            if (track, sector) in visited:
                raise ValueError(f"{self.path.name} is damaged, a file links back to itself")
            visited.append((track, sector))
            start = self.offset(track, sector)
            track, sector = self.image[start], self.image[start + 1]
        return visited

    def program_entries(self):
        entries = []
        for track, sector in self.chain(self.directory_track, 1):
            start = self.offset(track, sector)
            for position in range(start, start + self.sector_size, self.entry_size):
                if self.image[position + 2] & 0x07 == self.prg_type:
                    entries.append(position)
        return entries

    def name(self, entry):
        return bytes(self.image[entry + 5 : entry + 21]).rstrip(bytes([self.padding])).decode("latin-1")

    def find_program(self, wanted_name):
        entries = self.program_entries()
        if wanted_name:
            entries = [entry for entry in entries if self.name(entry) == wanted_name.upper()]
        if not entries:
            raise ValueError(f"no program {wanted_name or ''} on {self.path.name}".replace("  ", " "))
        return entries[0]

    def bam_position(self, track, sector):
        track_entry = self.offset(self.directory_track, 0) + 4 * track
        return track_entry, track_entry + 1 + sector // 8, 1 << (sector % 8)

    def is_free(self, track, sector):
        _, bitmap, mask = self.bam_position(track, sector)
        return bool(self.image[bitmap] & mask)

    def mark_sector(self, track, sector, free):
        if self.is_free(track, sector) == free:
            return
        free_count, bitmap, mask = self.bam_position(track, sector)
        self.image[bitmap] ^= mask
        self.image[free_count] += 1 if free else -1

    def allocate(self, count):
        allocated = []
        for track in self.data_tracks:
            sector_count = self.sectors_per_track[track - 1]
            candidate = 0
            while len(allocated) < count:
                order = [(candidate + step) % sector_count for step in range(sector_count)]
                sector = next((sector for sector in order if self.is_free(track, sector)), None)
                if sector is None:
                    break
                self.mark_sector(track, sector, False)
                allocated.append((track, sector))
                candidate = (sector + self.interleave) % sector_count
        if len(allocated) < count:
            raise ValueError(f"{count} blocks do not fit on {self.path.name}, only {len(allocated)} are free")
        return allocated

    def replace_program(self, entry, program):
        for track, sector in self.chain(self.image[entry + 3], self.image[entry + 4]):
            self.mark_sector(track, sector, True)
        size = self.data_bytes_per_sector
        parts = [program[start : start + size] for start in range(0, len(program), size)]
        sectors = self.allocate(len(parts))
        for index, (part, (track, sector)) in enumerate(zip(parts, sectors)):
            is_last = index == len(parts) - 1
            link = (0, len(part) + 1) if is_last else sectors[index + 1]
            start = self.offset(track, sector)
            self.image[start : start + self.sector_size] = bytes(link) + part.ljust(size, b"\0")
        self.image[entry + 3 : entry + 5] = bytes(sectors[0])
        self.image[entry + 30 : entry + 32] = len(parts).to_bytes(2, "little")
        return len(parts)

    def save(self):
        unfinished = self.path.with_name(self.path.name + ".tmp")
        try:
            unfinished.write_bytes(bytes(self.image))
            unfinished.replace(self.path)
        except PermissionError:
            raise ValueError(f"{self.path} is locked or read-only, close it in DirMaster or the emulator and try again") from None
        finally:
            unfinished.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(
        description="Replaces one program on a D64 disk image. Its name, its place in the directory, "
        "directory art and all other files stay as they are."
    )
    parser.add_argument("disk", type=Path, help="D64 image to change")
    parser.add_argument("program", type=Path, help="PRG file to put on the disk")
    parser.add_argument("--name", help="name of the program on the disk (default: the first PRG)")
    arguments = parser.parse_args()
    try:
        program = arguments.program.read_bytes()
        if not program:
            raise ValueError(f"{arguments.program} is empty")
        disk = D64(arguments.disk)
        entry = disk.find_program(arguments.name)
        block_count = disk.replace_program(entry, program)
        disk.save()
        print(f"{arguments.disk.name}: {disk.name(entry)} replaced, {block_count} blocks")
    except (OSError, ValueError) as error:
        sys.exit(f"Error: {error}")


if __name__ == "__main__":
    main()
