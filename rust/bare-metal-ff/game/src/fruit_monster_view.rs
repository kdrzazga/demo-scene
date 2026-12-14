use alloc::format;

use fruitmonster::enemies::{Enemy, EnemyKind};
use fruitmonster::levels::{COLUMNS, FIRST_MAP_ROW, LEVELS, MAP_ROWS, Theme};
use fruitmonster::monster::Monster;
use fruitmonster::{Fruit, FruitKind, FruitMonster, MAXIMUM_LIVES, Phase, UNITS_PER_STEP};
use uefi::proto::console::gop::BltPixel;

use crate::canvas::Canvas;
use crate::fruit_monster_art::*;
use crate::sound::{Sound, SoundOutput};

const SCREEN_WIDTH: i32 = 320;
const SCREEN_HEIGHT: i32 = 200;
const CELL: i32 = 8;
const WIDE_PIXEL: i32 = 2;
const SPRITE_COLUMNS: i32 = 12;

const BLACK: BltPixel = BltPixel::new(0x00, 0x00, 0x00);
const WHITE: BltPixel = BltPixel::new(0xFF, 0xFF, 0xFF);
const RED: BltPixel = BltPixel::new(0xA8, 0x38, 0x30);
const CYAN: BltPixel = BltPixel::new(0x78, 0xCC, 0xD0);
const PURPLE: BltPixel = BltPixel::new(0x98, 0x44, 0xA0);
const GREEN: BltPixel = BltPixel::new(0x4C, 0xA8, 0x3C);
const BLUE: BltPixel = BltPixel::new(0x2C, 0x2C, 0x98);
const YELLOW: BltPixel = BltPixel::new(0xF0, 0xE4, 0x60);
const ORANGE: BltPixel = BltPixel::new(0xB0, 0x68, 0x28);
const BROWN: BltPixel = BltPixel::new(0x68, 0x44, 0x00);
const LIGHT_RED: BltPixel = BltPixel::new(0xE0, 0x80, 0x78);
const DARK_GRAY: BltPixel = BltPixel::new(0x50, 0x50, 0x50);
const GRAY: BltPixel = BltPixel::new(0x80, 0x80, 0x80);
const LIGHT_GREEN: BltPixel = BltPixel::new(0xA0, 0xEC, 0x90);
const LIGHT_BLUE: BltPixel = BltPixel::new(0x70, 0x78, 0xE0);
const LIGHT_GRAY: BltPixel = BltPixel::new(0xB4, 0xB4, 0xB4);

struct Look {
    background: BltPixel,
    light: BltPixel,
    dark: BltPixel,
    platform: &'static Picture,
    platform_ink: BltPixel,
    filling: &'static Picture,
    filling_ink: BltPixel,
    liquid_ink: BltPixel,
    decoration: &'static Picture,
    decoration_ink: BltPixel,
}

fn look_of(theme: Theme) -> Look {
    match theme {
        Theme::Garden => Look {
            background: LIGHT_BLUE,
            light: WHITE,
            dark: BROWN,
            platform: &GRASS,
            platform_ink: GREEN,
            filling: &SOIL,
            filling_ink: GREEN,
            liquid_ink: BLUE,
            decoration: &TUFT,
            decoration_ink: GREEN,
        },
        Theme::Cave => Look {
            background: DARK_GRAY,
            light: LIGHT_GRAY,
            dark: GRAY,
            platform: &STONE,
            platform_ink: BLACK,
            filling: &STONE,
            filling_ink: BLACK,
            liquid_ink: RED,
            decoration: &CRYSTAL,
            decoration_ink: CYAN,
        },
        Theme::Egypt => Look {
            background: BLUE,
            light: WHITE,
            dark: BROWN,
            platform: &SANDSTONE,
            platform_ink: YELLOW,
            filling: &SAND,
            filling_ink: YELLOW,
            liquid_ink: YELLOW,
            decoration: &ANKH,
            decoration_ink: YELLOW,
        },
        Theme::Arctic => Look {
            background: LIGHT_BLUE,
            light: WHITE,
            dark: BROWN,
            platform: &ICE,
            platform_ink: CYAN,
            filling: &SNOW,
            filling_ink: CYAN,
            liquid_ink: BLUE,
            decoration: &SNOWFLAKE,
            decoration_ink: WHITE,
        },
        Theme::Space => Look {
            background: BLACK,
            light: WHITE,
            dark: BROWN,
            platform: &METAL,
            platform_ink: BLUE,
            filling: &METAL,
            filling_ink: BLUE,
            liquid_ink: BLACK,
            decoration: &STAR,
            decoration_ink: YELLOW,
        },
    }
}

