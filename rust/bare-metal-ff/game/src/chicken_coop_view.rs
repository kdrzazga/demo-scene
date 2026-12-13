use alloc::format;

use chickencoop::{
    BASKET_CAPACITY, CART_LANE, EggKind, GROUND, HEN_COUNT, LANE_CENTERS, LOWERED_BASKET_TOP, MAXIMUM_LIVES,
    NEST_BOTTOM, Phase, RAISED_BASKET_TOP, ChickenCoop,
};
use uefi::proto::console::gop::BltPixel;

use crate::canvas::Canvas;
use crate::sound::{Sound, SoundOutput};

const HERO_COLUMNS: i32 = 24;
const HERO_ROWS: i32 = 32;
const HEN_COLUMNS: i32 = 23;

const HERO_HEAD_AND_LOW_ARMS: [&str; 20] = [
    "........rrrrrr..........",
    "......rrrrrrrrrr........",
    ".....rrryrrrryrrr.......",
    ".....rrrrrrwwwwwrr......",
    "....rrrrrrwwsssssr......",
    "....rryrrrwsssssss......",
    "....rrrrrrssbsssbs......",
    "....rrrrrrssbsssbs......",
    "....rrrrrrsssssssss.....",
    "....rryrrrspsssspss.....",
    ".....rrrrrrsssmmss......",
    ".....rrrrrrrsssss.......",
    "......rrrrrrrrrr........",
    ".......rrrrrrr..........",
    "....uuuurrrruuu.........",
    "...uuuuuurruuuuu........",
    "...uuuuuuuuuuuuuuuuu....",
    "...uuuuuuwwwwuuuuuuuuss.",
    "...uuuuuwwwwwwuuuuuuuss.",
    "....uuuuwwwwww..........",
];

const HERO_HEAD_AND_RAISED_ARMS: [&str; 20] = [
    ".ss.....rrrrrr......ss..",
    ".ss...rrrrrrrrrr....ss..",
    ".uu..rrryrrrryrrr...uu..",
    ".uu..rrrrrrwwwwwrr..uu..",
    ".uu.rrrrrrwwsssssr..uu..",
    ".uu.rryrrrwsssssss..uu..",
    ".uu.rrrrrrssbsssbs..uu..",
    ".uu.rrrrrrssbsssbs..uu..",
    ".uu.rrrrrrsssssssss.uu..",
    ".uu.rryrrrspsssspss.uu..",
    ".uuu.rrrrrrssmmmss.uuu..",
    ".uuu.rrrrrrrsssss..uuu..",
    "..uuu.rrrrrrrrrr..uuu...",
    "..uuuu.rrrrrrr...uuuu...",
    "...uuuuurrrruuuuuuuu....",
    "....uuuuurruuuuuuuu.....",
    "....uuuuuuuuuuuuuu......",
    "....uuuuuwwwwuuuu.......",
    "....uuuuwwwwwwuuu.......",
    "....uuuuwwwwwwuu........",
];

const HERO_SKIRT: [&str; 8] = [
    "....kkkkwwwwwwkk........",
    "...kkkkkwwwwwwkkk.......",
    "...kkkkwwwwwwwwkkk......",
    "..kkkkkwwwwwwwwkkk......",
    "..kkkkkwwrwwrwwkkkk.....",
    ".kkkkkkwwwwwwwwkkkk.....",
    ".kkkkkkwwwwwwwwkkkkk....",
    ".KKKKKKKKKKKKKKKKKKK....",
];

const HERO_STANDING_LEGS: [&str; 4] = [
    "......ww....ww..........",
    "......ww....ww..........",
    ".....tttt..tttt.........",
    ".....ttttt.ttttt........",
];

const HERO_WALKING_LEGS: [&str; 4] = [
    "....www......ww.........",
    "...www........ww........",
    "..tttt........tttt......",
    "..tttt.........tttt.....",
];

const HEN: [&str; 15] = [
    "....rrr................",
    "...rrrr................",
    "...ffff............ff..",
    "..ffbfff..........fff..",
    "oofffffff.......fffff..",
    "oorffffff.....fffffff..",
    "..rr.ffffffffffffffff..",
    "....fffffFFFFFfffffff..",
    "....fffffffFFFFFfffff..",
    "....ffffffffFFFFffff...",
    ".....fffffffffffffff...",
    "......fffffffffffff....",
    "........fffffffff......",
    "..........o..o.........",
    "..........o..o.........",
];

