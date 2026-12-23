from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).parent
PROGRAM = HERE / "happynew27-uncrunched.prg"
OUTPUT = HERE / "happynew27.packed"

SYS_TOKEN = 0x9E
MIN_MATCH = 2
MAX_MATCH = 256
MAX_CANDIDATES = 400
END_OF_DATA = 255
MEMORY_END = 0x10000


def gamma_bits(value):
    return 2 * value.bit_length() - 1


def literal_cost():
    return 9


def match_cost(length, offset):
    return 1 + gamma_bits(length - 1) + gamma_bits(((offset - 1) >> 8) + 1) + 8


def find_matches(data, position, candidates):
    matches = []
    longest = MIN_MATCH - 1
    limit = min(MAX_MATCH, len(data) - position)
    for candidate in reversed(candidates[-MAX_CANDIDATES:]):
        if longest == limit:
            break
        if data[candidate:candidate + longest + 1] != data[position:position + longest + 1]:
            continue
        length = longest + 1
        while length < limit and data[candidate + length] == data[position + length]:
            length += 1
        matches.append((position - candidate, longest + 1, length))
        longest = length
    return matches


def all_matches(data):
    positions = defaultdict(list)
    matches = []
    for position in range(len(data)):
        key = data[position:position + MIN_MATCH]
        matches.append(find_matches(data, position, positions[key]) if len(key) == MIN_MATCH else [])
        positions[key].append(position)
    return matches


def cheapest_path(data):
    matches = all_matches(data)
    costs = [0] * (len(data) + 1)
    choices = [None] * len(data)
    for position in reversed(range(len(data))):
        costs[position] = literal_cost() + costs[position + 1]
        for offset, shortest, longest in matches[position]:
            for length in range(shortest, longest + 1):
                cost = match_cost(length, offset) + costs[position + length]
                if cost < costs[position]:
                    costs[position] = cost
                    choices[position] = (length, offset)
    return choices


class Stream:
    def __init__(self):
        self.data = bytearray()
        self.bits_left = 0
        self.bits_index = 0

    def bit(self, value):
        if self.bits_left == 0:
            self.bits_index = len(self.data)
            self.data.append(0)
            self.bits_left = 8
        self.bits_left -= 1
        self.data[self.bits_index] |= value << self.bits_left

    def gamma(self, value):
        for shift in reversed(range(value.bit_length() - 1)):
            self.bit(1)
            self.bit((value >> shift) & 1)
        self.bit(0)

    def byte(self, value):
        self.data.append(value)


def crunch(data):
    choices = cheapest_path(data)
    stream = Stream()
    consumed = []
    position = 0
    while position < len(data):
        if choices[position] is None:
            stream.bit(0)
            stream.byte(data[position])
            position += 1
        else:
            length, offset = choices[position]
            stream.bit(1)
            stream.gamma(length - 1)
            stream.gamma(((offset - 1) >> 8) + 1)
            stream.byte((offset - 1) & 0xFF)
            position += length
        consumed.append((position, len(stream.data)))
    stream.bit(1)
    stream.gamma(1)
    stream.gamma(END_OF_DATA)
    return bytes(stream.data), consumed


def entry_address(data):
    start = data.index(SYS_TOKEN) + 1
    return int(data[start:data.index(0, start)].decode("ascii").strip(" ()"))


def main():
    program = PROGRAM.read_bytes()
    load_address = int.from_bytes(program[:2], "little")
    data = program[2:]
    packed, consumed = crunch(data)
    packed_start = MEMORY_END - len(packed)
    for written, read in consumed:
        assert load_address + written <= packed_start + read, "Decrunching would overwrite packed data"
    header = load_address.to_bytes(2, "little") + entry_address(data).to_bytes(2, "little")
    OUTPUT.write_bytes(header + packed)
    print(f"{len(data)} -> {len(packed)} bytes")


main()