fn enemy_pictures(kind: EnemyKind) -> ([&'static Picture; 2], BltPixel, bool) {
    match kind {
        EnemyKind::Beetle => ([&BEETLE_1, &BEETLE_2], RED, true),
        EnemyKind::Bee => ([&BEE_1, &BEE_2], WHITE, true),
        EnemyKind::Rat => ([&RAT_1, &RAT_2], LIGHT_RED, true),
        EnemyKind::Snake => ([&SNAKE_1, &SNAKE_2], LIGHT_GREEN, true),
        EnemyKind::Mummy => ([&MUMMY_1, &MUMMY_2], WHITE, true),
        EnemyKind::Pharaoh => ([&PHARAOH_1, &PHARAOH_2], ORANGE, true),
        EnemyKind::Penguin => ([&PENGUIN_1, &PENGUIN_2], WHITE, true),
        EnemyKind::Owl => ([&OWL_1, &OWL_2], WHITE, false),
        EnemyKind::Saucer => ([&SAUCER_1, &SAUCER_2], CYAN, false),
        EnemyKind::Alien => ([&ALIEN_1, &ALIEN_2], ORANGE, false),
        EnemyKind::Satellite => ([&SATELLITE_1, &SATELLITE_2], LIGHT_GRAY, false),
    }
}

struct Painter<'a> {
    canvas: &'a mut Canvas,
    left: i32,
    top: i32,
    scale: i32,
}

impl Painter<'_> {
    fn fill(&mut self, left: i32, top: i32, width: i32, height: i32, color: BltPixel) {
        self.canvas.fill_rectangle(
            self.left + left * self.scale,
            self.top + top * self.scale,
            width * self.scale,
            height * self.scale,
            color,
        );
    }

    fn text_width(&self, text: &str) -> i32 {
        text.len() as i32 * CELL * self.text_magnification()
    }

    fn text_magnification(&self) -> i32 {
        self.scale - 1
    }

    fn write_at(&mut self, text: &str, canvas_left: i32, row: i32, color: BltPixel) {
        let magnification = self.text_magnification();
        let spare_height = (self.scale - magnification) * CELL;
        let top = self.top + row * CELL * self.scale + spare_height / 2;
        self.canvas.draw_text(text, canvas_left, top, magnification, color);
    }

    fn write(&mut self, text: &str, column: i32, row: i32, color: BltPixel) {
        self.write_at(text, self.left + column * CELL * self.scale, row, color);
    }

    fn write_centered(&mut self, text: &str, row: i32, color: BltPixel) {
        self.write_at(text, self.left + (SCREEN_WIDTH * self.scale - self.text_width(text)) / 2, row, color);
    }

    fn draw_wide(
        &mut self,
        picture: &Picture,
        left: i32,
        top: i32,
        shift: usize,
        color_of: impl Fn(i32, u8) -> Option<BltPixel>,
    ) {
        for (row, symbols) in picture.iter().enumerate() {
            let symbols = symbols.as_bytes();
            for column in 0..symbols.len() {
                let symbol = symbols[(column + shift) % symbols.len()];
                if let Some(color) = color_of(row as i32, symbol) {
                    self.fill(left + column as i32 * WIDE_PIXEL, top + row as i32, WIDE_PIXEL, 1, color);
                }
            }
        }
    }

    fn draw_fine(&mut self, picture: &Picture, left: i32, top: i32, ink: BltPixel) {
        for (row, symbols) in picture.iter().enumerate() {
            for (column, symbol) in symbols.bytes().enumerate() {
                if symbol == b'#' {
                    self.fill(left + column as i32, top + row as i32, 1, 1, ink);
                }
            }
        }
    }

    fn draw_sprite(&mut self, picture: &Picture, x_units: i32, top_units: i32, is_mirrored: bool, ink: BltPixel) {
        let pixel_width = WIDE_PIXEL * self.scale;
        let left = self.left + (x_units * pixel_width).div_euclid(UNITS_PER_STEP);
        let top = self.top + (top_units * self.scale).div_euclid(UNITS_PER_STEP);
        for (row, symbols) in picture.iter().enumerate() {
            for (column, symbol) in symbols.bytes().enumerate() {
                let color = match symbol {
                    b'k' => BLACK,
                    b'y' => YELLOW,
                    b'g' => ink,
                    _ => continue,
                };
                let column = if is_mirrored { SPRITE_COLUMNS - 1 - column as i32 } else { column as i32 };
                let pixel_left = left + column * pixel_width;
                self.canvas.fill_rectangle(pixel_left, top + row as i32 * self.scale, pixel_width, self.scale, color);
            }
        }
    }
}