const CLUCKING_HEN: [&str; 15] = [
    "....rrr................",
    "...rrrr.....FF.........",
    "...ffff....FFFF....ff..",
    "oofffbff..FFFFF...fff..",
    "..fffffff.FFFFFffffff..",
    "oorffffffFFFFFfffffff..",
    "..rr.fffffFFFFfffffff..",
    "....fffffffFFffffffff..",
    "....fffffffffffffffff..",
    "....ffffffffffffffff...",
    ".....fffffffffffffff...",
    "......fffffffffffff....",
    "........fffffffff......",
    "..........o..o.........",
    "..........o..o.........",
];

const EGG: [&str; 12] = [
    "...eeee...",
    "..eheeee..",
    ".eheeeeee.",
    ".eeeeeeee.",
    "eeeeeeeeee",
    "cdcdcdcdcd",
    "dcdcdcdcdc",
    "eeeeeeeeee",
    "cccccccccc",
    "eeeeeeeeee",
    ".eeeeeeee.",
    "...eeee...",
];

const SPLAT: [&str; 6] = [
    "......e.....e.......",
    "..ee....yyyy....ee..",
    ".eeee.yyyyyyyy.eee..",
    "..eeeyyyyyyyyyyeeee.",
    "eeeeeeyyyyyyyyeeeeee",
    ".eeeeeeeeeeeeeeeeee.",
];

const BASKET: [&str; 12] = [
    "WWWWWWWWWWWWWWWWWWWW",
    "wwwwwwwwwwwwwwwwwwww",
    ".wwWWwwWWwwWWwwWWww.",
    ".wwWWwwWWwwWWwwWWww.",
    ".WWwwWWwwWWwwWWwwWW.",
    ".WWwwWWwwWWwwWWwwWW.",
    "..wWWwwWWwwWWwwWWw..",
    "..wWWwwWWwwWWwwWWw..",
    "..WwwWWwwWWwwWWwwW..",
    "...wWWwwWWwwWWwwW...",
    "...wwwwwwwwwwwwww...",
    "....WWWWWWWWWWWW....",
];

#[derive(Clone, Copy)]
struct EggPaint {
    shell: BltPixel,
    first_stripe: BltPixel,
    second_stripe: BltPixel,
}

pub struct ChickenCoopView {
    hero_pixel: i32,
    hen_pixel: i32,
    egg_pixel: i32,
    basket_pixel: i32,
    ticks_per_stride: usize,
    body_to_basket: i32,
    black: BltPixel,
    white: BltPixel,
    sky_color: BltPixel,
    dawn_color: BltPixel,
    far_hill_color: BltPixel,
    near_hill_color: BltPixel,
    grass_color: BltPixel,
    dark_grass_color: BltPixel,
    log_color: BltPixel,
    dark_log_color: BltPixel,
    roof_color: BltPixel,
    window_color: BltPixel,
    straw_color: BltPixel,
    wicker_color: BltPixel,
    dark_wicker_color: BltPixel,
    skin_color: BltPixel,
    cheek_color: BltPixel,
    scarf_color: BltPixel,
    blouse_color: BltPixel,
    skirt_color: BltPixel,
    dark_skirt_color: BltPixel,
    beak_color: BltPixel,
    yolk_color: BltPixel,
    panel_color: BltPixel,
    title_color: BltPixel,
    muted_color: BltPixel,
    hen_colors: [(BltPixel, BltPixel); HEN_COUNT],
    painted_eggs: [EggPaint; HEN_COUNT],
    golden_egg: EggPaint,
    rotten_egg: EggPaint,
}

