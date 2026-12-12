use alloc::format;

use blackout::{
    Blackout, COLUMNS, Cable, Creature, Customer, Direction, GNAWING_TICKS, LEVELS, Phase, ROWS, Species, TICKS_PER_SECOND, Tile,
    Voltage, far_tunnel_mouth, neighbour,
};
use uefi::proto::console::gop::BltPixel;

use crate::canvas::Canvas;
use crate::menu::wrap_words;
use crate::random::unit_hash;
use crate::sprites::{
    BAT, GYM_INTERIOR, HOME_INTERIOR, Image, OFFICE_INTERIOR, RAT, SPIDER, WORKER_CLIMB_LEFT, WORKER_CLIMB_RIGHT, WORKER_STAND,
    WORKER_STRIDE,
};

pub struct BlackoutView {
    tile_size: i32,
    map_left: i32,
    map_top: i32,
    rain_drop_count: i32,
    flash_ticks: usize,
    night_color: BltPixel,
    flash_color: BltPixel,
    street_color: BltPixel,
    lane_color: BltPixel,
    building_color: BltPixel,
    window_color: BltPixel,
    park_color: BltPixel,
    tree_color: BltPixel,
    water_color: BltPixel,
    wave_color: BltPixel,
    tunnel_color: BltPixel,
    rain_color: BltPixel,
    feeder_color: BltPixel,
    supplied_color: BltPixel,
    overloaded_color: BltPixel,
    dead_color: BltPixel,
    burnt_color: BltPixel,
    text_color: BltPixel,
    title_color: BltPixel,
    muted_color: BltPixel,
    panel_color: BltPixel,
}

impl BlackoutView {
    pub fn new() -> Self {
        Self {
            tile_size: 36,
            map_left: 50,
            map_top: 76,
            rain_drop_count: 90,
            flash_ticks: 12,
            night_color: BltPixel::new(0x06, 0x08, 0x14),
            flash_color: BltPixel::new(0xb0, 0xb8, 0xe0),
            street_color: BltPixel::new(0x2a, 0x2c, 0x38),
            lane_color: BltPixel::new(0x40, 0x42, 0x50),
            building_color: BltPixel::new(0x14, 0x16, 0x24),
            window_color: BltPixel::new(0x20, 0x24, 0x38),
            park_color: BltPixel::new(0x0c, 0x28, 0x18),
            tree_color: BltPixel::new(0x18, 0x48, 0x28),
            water_color: BltPixel::new(0x0c, 0x20, 0x48),
            wave_color: BltPixel::new(0x20, 0x40, 0x78),
            tunnel_color: BltPixel::new(0x70, 0x48, 0x28),
            rain_color: BltPixel::new(0x48, 0x58, 0x80),
            feeder_color: BltPixel::new(0xff, 0xa0, 0x20),
            supplied_color: BltPixel::new(0x40, 0xe0, 0xff),
            overloaded_color: BltPixel::new(0xff, 0x28, 0x28),
            dead_color: BltPixel::new(0x88, 0x88, 0x90),
            burnt_color: BltPixel::new(0x50, 0x18, 0x10),
            text_color: BltPixel::new(0xff, 0xff, 0xff),
            title_color: BltPixel::new(0xff, 0xd8, 0x40),
            muted_color: BltPixel::new(0x80, 0x90, 0xc0),
            panel_color: BltPixel::new(0x10, 0x14, 0x30),
        }
    }

    pub fn render(&self, game: &Blackout, tick: usize, canvas: &mut Canvas) {
        let lightning = game.ticks_since_strike < self.flash_ticks && game.ticks_since_strike / 3 % 2 == 0;
        let background = if lightning { self.flash_color } else { self.night_color };
        canvas.fill_rectangle(0, 0, canvas.width as i32, canvas.height as i32, background);
        for cell in 0..COLUMNS * ROWS {
            self.render_tile(game, cell, tick, canvas);
            self.render_cable(game, cell, tick, canvas);
            self.render_tile_label(game, cell, canvas);
        }
        self.render_strike_warning(game, tick, canvas);
        self.render_creatures(game, tick, canvas, |species| species != Species::Bat);
        if game.protection_ticks / 6 % 2 == 0 {
            self.render_worker(game, canvas);
        }
        self.render_creatures(game, tick, canvas, |species| species == Species::Bat);
        if game.level().seconds_between_strikes > 0 {
            self.render_rain(tick, canvas);
        }
        self.render_status(game, canvas);
        self.render_message(game, canvas);
    }