pub struct FruitMonsterView {
    scale: i32,
    ticks_per_liquid_step: usize,
    ticks_per_enemy_frame: usize,
    ticks_per_stride: usize,
    ticks_per_blink: usize,
    panel_first_row: i32,
    panel_rows: i32,
}

impl FruitMonsterView {
    pub fn new() -> Self {
        Self {
            scale: 3,
            ticks_per_liquid_step: 8,
            ticks_per_enemy_frame: 8,
            ticks_per_stride: 4,
            ticks_per_blink: 4,
            panel_first_row: 5,
            panel_rows: 15,
        }
    }

    pub fn render(&self, game: &FruitMonster, sound: &Sound, canvas: &mut Canvas) {
        let (width, height) = (canvas.width as i32, canvas.height as i32);
        let mut painter = Painter {
            left: (width - SCREEN_WIDTH * self.scale) / 2,
            top: (height - SCREEN_HEIGHT * self.scale) / 2,
            scale: self.scale,
            canvas,
        };
        self.render_scenery(game, &mut painter);
        let look = look_of(game.level().theme);
        for fruit in &game.fruits {
            render_fruit(fruit, &look, &mut painter);
        }
        match game.phase {
            Phase::Title => self.render_title(game, sound, &mut painter),
            Phase::Over => self.render_result(game, "The monster fainted", "", &mut painter),
            Phase::Victory => self.render_result(game, "All fruit eaten!", "The monster is full now", &mut painter),
            Phase::Playing | Phase::Dying | Phase::LevelDone => {
                for enemy in &game.enemies {
                    self.render_enemy(enemy, game.tick, &mut painter);
                }
                self.render_monster(game, &mut painter);
            }
        }
        self.render_status(game, &mut painter);
        let margin = (width - SCREEN_WIDTH * self.scale) / 2;
        canvas.fill_rectangle(0, 0, margin, height, BLACK);
        canvas.fill_rectangle(width - margin, 0, margin, height, BLACK);
    }

    fn render_scenery(&self, game: &FruitMonster, painter: &mut Painter) {
        let level = game.level();
        let look = look_of(level.theme);
        let is_title = game.phase == Phase::Title;
        let background = if is_title { BLUE } else { look.background };
        painter.fill(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT, background);
        if level.theme == Theme::Cave {
            render_cave_ceiling(painter);
        }
        let liquid_shift = game.tick / self.ticks_per_liquid_step;
        for row in FIRST_MAP_ROW..FIRST_MAP_ROW + MAP_ROWS {
            for column in 0..COLUMNS {
                let symbol = level.symbol_at(column, row);
                if is_title && symbol == b'S' {
                    continue;
                }
                let left = column as i32 * CELL;
                let top = row as i32 * CELL;
                render_scenery_symbol(&look, symbol, left, top, liquid_shift, painter);
            }
        }
    }

    fn render_enemy(&self, enemy: &Enemy, tick: usize, painter: &mut Painter) {
        let (pictures, ink, turns_around) = enemy_pictures(enemy.kind);
        let picture = pictures[tick / self.ticks_per_enemy_frame % pictures.len()];
        let is_mirrored = turns_around && enemy.goes_back;
        painter.draw_sprite(picture, enemy.x_units, enemy.top_units, is_mirrored, ink);
    }

    fn render_monster(&self, game: &FruitMonster, painter: &mut Painter) {
        let monster = &game.monster;
        let blinks = monster.is_protected() || game.phase == Phase::Dying;
        if blinks && game.tick / self.ticks_per_blink % 2 == 1 {
            return;
        }
        let top_units = monster.top_line() * UNITS_PER_STEP + monster.feet_units.rem_euclid(UNITS_PER_STEP);
        painter.draw_sprite(self.monster_picture(monster), monster.x_units, top_units, monster.faces_left, GREEN);
    }