impl ChickenCoopView {
    pub fn new() -> Self {
        let white = BltPixel::new(0xff, 0xff, 0xff);
        let red = BltPixel::new(0xd8, 0x28, 0x38);
        let yellow = BltPixel::new(0xff, 0xd8, 0x40);
        let blue = BltPixel::new(0x28, 0x58, 0xc0);
        let green = BltPixel::new(0x20, 0x88, 0x48);
        let pink = BltPixel::new(0xff, 0xa8, 0xc0);
        let purple = BltPixel::new(0x80, 0x40, 0xa0);
        let paint = |shell, first_stripe, second_stripe| EggPaint { shell, first_stripe, second_stripe };
        Self {
            hero_pixel: 4,
            hen_pixel: 4,
            egg_pixel: 3,
            basket_pixel: 4,
            ticks_per_stride: 5,
            body_to_basket: 74,
            black: BltPixel::new(0x10, 0x10, 0x18),
            white,
            sky_color: BltPixel::new(0x38, 0x60, 0xa0),
            dawn_color: BltPixel::new(0x70, 0x98, 0xc8),
            far_hill_color: BltPixel::new(0x48, 0x78, 0x88),
            near_hill_color: BltPixel::new(0x30, 0x68, 0x58),
            grass_color: BltPixel::new(0x48, 0x98, 0x38),
            dark_grass_color: BltPixel::new(0x30, 0x70, 0x28),
            log_color: BltPixel::new(0x98, 0x60, 0x30),
            dark_log_color: BltPixel::new(0x60, 0x38, 0x18),
            roof_color: BltPixel::new(0x48, 0x30, 0x48),
            window_color: BltPixel::new(0xff, 0xe0, 0x80),
            straw_color: BltPixel::new(0xe0, 0xb8, 0x50),
            wicker_color: BltPixel::new(0xd0, 0x90, 0x40),
            dark_wicker_color: BltPixel::new(0x90, 0x58, 0x20),
            skin_color: BltPixel::new(0xf8, 0xc8, 0xa0),
            cheek_color: BltPixel::new(0xf0, 0x90, 0x88),
            scarf_color: red,
            blouse_color: BltPixel::new(0xf0, 0xe0, 0xc8),
            skirt_color: purple,
            dark_skirt_color: BltPixel::new(0x50, 0x20, 0x68),
            beak_color: BltPixel::new(0xf0, 0x90, 0x20),
            yolk_color: BltPixel::new(0xff, 0xb8, 0x10),
            panel_color: BltPixel::new(0x20, 0x18, 0x30),
            title_color: yellow,
            muted_color: BltPixel::new(0xb0, 0xb8, 0xd8),
            hen_colors: [
                (white, BltPixel::new(0xc8, 0xc8, 0xd8)),
                (BltPixel::new(0xb0, 0x58, 0x28), BltPixel::new(0x78, 0x38, 0x18)),
                (BltPixel::new(0xf0, 0xd0, 0x90), BltPixel::new(0xc0, 0x98, 0x58)),
                (BltPixel::new(0x50, 0x50, 0x60), BltPixel::new(0x30, 0x30, 0x40)),
                (BltPixel::new(0xe0, 0x80, 0x50), BltPixel::new(0xa8, 0x50, 0x30)),
            ],
            painted_eggs: [
                paint(red, white, yellow),
                paint(blue, yellow, white),
                paint(white, red, blue),
                paint(purple, white, pink),
                paint(pink, green, white),
            ],
            golden_egg: paint(yellow, white, BltPixel::new(0xf0, 0xa8, 0x10)),
            rotten_egg: paint(
                BltPixel::new(0x78, 0x98, 0x30),
                BltPixel::new(0x48, 0x58, 0x18),
                BltPixel::new(0x48, 0x58, 0x18),
            ),
        }
    }

    pub fn render(&self, game: &ChickenCoop, sound: &Sound, tick: usize, canvas: &mut Canvas) {
        self.render_village(canvas);
        self.render_hens(game, canvas);
        self.render_cart(canvas);
        self.render_splats(game, canvas);
        self.render_hero(game, canvas);
        for egg in &game.eggs {
            let top = egg.bottom as i32 - EGG.len() as i32 * self.egg_pixel;
            self.render_egg(egg.kind, egg.lane, LANE_CENTERS[egg.lane] as i32, top, canvas);
        }
        self.render_basket(game, canvas);
        self.render_score(game, canvas);
        self.render_message(game, sound, tick, canvas);
    }

