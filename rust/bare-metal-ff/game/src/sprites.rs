pub struct Image {
    pub width: usize,
    pub height: usize,
    pub pixels: &'static [u8],
}

include!(concat!(env!("OUT_DIR"), "/sprites.rs"));

pub struct Animation {
    pub frames: &'static [&'static Image],
    pub frames_per_second: usize,
}

impl Animation {
    pub fn frame_at(&self, elapsed_ticks: usize, ticks_per_second: usize) -> &'static Image {
        let frame_index = elapsed_ticks * self.frames_per_second / ticks_per_second;
        self.frames[frame_index % self.frames.len()]
    }

    pub fn frame_index_at(&self, elapsed_ticks: usize, ticks_per_second: usize) -> usize {
        (elapsed_ticks * self.frames_per_second / ticks_per_second) % self.frames.len()
    }
}

pub static DAMND_STAND: Animation = Animation {
    frames: &[
        &DAMND_STAND_1, &DAMND_STAND_2, &DAMND_STAND_2, &DAMND_STAND_3, &DAMND_STAND_2, &DAMND_STAND_3,
        &DAMND_STAND_2, &DAMND_STAND_3, &DAMND_STAND_1, &DAMND_STAND_2, &DAMND_STAND_1, &DAMND_STAND_1,
        &DAMND_STAND_2, &DAMND_STAND_2, &DAMND_STAND_1, &DAMND_STAND_1, &DAMND_STAND_1, &DAMND_STAND_1,
        &DAMND_STAND_1, &DAMND_STAND_1, &DAMND_STAND_1, &DAMND_STAND_1, &DAMND_STAND_1, &DAMND_STAND_1,
        &DAMND_STAND_1, &DAMND_STAND_1, &DAMND_STAND_1, &DAMND_STAND_1, &DAMND_STAND_1, &DAMND_STAND_1,
        &DAMND_STAND_1, &DAMND_STAND_1, &DAMND_STAND_1, &DAMND_STAND_1, &DAMND_STAND_1, &DAMND_STAND_1,
        &DAMND_STAND_1,
    ],
    frames_per_second: 3,
};

pub static DAMND_WALK: Animation = Animation {
    frames: &[&DAMND_WALK_1, &DAMND_WALK_2, &DAMND_WALK_3],
    frames_per_second: 7,
};

pub static DAMND_PUNCH: Animation = Animation {
    frames: &[
        &DAMND_PUNCH_1, &DAMND_PUNCH_2, &DAMND_PUNCH_3, &DAMND_PUNCH_4,
        &DAMND_PUNCH_4, &DAMND_PUNCH_3, &DAMND_PUNCH_2, &DAMND_PUNCH_1,
    ],
    frames_per_second: 10,
};

pub static CODY_WALK: Animation = Animation {
    frames: &[
        &CODY_WALK_1, &CODY_WALK_2, &CODY_WALK_3, &CODY_WALK_4,
        &CODY_WALK_5, &CODY_WALK_4, &CODY_WALK_3, &CODY_WALK_2,
    ],
    frames_per_second: 4,
};

pub static HAGGARD_WALK: Animation = Animation {
    frames: &[&HAGGARD_WALK_1, &HAGGARD_WALK_2, &HAGGARD_WALK_3, &HAGGARD_WALK_4, &HAGGARD_WALK_5],
    frames_per_second: 5,
};