    fn monster_picture(&self, monster: &Monster) -> &'static Picture {
        let walk_cycle: [&Picture; 4] = [&MONSTER_STRIDE, &MONSTER_PASSING, &MONSTER_STANDING, &MONSTER_PASSING];
        if !monster.is_on_ground {
            &MONSTER_LEAPING
        } else if monster.ticks_eating > 0 {
            &MONSTER_EATING
        } else if monster.ticks_walking == 0 {
            &MONSTER_STANDING
        } else {
            walk_cycle[monster.ticks_walking / self.ticks_per_stride % walk_cycle.len()]
        }
    }

    fn render_status(&self, game: &FruitMonster, painter: &mut Painter) {
        painter.fill(0, 0, SCREEN_WIDTH, CELL, BLACK);
        painter.write(&format!("SCORE {:06}", game.score), 0, 0, WHITE);
        painter.write(&format!("BEST {:06}", game.best_score), 10, 0, YELLOW);
        let level = format!("LEVEL {}/{} {}", game.level_index + 1, LEVELS.len(), game.level().name);
        painter.write(&level, 20, 0, WHITE);
        for life in 0..MAXIMUM_LIVES {
            let ink = if life < game.lives { RED } else { DARK_GRAY };
            painter.draw_fine(&LIFE, (COLUMNS - MAXIMUM_LIVES + life) as i32 * CELL, 0, ink);
        }
    }

    fn render_panel(&self, painter: &mut Painter) {
        let top = self.panel_first_row * CELL;
        let height = self.panel_rows * CELL;
        painter.fill(CELL - 1, top - 1, SCREEN_WIDTH - 2 * CELL + 2, height + 2, YELLOW);
        painter.fill(CELL, top, SCREEN_WIDTH - 2 * CELL, height, BLUE);
    }

    fn render_title(&self, game: &FruitMonster, sound: &Sound, painter: &mut Painter) {
        self.render_panel(painter);
        let row = self.panel_first_row;
        painter.write_centered("Komoda & Amiga + presents:", row, CYAN);
        painter.write_centered("FRUIT MONSTER", row + 2, YELLOW);
        let monster_top = (row + 1) * CELL * UNITS_PER_STEP;
        for (x, faces_left) in [(36, false), (112, true)] {
            painter.draw_sprite(&MONSTER_EATING, x * UNITS_PER_STEP, monster_top, faces_left, GREEN);
        }
        let look = look_of(Theme::Garden);
        let kinds = [FruitKind::Banana, FruitKind::Cherries, FruitKind::Apple];
        for (place, kind) in kinds.into_iter().enumerate() {
            let column = 6 + place * 10;
            render_fruit(&Fruit { kind, column, row: row as usize + 4 }, &look, painter);
            painter.write(&format!("{} points", kind.points()), column as i32 + 2, row + 5, WHITE);
        }
        let lines = [
            ("Eat all the fruit on 5 levels", WHITE),
            ("Avoid the creatures and the pits", WHITE),
            ("Walk: LEFT, RIGHT or A, D", CYAN),
            ("Jump: UP, W, SPACE or SHIFT, hold to jump higher", CYAN),
            ("Drop off a platform: DOWN or S    Menu: ESC", CYAN),
        ];
        for (line_index, (line, color)) in lines.into_iter().enumerate() {
            painter.write_centered(line, row + 7 + line_index as i32, color);
        }
        let output = match sound.output {
            SoundOutput::Card => "Sound: HD AUDIO (M changes it)",
            SoundOutput::Speaker if sound.card_works() => "Sound: PC SPEAKER (M changes it)",
            SoundOutput::Speaker => "Sound: PC SPEAKER",
        };
        painter.write_centered(output, row + 12, LIGHT_GRAY);
        self.render_start_prompt(game, painter);
        render_copyright(painter);
    }

    fn render_result(&self, game: &FruitMonster, headline: &str, remark: &str, painter: &mut Painter) {
        self.render_panel(painter);
        let row = self.panel_first_row;
        painter.write_centered(headline, row + 4, YELLOW);
        painter.write_centered(remark, row + 6, WHITE);
        painter.write_centered(&format!("Score {}   Best {}", game.score, game.best_score), row + 8, WHITE);
        self.render_start_prompt(game, painter);
    }

    fn render_start_prompt(&self, game: &FruitMonster, painter: &mut Painter) {
        let ticks_per_flash = 25;
        if game.tick / ticks_per_flash % 2 == 0 {
            painter.write_centered("Press ENTER or SPACE", self.panel_first_row + self.panel_rows - 1, YELLOW);
        }
    }
}