    fn paint_of(&self, kind: EggKind, lane: usize) -> EggPaint {
        match kind {
            EggKind::Painted => self.painted_eggs[lane],
            EggKind::Golden => self.golden_egg,
            EggKind::Rotten => self.rotten_egg,
        }
    }

    fn render_egg(&self, kind: EggKind, lane: usize, center_x: i32, top: i32, canvas: &mut Canvas) {
        let paint = self.paint_of(kind, lane);
        draw_pixel_art(&EGG, center_x - 5 * self.egg_pixel, top, self.egg_pixel, None, canvas, |symbol| match symbol {
            b'e' => Some(paint.shell),
            b'h' => Some(self.white),
            b'c' => Some(paint.first_stripe),
            b'd' => Some(paint.second_stripe),
            _ => None,
        });
    }

    fn render_splats(&self, game: &ChickenCoop, canvas: &mut Canvas) {
        for splat in &game.splats {
            let paint = self.paint_of(splat.kind, splat.lane);
            let yolk_color = if splat.kind == EggKind::Rotten { paint.first_stripe } else { self.yolk_color };
            let left = LANE_CENTERS[splat.lane] as i32 - 10 * self.egg_pixel;
            let top = GROUND as i32 - SPLAT.len() as i32 * self.egg_pixel;
            draw_pixel_art(&SPLAT, left, top, self.egg_pixel, None, canvas, |symbol| match symbol {
                b'e' => Some(paint.shell),
                b'y' => Some(yolk_color),
                _ => None,
            });
        }
    }

    fn render_village(&self, canvas: &mut Canvas) {
        let width = canvas.width as i32;
        let height = canvas.height as i32;
        let ground = GROUND as i32;
        canvas.fill_rectangle(0, 0, width, ground, self.sky_color);
        for band in 0..10 {
            canvas.fill_rectangle(0, 250 + band * 20, width, 4 + band * 2, self.dawn_color);
        }
        self.render_hill(260, 520, 190, self.far_hill_color, canvas);
        self.render_hill(760, 480, 160, self.far_hill_color, canvas);
        self.render_hill(520, 620, 110, self.near_hill_color, canvas);
        self.render_cottage(130, 180, canvas);
        self.render_cottage(560, 140, canvas);
        for trunk_x in [2, 440, 970] {
            self.render_birch(trunk_x, canvas);
        }
        canvas.fill_rectangle(0, ground, width, height - ground, self.grass_color);
        for blade in 0..width / 12 {
            let blade_height = 6 + blade * 7 % 9;
            canvas.fill_rectangle(blade * 12, ground - blade_height, 3, blade_height, self.grass_color);
            canvas.fill_rectangle(blade * 12 + 5, ground + 8 + blade * 13 % 26, 5, 3, self.dark_grass_color);
        }
    }

    fn render_hill(&self, center_x: i32, half_width: i32, hill_height: i32, color: BltPixel, canvas: &mut Canvas) {
        let top = GROUND as i32 - hill_height;
        for row in (0..hill_height).step_by(2) {
            let remaining = hill_height - row;
            let row_half_width = half_width - half_width * remaining * remaining / (hill_height * hill_height);
            canvas.fill_rectangle(center_x - row_half_width, top + row, row_half_width * 2, 2, color);
        }
    }

    fn render_cottage(&self, left: i32, cottage_width: i32, canvas: &mut Canvas) {
        let wall_height = 90;
        let roof_height = 60;
        let wall_top = GROUND as i32 - wall_height;
        for log in 0..wall_height / 10 {
            canvas.fill_rectangle(left, wall_top + log * 10, cottage_width, 10, self.log_color);
            canvas.fill_rectangle(left, wall_top + log * 10 + 8, cottage_width, 2, self.dark_log_color);
        }
        for row in (0..roof_height).step_by(2) {
            let half_width = (cottage_width / 2 + 14) * (row + 2) / roof_height;
            let row_top = wall_top - roof_height + row;
            canvas.fill_rectangle(left + cottage_width / 2 - half_width, row_top, half_width * 2, 2, self.roof_color);
        }
        for window_left in [left + 20, left + cottage_width - 54] {
            canvas.fill_rectangle(window_left - 5, wall_top + 23, 44, 44, self.white);
            canvas.fill_rectangle(window_left, wall_top + 28, 34, 34, self.window_color);
            canvas.fill_rectangle(window_left + 15, wall_top + 28, 4, 34, self.white);
            canvas.fill_rectangle(window_left, wall_top + 43, 34, 4, self.white);
        }
    }

