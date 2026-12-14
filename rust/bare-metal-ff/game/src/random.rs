pub struct Random {
    state: u32,
}

impl Random {
    pub fn new(seed: u32) -> Self {
        Self { state: seed.max(1) }
    }

    pub fn next_unit(&mut self) -> f32 {
        self.state ^= self.state << 13;
        self.state ^= self.state >> 17;
        self.state ^= self.state << 5;
        (self.state >> 8) as f32 / (1u32 << 24) as f32
    }
}

pub fn unit_hash(value: i32, salt: u32) -> f32 {
    let mut mixed = (value as u32).wrapping_mul(0x9E37_79B9) ^ salt.wrapping_mul(0x85EB_CA6B);
    mixed ^= mixed >> 16;
    mixed = mixed.wrapping_mul(0x7FEB_352D);
    mixed ^= mixed >> 15;
    mixed = mixed.wrapping_mul(0x846C_A68B);
    mixed ^= mixed >> 16;
    (mixed >> 8) as f32 / (1u32 << 24) as f32
}

pub fn floor_to_i32(value: f32) -> i32 {
    let truncated = value as i32;
    if (truncated as f32) > value { truncated - 1 } else { truncated }
}