    fn cell_position(&self, cell: usize) -> (i32, i32) {
        let column = (cell % COLUMNS) as i32;
        let row = (cell / COLUMNS) as i32;
        (self.map_left + column * self.tile_size, self.map_top + row * self.tile_size)
    }

    fn voltage_color(&self, voltage: Voltage, tick: usize) -> BltPixel {
        match voltage {
            Voltage::Dead => self.dead_color,
            Voltage::Feeder => self.feeder_color,
            Voltage::Supplied => self.supplied_color,
            Voltage::Overloaded if tick / 10 % 2 == 0 => self.overloaded_color,
            Voltage::Overloaded => self.burnt_color,
        }
    }

    fn render_tile(&self, game: &Blackout, cell: usize, tick: usize, canvas: &mut Canvas) {
        let (left, top) = self.cell_position(cell);
        let size = self.tile_size;
        let voltage = game.network.voltages[cell];
        match game.tiles[cell] {
            Tile::Street => {
                canvas.fill_rectangle(left, top, size, size, self.street_color);
                canvas.fill_rectangle(left + size / 2 - 2, top + size / 2 - 2, 4, 4, self.lane_color);
            }
            Tile::Building => {
                canvas.fill_rectangle(left + 1, top + 1, size - 2, size - 2, self.building_color);
                self.render_windows(left, top, canvas);
            }
            Tile::Park => {
                canvas.fill_rectangle(left, top, size, size, self.park_color);
                canvas.fill_rectangle(left + 6, top + 8, 10, 10, self.tree_color);
                canvas.fill_rectangle(left + 20, top + 18, 11, 11, self.tree_color);
            }
            Tile::Water => {
                canvas.fill_rectangle(left, top, size, size, self.water_color);
                let drift = ((tick / 8 + cell * 7) % 24) as i32;
                canvas.fill_rectangle(left + drift, top + 10, 10, 2, self.wave_color);
                canvas.fill_rectangle(left + 24 - drift, top + 26, 10, 2, self.wave_color);
            }
            Tile::Tunnel(_) => {
                canvas.fill_rectangle(left, top, size, size, self.tunnel_color);
                canvas.fill_rectangle(left + 5, top + 5, size - 10, size - 10, self.night_color);
            }
            Tile::Substation => {
                canvas.fill_rectangle(left, top, size, size, self.feeder_color);
                canvas.fill_rectangle(left + 4, top + 4, size - 8, size - 8, self.building_color);
                canvas.draw_text("S", left + 10, top + 10, 2, self.feeder_color);
            }
            Tile::Transformer { .. } => {
                canvas.fill_rectangle(left, top, size, size, self.voltage_color(voltage, tick));
                canvas.fill_rectangle(left + 4, top + 4, size - 8, size - 8, self.building_color);
            }
            Tile::Customer(customer) => self.render_customer(customer, voltage, tick, left, top, canvas),
        }
    }

    fn render_windows(&self, left: i32, top: i32, canvas: &mut Canvas) {
        for row in 0..3 {
            for column in 0..3 {
                canvas.fill_rectangle(left + 6 + column * 9, top + 6 + row * 9, 5, 5, self.window_color);
            }
        }
    }