    fn render_birch(&self, trunk_x: i32, canvas: &mut Canvas) {
        let trunk_height = 210;
        let trunk_top = GROUND as i32 - trunk_height;
        canvas.fill_rectangle(trunk_x, trunk_top, 12, trunk_height, self.white);
        for mark in 0..10 {
            let mark_left = trunk_x + if mark % 2 == 0 { 0 } else { 6 };
            canvas.fill_rectangle(mark_left, trunk_top + 14 + mark * 20, 6, 4, self.black);
        }
        for (offset_x, offset_y, size) in [(-34, 0, 46), (6, -14, 44), (-20, -42, 52), (-30, 36, 30), (14, 30, 28)] {
            let left = trunk_x + offset_x;
            let top = trunk_top + offset_y;
            canvas.fill_rectangle(left + 6, top, size - 12, size, self.dark_grass_color);
            canvas.fill_rectangle(left, top + 6, size, size - 12, self.dark_grass_color);
            canvas.fill_rectangle(left + 8, top + 8, size / 3, size / 4, self.grass_color);
        }
    }

    fn render_hens(&self, game: &ChickenCoop, canvas: &mut Canvas) {
        let perch_height = 14;
        let perch_top = NEST_BOTTOM as i32 - perch_height;
        let perch_left = LANE_CENTERS[0] as i32 - 90;
        let perch_width = LANE_CENTERS[HEN_COUNT - 1] as i32 + 90 - perch_left;
        for post_left in [perch_left + 8, perch_left + perch_width - 20] {
            canvas.fill_rectangle(post_left, perch_top, 12, GROUND as i32 - perch_top, self.dark_log_color);
        }
        canvas.fill_rectangle(perch_left, perch_top, perch_width, perch_height, self.log_color);
        canvas.fill_rectangle(perch_left, perch_top + 11, perch_width, 3, self.dark_log_color);

        for (lane, (feathers, wing)) in self.hen_colors.iter().enumerate() {
            let center_x = LANE_CENTERS[lane] as i32;
            let clucking = game.clucking_hen.as_ref().is_some_and(|hen| hen.lane == lane);
            let (art, jump) = if clucking { (&CLUCKING_HEN, 6) } else { (&HEN, 0) };
            let mirrored_columns = (lane % 2 == 1).then_some(HEN_COLUMNS);
            let hen_left = center_x - HEN_COLUMNS * self.hen_pixel / 2;
            let hen_top = perch_top - 8 - HEN.len() as i32 * self.hen_pixel - jump;
            draw_pixel_art(art, hen_left, hen_top, self.hen_pixel, mirrored_columns, canvas, |symbol| match symbol {
                b'f' => Some(*feathers),
                b'F' => Some(*wing),
                b'r' => Some(self.scarf_color),
                b'o' => Some(self.beak_color),
                b'b' => Some(self.black),
                _ => None,
            });
            canvas.fill_rectangle(center_x - 42, perch_top - 14, 84, 14, self.straw_color);
            for straw in 0..10 {
                let straw_top = perch_top - 18 + straw * 5 % 12;
                canvas.fill_rectangle(center_x - 44 + straw * 9, straw_top, 8, 3, self.dark_wicker_color);
            }
        }
    }

    fn render_cart(&self, canvas: &mut Canvas) {
        let center_x = LANE_CENTERS[CART_LANE] as i32;
        let ground = GROUND as i32;
        let box_top = ground - 78;
        canvas.fill_rectangle(center_x - 76, box_top - 8, 152, 14, self.straw_color);
        for plank in 0..3 {
            canvas.fill_rectangle(center_x - 80, box_top + plank * 14, 160, 12, self.log_color);
            canvas.fill_rectangle(center_x - 80, box_top + plank * 14 + 12, 160, 2, self.dark_log_color);
        }
        for (offset, color) in [(3, self.dark_log_color), (0, self.title_color)] {
            canvas.draw_text("K&A+", center_x - 64 + offset, box_top + 5 + offset, 4, color);
        }
        for post_left in [center_x - 84, center_x + 76] {
            canvas.fill_rectangle(post_left, box_top - 18, 8, 62, self.dark_log_color);
        }
        for wheel_center in [center_x - 48, center_x + 48] {
            self.render_wheel(wheel_center, ground - 24, 24, canvas);
        }
        canvas.draw_text("CART", center_x - 32, box_top - 60, 2, self.title_color);
    }

