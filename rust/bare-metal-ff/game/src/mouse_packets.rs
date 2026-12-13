#[derive(Clone, Copy, PartialEq, Debug)]
pub struct MousePacket {
    pub rightward: i32,
    pub downward: i32,
    pub left_button: bool,
    pub right_button: bool,
    pub middle_button: bool,
}

#[derive(Default)]
pub struct PacketDecoder {
    bytes: [u8; 3],
    received: usize,
}

impl PacketDecoder {
    pub fn accept(&mut self, byte: u8) -> Option<MousePacket> {
        let marks_packet_start = byte & 0x08 != 0;
        if self.received == 0 && !marks_packet_start {
            return None;
        }
        self.bytes[self.received] = byte;
        self.received += 1;
        if self.received < self.bytes.len() {
            return None;
        }
        self.received = 0;
        let [flags, horizontal, vertical] = self.bytes;
        let overflowed = flags & 0xC0 != 0;
        let signed = |magnitude: u8, sign_bit: u8| {
            let negative = flags & sign_bit != 0;
            magnitude as i32 - if negative { 256 } else { 0 }
        };
        Some(MousePacket {
            rightward: if overflowed { 0 } else { signed(horizontal, 0x10) },
            downward: if overflowed { 0 } else { -signed(vertical, 0x20) },
            left_button: flags & 0x01 != 0,
            right_button: flags & 0x02 != 0,
            middle_button: flags & 0x04 != 0,
        })
    }
}