    fn render_customer(
        &self,
        customer: Customer,
        voltage: Voltage,
        tick: usize,
        left: i32,
        top: i32,
        canvas: &mut Canvas,
    ) {
        let size = self.tile_size;
        canvas.fill_rectangle(left, top, size, size, self.voltage_color(voltage, tick));
        if voltage == Voltage::Supplied {
            let interior: &Image = match customer {
                Customer::Home => &HOME_INTERIOR,
                Customer::Office => &OFFICE_INTERIOR,
                Customer::Gym => &GYM_INTERIOR,
            };
            canvas.draw(interior, left + 2, top + 2, false);
        } else {
            canvas.fill_rectangle(left + 2, top + 2, size - 4, size - 4, self.building_color);
            let initial = match customer {
                Customer::Home => "H",
                Customer::Office => "O",
                Customer::Gym => "G",
            };
            canvas.draw_text(initial, left + 10, top + 4, 2, self.text_color);
            for unit in 0..customer.load() as i32 {
                canvas.fill_rectangle(left + 6 + unit * 9, top + 25, 6, 5, self.title_color);
            }
        }
    }

    fn render_cable(&self, game: &Blackout, cell: usize, tick: usize, canvas: &mut Canvas) {
        let (left, top) = self.cell_position(cell);
        let middle = self.tile_size / 2;
        match game.cables[cell] {
            Cable::Absent => {}
            Cable::Burnt => {
                canvas.fill_rectangle(left + 6, top + 6, 24, 24, self.burnt_color);
                canvas.draw_text("X", left + 10, top + 10, 2, self.overloaded_color);
            }
            Cable::Intact => {
                let color = self.voltage_color(game.network.voltages[cell], tick);
                canvas.fill_rectangle(left + middle - 4, top + middle - 4, 8, 8, color);
                for direction in [Direction::Up, Direction::Down, Direction::Left, Direction::Right] {
                    let connected = neighbour(cell, direction).is_some_and(|next| {
                        game.cables[next] == Cable::Intact
                            || matches!(game.tiles[next], Tile::Substation | Tile::Transformer { .. })
                            || matches!(game.tiles[next], Tile::Customer(_))
                                && game.network.voltages[cell] != Voltage::Feeder
                    });
                    if !connected {
                        continue;
                    }
                    let (offset_x, offset_y, width, height) = match direction {
                        Direction::Up => (middle - 2, 0, 4, middle),
                        Direction::Down => (middle - 2, middle, 4, middle),
                        Direction::Left => (0, middle - 2, middle, 4),
                        Direction::Right => (middle, middle - 2, middle, 4),
                    };
                    canvas.fill_rectangle(left + offset_x, top + offset_y, width, height, color);
                }
            }
        }
    }

    fn render_tile_label(&self, game: &Blackout, cell: usize, canvas: &mut Canvas) {
        let (left, top) = self.cell_position(cell);
        match game.tiles[cell] {
            Tile::Transformer { capacity } => {
                let group_capacity = game.network.transformer_capacities[cell].max(capacity);
                let label = format!("{}/{group_capacity}", game.network.transformer_loads[cell]);
                let label_left = left + (self.tile_size - label.len() as i32 * 8) / 2;
                canvas.draw_text(&label, label_left, top + 14, 1, self.text_color);
            }
            Tile::Tunnel(number) => {
                canvas.draw_text(&format!("{number}"), left + 7, top + 7, 1, self.title_color);
            }
            _ => {}
        }
    }

    fn render_strike_warning(&self, game: &Blackout, tick: usize, canvas: &mut Canvas) {
        if let Some(target) = game.strike_target
            && tick / 8 % 2 == 0
        {
            let (left, top) = self.cell_position(target);
            let size = self.tile_size;
            canvas.fill_rectangle(left, top, size, 3, self.title_color);
            canvas.fill_rectangle(left, top + size - 3, size, 3, self.title_color);
            canvas.fill_rectangle(left, top, 3, size, self.title_color);
            canvas.fill_rectangle(left + size - 3, top, 3, size, self.title_color);
        }
    }