    fn render_wheel(&self, center_x: i32, center_y: i32, radius: i32, canvas: &mut Canvas) {
        for offset_y in -radius..radius {
            for offset_x in -radius..radius {
                let distance_squared = offset_x * offset_x + offset_y * offset_y;
                let on_rim = ((radius - 6) * (radius - 6)..radius * radius).contains(&distance_squared);
                let on_spoke = distance_squared < radius * radius && (offset_x.abs() < 2 || offset_y.abs() < 2);
                if on_rim || on_spoke || distance_squared < 30 {
                    canvas.fill_rectangle(center_x + offset_x, center_y + offset_y, 1, 1, self.dark_log_color);
                }
            }
        }
    }

    fn render_hero(&self, game: &ChickenCoop, canvas: &mut Canvas) {
        let basket_center = game.basket_center as i32;
        let body_center = match (game.basket_raised, game.faces_left) {
            (true, _) => basket_center,
            (false, true) => basket_center + self.body_to_basket,
            (false, false) => basket_center - self.body_to_basket,
        };
        let left = body_center - HERO_COLUMNS * self.hero_pixel / 2;
        let top = GROUND as i32 + 4 - HERO_ROWS * self.hero_pixel;
        let mirrored_columns = game.faces_left.then_some(HERO_COLUMNS);
        let head_and_arms = if game.basket_raised { &HERO_HEAD_AND_RAISED_ARMS } else { &HERO_HEAD_AND_LOW_ARMS };
        let mid_stride = game.ticks_walking / self.ticks_per_stride % 2 == 1;
        let legs = if mid_stride { &HERO_WALKING_LEGS } else { &HERO_STANDING_LEGS };
        let skirt_top = top + head_and_arms.len() as i32 * self.hero_pixel;
        let legs_top = skirt_top + HERO_SKIRT.len() as i32 * self.hero_pixel;
        let parts: [(&[&str], i32); 3] = [(head_and_arms, top), (&HERO_SKIRT, skirt_top), (legs, legs_top)];
        for (art, part_top) in parts {
            draw_pixel_art(art, left, part_top, self.hero_pixel, mirrored_columns, canvas, |symbol| match symbol {
                b'r' | b'm' => Some(self.scarf_color),
                b'y' => Some(self.title_color),
                b'w' => Some(self.white),
                b's' => Some(self.skin_color),
                b'b' => Some(self.black),
                b'p' => Some(self.cheek_color),
                b'u' => Some(self.blouse_color),
                b'k' => Some(self.skirt_color),
                b'K' => Some(self.dark_skirt_color),
                b't' => Some(self.dark_log_color),
                _ => None,
            });
        }
    }

    fn render_basket(&self, game: &ChickenCoop, canvas: &mut Canvas) {
        let eggs_per_layer = 4;
        let left = game.basket_center as i32 - 10 * self.basket_pixel;
        let top = if game.basket_raised { RAISED_BASKET_TOP } else { LOWERED_BASKET_TOP } as i32;
        for index in (0..game.eggs_in_basket).rev() {
            let place = (index % eggs_per_layer) as i32;
            let layer = (index / eggs_per_layer) as i32;
            let egg_center = left + 16 + place * 16;
            self.render_egg(EggKind::Painted, index % HEN_COUNT, egg_center, top - 14 - layer * 10, canvas);
        }
        draw_pixel_art(&BASKET, left, top, self.basket_pixel, None, canvas, |symbol| match symbol {
            b'w' => Some(self.wicker_color),
            b'W' => Some(self.dark_wicker_color),
            _ => None,
        });
    }