fn render_copyright(painter: &mut Painter) {
    let text = "(c) K&A+ 2026";
    let last_row = SCREEN_HEIGHT / CELL - 1;
    let padding = CELL;
    let canvas_left = painter.left + SCREEN_WIDTH * painter.scale - painter.text_width(text) - padding;
    let row_height = CELL * painter.scale;
    let canvas_top = painter.top + last_row * row_height;
    let width = painter.text_width(text) + 2 * padding;
    painter.canvas.fill_rectangle(canvas_left - padding, canvas_top, width, row_height, BLUE);
    painter.write_at(text, canvas_left, last_row, WHITE);
}

fn render_cave_ceiling(painter: &mut Painter) {
    for x in 0..SCREEN_WIDTH {
        let depth = STALACTITE_DEPTHS[x as usize % STALACTITE_DEPTHS.len()];
        painter.fill(x, FIRST_MAP_ROW as i32 * CELL, 1, depth, BLACK);
    }
}

fn render_scenery_symbol(
    look: &Look,
    symbol: u8,
    left: i32,
    top: i32,
    liquid_shift: usize,
    painter: &mut Painter,
) {
    let wide = |ink: BltPixel| {
        move |_row: i32, symbol: u8| match symbol {
            b'o' => Some(look.light),
            b'b' => Some(look.dark),
            b'x' => Some(ink),
            _ => None,
        }
    };
    let flower = |blossom: &Picture, ink: BltPixel, painter: &mut Painter| {
        painter.draw_fine(blossom, left, top, ink);
        painter.draw_fine(&STALK, left, top + CELL, GREEN);
    };
    match symbol {
        b'=' => painter.draw_wide(look.platform, left, top, 0, wide(look.platform_ink)),
        b'%' => painter.draw_wide(look.filling, left, top, 0, wide(look.filling_ink)),
        b'~' => painter.draw_wide(&LAVA, left, top, liquid_shift, wide(look.liquid_ink)),
        b'*' => painter.draw_fine(look.decoration, left, top, look.decoration_ink),
        b'+' => painter.draw_fine(&STAR, left, top, YELLOW),
        b'v' => painter.draw_wide(&SHORT_STALACTITE, left, top, 0, wide(BLACK)),
        b'V' => painter.draw_wide(&LONG_STALACTITE, left, top, 0, wide(BLACK)),
        b'<' => painter.draw_wide(&PYRAMID_LEFT, left, top, 0, wide(YELLOW)),
        b'^' => painter.draw_wide(&PYRAMID, left, top, 0, wide(YELLOW)),
        b'>' => painter.draw_wide(&PYRAMID_RIGHT, left, top, 0, wide(YELLOW)),
        b'O' => painter.draw_fine(&SUN, left, top, YELLOW),
        b'S' => {
            let blossom_height = 24;
            painter.draw_wide(&SUNFLOWER, left, top, 0, |row, symbol| match symbol {
                b'b' => Some(look.dark),
                b'x' if row < blossom_height => Some(YELLOW),
                b'x' => Some(GREEN),
                _ => None,
            });
        }
        b'1' => flower(&TULIP, RED, painter),
        b'2' => flower(&DAISY, WHITE, painter),
        b'3' => flower(&TULIP, PURPLE, painter),
        b'4' => flower(&DAISY, YELLOW, painter),
        _ => {}
    }
}

fn render_fruit(fruit: &Fruit, look: &Look, painter: &mut Painter) {
    let (picture, upper_ink, lower_ink): (&Picture, _, _) = match fruit.kind {
        FruitKind::Banana => (&BANANA, YELLOW, YELLOW),
        FruitKind::Cherries => (&CHERRIES, GREEN, RED),
        FruitKind::Apple => (&APPLE, GREEN, GREEN),
    };
    painter.draw_wide(picture, fruit.column as i32 * CELL, fruit.row as i32 * CELL, 0, |row, symbol| match symbol {
        b'o' => Some(look.light),
        b'b' => Some(look.dark),
        b'x' if row < CELL => Some(upper_ink),
        b'x' => Some(lower_ink),
        _ => None,
    });
}