    fn render_worker(&self, game: &Blackout, canvas: &mut Canvas) {
        let (left, top) = self.cell_position(game.worker);
        let striding = game.steps_walked % 2 == 1;
        let image: &Image = match (game.worker_direction, striding) {
            (Direction::Up | Direction::Down, false) => &WORKER_CLIMB_LEFT,
            (Direction::Up | Direction::Down, true) => &WORKER_CLIMB_RIGHT,
            (_, false) => &WORKER_STAND,
            (_, true) => &WORKER_STRIDE,
        };
        let center_x = left + self.tile_size / 2;
        let center_y = top + self.tile_size / 2 - 4;
        canvas.draw_centered(image, center_x, center_y, game.worker_direction == Direction::Right);
        if game.reel_engaged {
            canvas.fill_rectangle(center_x - 5, top - 16, 10, 8, self.feeder_color);
            canvas.fill_rectangle(center_x - 2, top - 14, 4, 4, self.night_color);
        }
        if far_tunnel_mouth(&game.tiles, game.worker).is_some() {
            canvas.draw_text("ENTER", center_x - 20, top + self.tile_size + 4, 1, self.title_color);
        }
    }

    fn render_creatures(&self, game: &Blackout, tick: usize, canvas: &mut Canvas, is_shown: impl Fn(Species) -> bool) {
        for creature in &game.creatures {
            if !is_shown(creature.species) {
                continue;
            }
            if creature.is_being_electrocuted() {
                self.render_electrocution(creature, tick, canvas);
            } else if creature.ticks_absent == 0 {
                self.render_creature(creature, tick, canvas);
            }
        }
    }

    fn render_creature(&self, creature: &Creature, tick: usize, canvas: &mut Canvas) {
        let (from_left, from_top) = self.cell_position(creature.previous_cell);
        let (to_left, to_top) = self.cell_position(creature.cell);
        let step_length = creature.species.ticks_per_step() as i32;
        let progress = (creature.ticks_in_step as i32).min(step_length);
        let center_x = from_left + (to_left - from_left) * progress / step_length + self.tile_size / 2;
        let center_y = from_top + (to_top - from_top) * progress / step_length + self.tile_size / 2;
        let faces_left = creature.direction == Direction::Left;
        match creature.species {
            Species::Rat if creature.ticks_gnawing > 0 => {
                let shake = (tick / 4 % 2) as i32 * 2;
                canvas.draw_centered(&RAT, center_x + shake, center_y + 4, faces_left);
                let bar_width = self.tile_size - 6;
                let bitten_width = bar_width * creature.ticks_gnawing as i32 / GNAWING_TICKS as i32;
                canvas.fill_rectangle(center_x - bar_width / 2, center_y - 16, bar_width, 4, self.building_color);
                canvas.fill_rectangle(center_x - bar_width / 2, center_y - 16, bitten_width, 4, self.overloaded_color);
            }
            Species::Rat => canvas.draw_centered(&RAT, center_x, center_y + 4, faces_left),
            Species::Spider => canvas.draw_centered(&SPIDER, center_x, center_y, tick / 8 % 2 == 0),
            Species::Bat => {
                let flutter = (tick / 5 % 4) as i32;
                canvas.draw_centered(&BAT, center_x, center_y - 10 + (flutter - 2).abs() * 4, faces_left);
            }
        }
    }

    fn render_electrocution(&self, creature: &Creature, tick: usize, canvas: &mut Canvas) {
        let (left, top) = self.cell_position(creature.cell);
        let middle = self.tile_size / 2;
        let spark_color = if tick / 3 % 2 == 0 { self.title_color } else { self.text_color };
        for spark in 0..10 {
            let spark_seed = spark + (tick / 3) as i32 * 10;
            let spark_x = left + (unit_hash(spark_seed, 5) * self.tile_size as f32) as i32;
            let spark_y = top + (unit_hash(spark_seed, 6) * self.tile_size as f32) as i32;
            canvas.fill_rectangle(spark_x.min(left + middle), spark_y, (spark_x - left - middle).abs().max(3), 2, spark_color);
        }
        let image: &Image = if creature.species == Species::Spider { &SPIDER } else { &RAT };
        if tick / 4 % 2 == 0 {
            canvas.draw_centered(image, left + middle, top + middle, creature.direction == Direction::Left);
        }
    }