    fn render_score(&self, game: &ChickenCoop, canvas: &mut Canvas) {
        canvas.fill_rectangle(0, 0, canvas.width as i32, 36, self.panel_color);
        canvas.draw_text(&format!("SCORE {}", game.score), 16, 10, 2, self.white);
        canvas.draw_text(&format!("BEST {}", game.best_score), 220, 10, 2, self.muted_color);
        canvas.draw_text(&format!("WAVE {}", game.wave), 400, 10, 2, self.muted_color);
        let basket_color = if game.basket_is_full() { self.title_color } else { self.white };
        let basket = format!("BASKET {}/{BASKET_CAPACITY}", game.eggs_in_basket);
        canvas.draw_text(&basket, 560, 10, 2, basket_color);
        for life in 0..MAXIMUM_LIVES {
            let color = if life < game.lives { self.scarf_color } else { self.black };
            let left = 880 + life as i32 * 34;
            canvas.fill_rectangle(left + 4, 6, 16, 24, color);
            canvas.fill_rectangle(left, 12, 24, 14, color);
        }
        if game.basket_is_full() {
            canvas.draw_text("FULL! TO THE CART >", 560, 200, 2, self.title_color);
        }
        canvas.draw_text(
            "LEFT/RIGHT move   UP basket overhead, double points   DOWN basket low   S sound   ESC menu",
            16,
            586,
            1,
            self.white,
        );
    }

    fn render_message(&self, game: &ChickenCoop, sound: &Sound, tick: usize, canvas: &mut Canvas) {
        if game.phase == Phase::Playing {
            return;
        }
        let left = 170;
        let top = 190;
        let text_left = left + 24;
        canvas.fill_rectangle(left - 4, top - 4, 668, 258, self.title_color);
        canvas.fill_rectangle(left, top, 660, 250, self.panel_color);
        if game.phase == Phase::Title {
            canvas.draw_text("Komoda & Amiga + presents:", text_left, top + 14, 2, self.muted_color);
            canvas.draw_text("Chicken Coop", text_left, top + 40, 4, self.title_color);
            let lines = [
                "Catch the eggs: 1 point, golden 5.",
                "Basket overhead doubles the points.",
                "Let the green rotten eggs fall.",
                "Take every full basket to the cart.",
            ];
            for (line_index, line) in lines.iter().enumerate() {
                canvas.draw_text(line, text_left, top + 84 + line_index as i32 * 22, 2, self.white);
            }
            for (place, kind) in [EggKind::Painted, EggKind::Golden, EggKind::Rotten].into_iter().enumerate() {
                self.render_egg(kind, 0, left + 480 + place as i32 * 56, top + 18, canvas);
            }
        } else {
            canvas.draw_text("No more eggs", text_left, top + 20, 4, self.title_color);
            let result = format!("Score {}   Best {}", game.score, game.best_score);
            canvas.draw_text(&result, text_left, top + 80, 2, self.white);
            let carried = format!("Wave {}   Baskets on the cart {}", game.wave, game.full_baskets);
            canvas.draw_text(&carried, text_left, top + 114, 2, self.white);
        }
        let output = match sound.output {
            SoundOutput::Card => "Sound: HD AUDIO (S changes it)",
            SoundOutput::Speaker if sound.card_works() => "Sound: PC SPEAKER (S changes it)",
            SoundOutput::Speaker => "Sound: PC SPEAKER",
        };
        canvas.draw_text(output, text_left, top + 182, 1, self.muted_color);
        if tick / 30 % 2 == 0 {
            canvas.draw_text("ENTER to start", text_left, top + 210, 2, self.title_color);
        }
    }
}

fn draw_pixel_art(
    art: &[&str],
    left: i32,
    top: i32,
    pixel_size: i32,
    mirrored_columns: Option<i32>,
    canvas: &mut Canvas,
    color_of: impl Fn(u8) -> Option<BltPixel>,
) {
    for (row, symbols) in art.iter().enumerate() {
        for (column, symbol) in symbols.bytes().enumerate() {
            let Some(color) = color_of(symbol) else {
                continue;
            };
            let column = match mirrored_columns {
                Some(columns) => columns - 1 - column as i32,
                None => column as i32,
            };
            let pixel_left = left + column * pixel_size;
            let pixel_top = top + row as i32 * pixel_size;
            canvas.fill_rectangle(pixel_left, pixel_top, pixel_size, pixel_size, color);
        }
    }
}