    fn render_rain(&self, tick: usize, canvas: &mut Canvas) {
        let map_width = COLUMNS as i32 * self.tile_size;
        let map_height = ROWS as i32 * self.tile_size;
        for drop in 0..self.rain_drop_count {
            let start_x = (unit_hash(drop, 3) * map_width as f32) as i32;
            let start_y = (unit_hash(drop, 4) * map_height as f32) as i32;
            let fall = (tick % 100_000) as i32 * (7 + drop % 4);
            let top = self.map_top + (start_y + fall) % (map_height - 10);
            canvas.fill_rectangle(self.map_left + start_x, top, 1, 10, self.rain_color);
        }
    }

    fn render_status(&self, game: &Blackout, canvas: &mut Canvas) {
        let level = game.level();
        let heading = format!("{}. {}", game.level_index + 1, level.name);
        canvas.draw_text(&heading, self.map_left, 12, 2, self.title_color);

        let dawn_seconds = game.ticks_until_dawn.div_ceil(TICKS_PER_SECOND);
        let dawn = format!("DAWN {}:{:02}", dawn_seconds / 60, dawn_seconds % 60);
        let dawn_color = if dawn_seconds < 30 { self.overloaded_color } else { self.text_color };
        canvas.draw_text(&dawn, 800, 12, 2, dawn_color);

        canvas.draw_text(&format!("LIVES {}", game.lives), 590, 12, 2, self.text_color);

        let reel_state = if game.reel_engaged { "ON" } else { "OFF" };
        let supplies = format!(
            "CABLE {:02}  REEL {reel_state:<3}  LIT {}/{}",
            game.cable_left, game.network.customers_lit, game.network.customers_total
        );
        canvas.draw_text(&supplies, self.map_left, 42, 2, self.text_color);

        let bar_width = 250;
        let ticks_to_hold = level.seconds_to_hold * TICKS_PER_SECOND;
        let filled_width = bar_width * game.ticks_held.min(ticks_to_hold) as i32 / ticks_to_hold as i32;
        canvas.draw_text("STABLE", 590, 42, 2, self.text_color);
        canvas.fill_rectangle(700, 42, bar_width, 16, self.building_color);
        canvas.fill_rectangle(700, 42, filled_width, 16, self.supplied_color);

        canvas.draw_text(
            "ARROWS walk  SPACE reel  X pick up  ENTER tunnel  R restart  ESC menu",
            self.map_left,
            564,
            1,
            self.muted_color,
        );
    }

    fn render_message(&self, game: &Blackout, canvas: &mut Canvas) {
        let last_level_number = LEVELS.len();
        let (title, body, prompt) = match game.phase {
            Phase::Working => return,
            Phase::Briefing => (game.level().name, game.level().briefing, "ENTER to start the shift"),
            Phase::LevelWon => ("Grid stable", "Every light in the district stayed on.", "ENTER for the next district"),
            Phase::Dawn => ("Dawn broke", "The district was still dark when the sun came up.", "ENTER to try again"),
            Phase::Perished => ("Spider bite", "The city has run out of electricians.", "ENTER to try again"),
            Phase::Finished => ("City lit", "All districts have power. Good work!", "ENTER to play again"),
        };
        canvas.fill_rectangle(180, 170, 640, 270, self.feeder_color);
        canvas.fill_rectangle(184, 174, 632, 262, self.panel_color);
        canvas.draw_text(title, 210, 200, 3, self.title_color);
        for (line_index, line) in wrap_words(body, 36).iter().enumerate() {
            canvas.draw_text(line, 210, 250 + line_index as i32 * 26, 2, self.text_color);
        }
        let progress = format!("District {} of {last_level_number}", game.level_index + 1);
        canvas.draw_text(&progress, 210, 370, 1, self.muted_color);
        canvas.draw_text(prompt, 210, 396, 2, self.feeder_color);
    }
}
