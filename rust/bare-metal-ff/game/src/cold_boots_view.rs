use alloc::format;
use alloc::vec::Vec;

use coldboots::{
    BLAST_TICKS, Battle, CHARGE_RELOAD_TICKS, Campaign, Climate, MISSIONS, Point, SQUAD_SIZE, Stage, TILE_SIZE,
    Terrain, Unit, VOLUNTEER_HEALTH,
};
use uefi::proto::console::gop::BltPixel;

use crate::canvas::Canvas;
use crate::menu::{draw_pointer, wrap_words};
use crate::mouse::PointerPosition;
use crate::random::unit_hash;
use crate::sound::{Sound, SoundOutput};

const TILE: i32 = TILE_SIZE as i32;
const FIGURE_SCALE: i32 = 2;
const RECRUITS_PER_TERRACE: usize = 6;

const VOLUNTEER_BODY: [&str; 11] = [
    "....hhhh....",
    "...hhhhhh...",
    "...hhssss...",
    "....ssess...",
    "....ssss....",
    "..ppppppp...",
    ".pppyyppppgg",
    ".pp.pppp.gg.",
    "..s.pppp....",
    "....pppp....",
    "....bbbb....",
];
const ROBOT_BODY: [&str; 11] = [
    ".......a....",
    ".......m....",
    "..mmmmmmmm..",
    "..mddddddm..",
    "..mddeedem..",
    "..mddddddm..",
    "..mmmmmmmm..",
    "....dddd....",
    ".mmmmmmmmmgg",
    ".m.mmmmmm.g.",
    ".d.mmmmmm...",
];
const LEGS_STANDING: [&str; 3] = ["....b..b....", "....b..b....", "....bb.bb..."];
const LEGS_STRIDING: [&str; 3] = ["...bb.bb....", "..bb...bb...", "..b.....bb.."];

struct Palette {
    ground: BltPixel,
    ground_detail: BltPixel,
    plateau: BltPixel,
    plateau_detail: BltPixel,
    cliff: BltPixel,
    water: BltPixel,
    wave: BltPixel,
    rock: BltPixel,
    rock_light: BltPixel,
    trunk: BltPixel,
    foliage: BltPixel,
    foliage_light: BltPixel,
}

impl Palette {
    fn of(climate: Climate) -> Self {
        match climate {
            Climate::Snow => Self {
                ground: BltPixel::new(0xd8, 0xe4, 0xf0),
                ground_detail: BltPixel::new(0xbc, 0xcc, 0xe0),
                plateau: BltPixel::new(0xf6, 0xfa, 0xff),
                plateau_detail: BltPixel::new(0xdc, 0xe6, 0xf4),
                cliff: BltPixel::new(0x70, 0x78, 0x90),
                water: BltPixel::new(0x38, 0x78, 0xa8),
                wave: BltPixel::new(0x88, 0xc0, 0xe0),
                rock: BltPixel::new(0x60, 0x68, 0x78),
                rock_light: BltPixel::new(0xe8, 0xf0, 0xf8),
                trunk: BltPixel::new(0x58, 0x40, 0x30),
                foliage: BltPixel::new(0x20, 0x58, 0x48),
                foliage_light: BltPixel::new(0xe8, 0xf4, 0xf8),
            },
            Climate::Jungle => Self {
                ground: BltPixel::new(0x58, 0x88, 0x38),
                ground_detail: BltPixel::new(0x48, 0x74, 0x2c),
                plateau: BltPixel::new(0x98, 0xa8, 0x50),
                plateau_detail: BltPixel::new(0x84, 0x94, 0x40),
                cliff: BltPixel::new(0x70, 0x50, 0x30),
                water: BltPixel::new(0x28, 0x68, 0x68),
                wave: BltPixel::new(0x58, 0x98, 0x88),
                rock: BltPixel::new(0x60, 0x60, 0x50),
                rock_light: BltPixel::new(0x80, 0x98, 0x60),
                trunk: BltPixel::new(0x60, 0x40, 0x20),
                foliage: BltPixel::new(0x18, 0x50, 0x20),
                foliage_light: BltPixel::new(0x40, 0x90, 0x30),
            },
        }
    }
}

enum Figure<'a> {
    Tree,
    Hut,
    Volunteer(&'a Unit),
    Robot(&'a Unit),
}

struct Placed<'a> {
    figure: Figure<'a>,
    foot: Point,
}

pub struct ColdBootsView {
    camera: Point,
    battle_height: i32,
    depart_left: i32,
    depart_top: i32,
    depart_width: i32,
    depart_height: i32,
    sound_buttons_left: i32,
    sound_buttons_top: i32,
    sound_button_width: i32,
    sound_button_height: i32,
    sound_button_gap: i32,
    black: BltPixel,
    white: BltPixel,
    title_color: BltPixel,
    muted_color: BltPixel,
    panel_color: BltPixel,
    accent_color: BltPixel,
    danger_color: BltPixel,
    squad_shot_color: BltPixel,
    night_color: BltPixel,
    ridge_color: BltPixel,
    terrace_color: BltPixel,
}

impl ColdBootsView {
    pub fn new() -> Self {
        Self {
            camera: Point::default(),
            battle_height: 560,
            depart_left: 800,
            depart_top: 536,
            depart_width: 170,
            depart_height: 44,
            sound_buttons_left: 24,
            sound_buttons_top: 108,
            sound_button_width: 176,
            sound_button_height: 26,
            sound_button_gap: 8,
            black: BltPixel::new(0, 0, 0),
            white: BltPixel::new(0xff, 0xff, 0xff),
            title_color: BltPixel::new(0xff, 0xd8, 0x40),
            muted_color: BltPixel::new(0x90, 0xa0, 0xc8),
            panel_color: BltPixel::new(0x14, 0x1a, 0x30),
            accent_color: BltPixel::new(0xf0, 0x78, 0x20),
            danger_color: BltPixel::new(0xe8, 0x30, 0x30),
            squad_shot_color: BltPixel::new(0xff, 0xf0, 0x60),
            night_color: BltPixel::new(0x18, 0x20, 0x48),
            ridge_color: BltPixel::new(0x68, 0x80, 0xa8),
            terrace_color: BltPixel::new(0xc8, 0xd8, 0xec),
        }
    }

    pub fn point_in_world(&self, pointer: PointerPosition) -> Point {
        self.camera + Point::new(pointer.x, pointer.y.min(self.battle_height as f32))
    }

    pub fn follow_squad(&mut self, battle: &Battle, pointer: PointerPosition, canvas: &Canvas, jump: bool) {
        let Some(leader) = battle.leader_position() else {
            return;
        };
        let view = Point::new(canvas.width as f32, self.battle_height as f32);
        let half_view = view * 0.5;
        let look_ahead = (Point::new(pointer.x, pointer.y) - half_view) * 0.45;
        let wanted = leader + look_ahead - half_view;
        let furthest_x = (battle.map.columns as f32 * TILE_SIZE - view.x).max(0.0);
        let furthest_y = (battle.map.rows as f32 * TILE_SIZE - view.y).max(0.0);
        let wanted = Point::new(wanted.x.clamp(0.0, furthest_x), wanted.y.clamp(0.0, furthest_y));
        self.camera = if jump { wanted } else { self.camera + (wanted - self.camera) * 0.1 };
    }

    pub fn recruit_under(&self, campaign: &Campaign, pointer: PointerPosition) -> Option<usize> {
        (0..campaign.roster.len()).find(|index| {
            let (center_x, foot_y) = recruit_spot(*index);
            (pointer.x as i32 - center_x).abs() < 34 && (foot_y - 46..foot_y + 18).contains(&(pointer.y as i32))
        })
    }

    pub fn is_over_depart(&self, pointer: PointerPosition) -> bool {
        (self.depart_left..self.depart_left + self.depart_width).contains(&(pointer.x as i32))
            && (self.depart_top..self.depart_top + self.depart_height).contains(&(pointer.y as i32))
    }

    fn sound_button_left(&self, output: SoundOutput) -> i32 {
        match output {
            SoundOutput::Card => self.sound_buttons_left,
            SoundOutput::Speaker => self.sound_buttons_left + self.sound_button_width + self.sound_button_gap,
        }
    }

    pub fn sound_output_under(&self, pointer: PointerPosition) -> Option<SoundOutput> {
        let rows = self.sound_buttons_top..self.sound_buttons_top + self.sound_button_height;
        if !rows.contains(&(pointer.y as i32)) {
            return None;
        }
        [SoundOutput::Card, SoundOutput::Speaker].into_iter().find(|output| {
            let left = self.sound_button_left(*output);
            (left..left + self.sound_button_width).contains(&(pointer.x as i32))
        })
    }

    pub fn render(
        &self,
        campaign: &Campaign,
        sound: &Sound,
        tick: usize,
        pointer: PointerPosition,
        canvas: &mut Canvas,
    ) {
        match &campaign.battle {
            Some(battle) => {
                self.render_battle(campaign, battle, tick, canvas);
                self.render_battle_panel(campaign, battle, canvas);
            }
            None => {
                self.render_camp(campaign, tick, pointer, canvas);
                self.render_sound_choice(sound, pointer, canvas);
            }
        }
        self.render_message(campaign, canvas);
        if campaign.stage == Stage::Battle {
            self.render_crosshair(pointer, canvas);
        } else {
            draw_pointer(canvas, pointer);
        }
    }

    pub fn render_missing_mouse(&self, canvas: &mut Canvas) {
        canvas.fill_rectangle(0, 0, canvas.width as i32, canvas.height as i32, self.night_color);
        canvas.draw_text("COLD BOOTS needs a mouse", 120, 240, 3, self.title_color);
        canvas.draw_text("No mouse was found. ESC returns to the menu.", 120, 300, 2, self.white);
    }

    fn render_battle(&self, campaign: &Campaign, battle: &Battle, tick: usize, canvas: &mut Canvas) {
        let climate = campaign.mission().climate;
        let palette = Palette::of(climate);
        let first_column = (self.camera.x as i32 / TILE).max(0) as usize;
        let first_row = (self.camera.y as i32 / TILE).max(0) as usize;
        let last_column = (first_column + canvas.width / TILE as usize + 2).min(battle.map.columns);
        let last_row = (first_row + self.battle_height as usize / TILE as usize + 3).min(battle.map.rows);

        let mut placed: Vec<Placed> = Vec::new();
        for row in first_row..last_row {
            for column in first_column..last_column {
                let tile = battle.map.tile_index(column, row);
                self.render_terrain(battle, tile, &palette, tick, canvas);
                if battle.map.tiles[tile] == Terrain::Tree {
                    let foot = battle.map.tile_center(tile) + Point::new(0.0, TILE_SIZE / 2.0);
                    placed.push(Placed { figure: Figure::Tree, foot });
                }
            }
        }
        if let Some(target) = battle.march_target {
            self.render_march_flag(target, canvas);
        }
        for volunteer in battle.squad.iter().filter(|volunteer| !volunteer.unit.alive()) {
            let (x, y) = self.on_screen(volunteer.unit.position);
            canvas.fill_rectangle(x - 12, y - 3, 24, 7, self.accent_color);
            canvas.fill_rectangle(x + 8, y - 4, 8, 8, BltPixel::new(0x20, 0x90, 0x90));
        }

        placed.extend(battle.huts.iter().filter(|hut| hut.standing).map(|hut| Placed {
            figure: Figure::Hut,
            foot: hut.center + Point::new(0.0, TILE_SIZE),
        }));
        let volunteers = battle.survivors().map(|volunteer| &volunteer.unit);
        placed.extend(volunteers.map(|unit| Placed { figure: Figure::Volunteer(unit), foot: unit.position }));
        placed.extend(battle.robots.iter().map(|unit| Placed { figure: Figure::Robot(unit), foot: unit.position }));
        placed.sort_by(|first, second| first.foot.y.total_cmp(&second.foot.y));
        for item in &placed {
            let (x, foot_y) = self.on_screen(item.foot);
            match item.figure {
                Figure::Tree => self.render_tree(climate, &palette, x, foot_y, canvas),
                Figure::Hut => self.render_hut(climate, &palette, x, foot_y, tick, canvas),
                Figure::Volunteer(unit) => self.render_unit(battle, unit, true, tick, canvas),
                Figure::Robot(unit) => self.render_unit(battle, unit, false, tick, canvas),
            }
        }

        for shot in &battle.shots {
            let (x, y) = self.on_screen(shot.position);
            let (color, size) = if shot.from_squad { (self.squad_shot_color, 4) } else { (self.danger_color, 6) };
            canvas.fill_rectangle(x - size / 2 - 1, y - 13, size + 2, size + 2, self.black);
            canvas.fill_rectangle(x - size / 2, y - 12, size, size, color);
        }
        for charge in &battle.charges {
            let progress = charge.flight_progress();
            let (x, y) = self.on_screen(charge.origin + (charge.destination - charge.origin) * progress);
            let arc_height = (progress * (1.0 - progress) * 240.0) as i32;
            canvas.fill_rectangle(x - 4, y - 2, 8, 4, self.black);
            canvas.fill_rectangle(x - 5, y - arc_height - 14, 10, 10, self.danger_color);
            canvas.fill_rectangle(x - 2, y - arc_height - 18, 4, 4, self.squad_shot_color);
        }
        for blast in &battle.blasts {
            self.render_blast(blast.center, blast.age_ticks, canvas);
        }
    }

    fn on_screen(&self, position: Point) -> (i32, i32) {
        ((position.x - self.camera.x) as i32, (position.y - self.camera.y) as i32)
    }

    fn render_terrain(&self, battle: &Battle, tile: usize, palette: &Palette, tick: usize, canvas: &mut Canvas) {
        let column = tile % battle.map.columns;
        let row = tile / battle.map.columns;
        let left = column as i32 * TILE - self.camera.x as i32;
        let top = row as i32 * TILE - self.camera.y as i32;
        let detail_x = (unit_hash(tile as i32, 11) * 24.0) as i32;
        let detail_y = (unit_hash(tile as i32, 12) * 24.0) as i32;
        let terrain = battle.map.tiles[tile];
        let hut_is_high =
            terrain == Terrain::HutWall && battle.huts.iter().any(|hut| hut.on_plateau && hut.top_left_tile.abs_diff(tile) <= battle.map.columns + 1);
        match terrain {
            Terrain::Water => {
                canvas.fill_rectangle(left, top, TILE, TILE, palette.water);
                let drift = ((tick / 10 + tile * 5) % 20) as i32;
                canvas.fill_rectangle(left + drift, top + detail_y, 10, 2, palette.wave);
            }
            Terrain::Plateau | Terrain::HutWall if terrain == Terrain::Plateau || hut_is_high => {
                canvas.fill_rectangle(left, top, TILE, TILE, palette.plateau);
                canvas.fill_rectangle(left + detail_x, top + detail_y, 6, 2, palette.plateau_detail);
                let is_low = |neighbour: Terrain| !matches!(neighbour, Terrain::Plateau | Terrain::Ramp | Terrain::HutWall);
                let columns = battle.map.columns;
                if row + 1 < battle.map.rows && is_low(battle.map.tiles[tile + columns]) {
                    canvas.fill_rectangle(left, top + TILE - 14, TILE, 14, palette.cliff);
                    canvas.fill_rectangle(left + detail_x, top + TILE - 14, 3, 14, self.panel_color);
                }
                if row > 0 && is_low(battle.map.tiles[tile - columns]) {
                    canvas.fill_rectangle(left, top, TILE, 3, palette.cliff);
                }
                if column > 0 && is_low(battle.map.tiles[tile - 1]) {
                    canvas.fill_rectangle(left, top, 4, TILE, palette.cliff);
                }
                if column + 1 < columns && is_low(battle.map.tiles[tile + 1]) {
                    canvas.fill_rectangle(left + TILE - 4, top, 4, TILE, palette.cliff);
                }
            }
            Terrain::Ramp => {
                canvas.fill_rectangle(left, top, TILE, TILE, palette.plateau_detail);
                for plank in 0..4 {
                    canvas.fill_rectangle(left + 2, top + plank * 8 + 2, TILE - 4, 3, palette.trunk);
                }
            }
            _ => {
                canvas.fill_rectangle(left, top, TILE, TILE, palette.ground);
                canvas.fill_rectangle(left + detail_x, top + detail_y, 6, 2, palette.ground_detail);
                if terrain == Terrain::Rock {
                    canvas.fill_rectangle(left + 4, top + 8, 24, 20, palette.rock);
                    canvas.fill_rectangle(left + 8, top + 5, 15, 7, palette.rock_light);
                }
            }
        }
    }

    fn render_tree(&self, climate: Climate, palette: &Palette, x: i32, foot_y: i32, canvas: &mut Canvas) {
        canvas.fill_rectangle(x - 3, foot_y - 12, 6, 12, palette.trunk);
        match climate {
            Climate::Snow => {
                for tier in 0..4 {
                    let half_width = 15 - tier * 3;
                    let top = foot_y - 18 - tier * 9;
                    canvas.fill_rectangle(x - half_width, top, half_width * 2, 9, palette.foliage);
                    canvas.fill_rectangle(x - half_width + 2, top, half_width * 2 - 6, 3, palette.foliage_light);
                }
            }
            Climate::Jungle => {
                canvas.fill_rectangle(x - 3, foot_y - 26, 6, 16, palette.trunk);
                canvas.fill_rectangle(x - 18, foot_y - 38, 36, 14, palette.foliage);
                canvas.fill_rectangle(x - 12, foot_y - 46, 24, 10, palette.foliage);
                canvas.fill_rectangle(x - 14, foot_y - 40, 12, 4, palette.foliage_light);
                canvas.fill_rectangle(x + 2, foot_y - 34, 12, 4, palette.foliage_light);
            }
        }
    }

    fn render_hut(
        &self,
        climate: Climate,
        palette: &Palette,
        x: i32,
        foot_y: i32,
        tick: usize,
        canvas: &mut Canvas,
    ) {
        let wall_color = if climate == Climate::Snow { BltPixel::new(0x88, 0x50, 0x38) } else { BltPixel::new(0xa8, 0x80, 0x40) };
        canvas.fill_rectangle(x - 28, foot_y - 38, 56, 36, wall_color);
        for plank in 0..4 {
            canvas.fill_rectangle(x - 28, foot_y - 32 + plank * 8, 56, 2, palette.trunk);
        }
        for tier in 0..6 {
            let half_width = 34 - tier * 5;
            canvas.fill_rectangle(x - half_width, foot_y - 44 - tier * 5, half_width * 2, 6, palette.cliff);
        }
        canvas.fill_rectangle(x - 22, foot_y - 64, 44, 5, palette.foliage_light);
        canvas.fill_rectangle(x - 26, foot_y - 26, 16, 24, self.black);
        let beacon = if tick / 20 % 2 == 0 { self.danger_color } else { self.panel_color };
        canvas.fill_rectangle(x + 14, foot_y - 92, 3, 24, self.panel_color);
        canvas.fill_rectangle(x + 11, foot_y - 98, 9, 8, beacon);
    }

    fn render_unit(&self, battle: &Battle, unit: &Unit, is_volunteer: bool, tick: usize, canvas: &mut Canvas) {
        let (x, y) = self.on_screen(unit.position);
        let wading = battle.map.terrain_at(unit.position) == Terrain::Water;
        let striding = unit.walking && tick / 8 % 2 == 0;
        let flashing = unit.ticks_since_hit < 8;
        self.render_figure(is_volunteer, x, y + 6, unit.faces_left, striding, wading, flashing, canvas);
    }

    fn render_figure(
        &self,
        is_volunteer: bool,
        center_x: i32,
        foot_y: i32,
        mirrored: bool,
        striding: bool,
        wading: bool,
        flashing: bool,
        canvas: &mut Canvas,
    ) {
        let body = if is_volunteer { &VOLUNTEER_BODY } else { &ROBOT_BODY };
        let legs = if striding { &LEGS_STRIDING } else { &LEGS_STANDING };
        let color_of = |symbol: u8| {
            if symbol == b'.' {
                return None;
            }
            if flashing {
                return Some(self.white);
            }
            Some(match symbol {
                b'h' => BltPixel::new(0x18, 0x88, 0x90),
                b's' => BltPixel::new(0xf0, 0xc0, 0x98),
                b'p' => self.accent_color,
                b'y' => self.squad_shot_color,
                b'm' => BltPixel::new(0x78, 0x68, 0x98),
                b'd' => BltPixel::new(0x38, 0x30, 0x50),
                b'a' => self.danger_color,
                b'g' => BltPixel::new(0x40, 0x44, 0x50),
                b'e' if is_volunteer => self.black,
                b'e' => BltPixel::new(0x60, 0xff, 0x90),
                _ => BltPixel::new(0x28, 0x28, 0x38),
            })
        };
        let sunk_rows = if wading { 3 } else { 0 };
        let shown_legs = &legs[..legs.len() - sunk_rows];
        let height = (body.len() + shown_legs.len()) as i32 * FIGURE_SCALE;
        let left = center_x - 6 * FIGURE_SCALE;
        for (row, pattern) in body.iter().chain(shown_legs).enumerate() {
            let symbol_count = pattern.len();
            for (column, symbol) in pattern.bytes().enumerate() {
                if let Some(color) = color_of(symbol) {
                    let shown_column = if mirrored { symbol_count - 1 - column } else { column };
                    canvas.fill_rectangle(
                        left + shown_column as i32 * FIGURE_SCALE,
                        foot_y - height + row as i32 * FIGURE_SCALE,
                        FIGURE_SCALE,
                        FIGURE_SCALE,
                        color,
                    );
                }
            }
        }
        if wading {
            canvas.fill_rectangle(center_x - 14, foot_y - 2, 28, 2, self.white);
        }
    }

    fn render_march_flag(&self, target: Point, canvas: &mut Canvas) {
        let (x, y) = self.on_screen(target);
        canvas.fill_rectangle(x - 1, y - 20, 2, 22, self.black);
        canvas.fill_rectangle(x + 1, y - 20, 12, 8, self.accent_color);
    }

    fn render_blast(&self, center: Point, age_ticks: usize, canvas: &mut Canvas) {
        let (x, y) = self.on_screen(center);
        let growth = age_ticks as f32 / BLAST_TICKS as f32;
        for ember in 0..26 {
            let offset_x = (unit_hash(ember, 21) * 2.0 - 1.0) * 60.0 * (0.3 + growth);
            let offset_y = (unit_hash(ember, 22) * 2.0 - 1.0) * 50.0 * (0.3 + growth) - growth * 24.0;
            let size = (20.0 * (1.0 - growth)) as i32 + 3;
            let color = match ember % 3 {
                0 => self.squad_shot_color,
                1 => self.accent_color,
                _ => self.panel_color,
            };
            canvas.fill_rectangle(x + offset_x as i32 - size / 2, y + offset_y as i32 - size / 2, size, size, color);
        }
    }

    fn render_crosshair(&self, pointer: PointerPosition, canvas: &mut Canvas) {
        let (x, y) = (pointer.x as i32, pointer.y as i32);
        for (thickness, color) in [(4, self.black), (2, self.danger_color)] {
            let half = thickness / 2;
            canvas.fill_rectangle(x - 13, y - half, 9, thickness, color);
            canvas.fill_rectangle(x + 4, y - half, 9, thickness, color);
            canvas.fill_rectangle(x - half, y - 13, thickness, 9, color);
            canvas.fill_rectangle(x - half, y + 4, thickness, 9, color);
        }
    }

    fn render_battle_panel(&self, campaign: &Campaign, battle: &Battle, canvas: &mut Canvas) {
        let top = self.battle_height;
        canvas.fill_rectangle(0, top, canvas.width as i32, canvas.height as i32 - top, self.panel_color);
        for (place, volunteer) in battle.squad.iter().enumerate() {
            let left = 12 + place as i32 * 92;
            let name = campaign.roster[volunteer.roster_index].name;
            let name_color = if volunteer.unit.alive() { self.white } else { self.danger_color };
            canvas.draw_text(name, left, top + 6, 1, name_color);
            for heart in 0..VOLUNTEER_HEALTH {
                let color = if heart < volunteer.unit.health { self.danger_color } else { self.black };
                canvas.fill_rectangle(left + heart as i32 * 14, top + 20, 11, 10, color);
            }
        }
        let remaining = format!("HUTS {}  ROBOTS {}", battle.huts_standing(), battle.robots.len());
        canvas.draw_text(&remaining, 390, top + 5, 2, self.title_color);
        canvas.draw_text("LEFT walk  hold RIGHT shoot  MIDDLE or SPACE throw", 390, top + 27, 1, self.muted_color);

        canvas.draw_text("CHARGE", 808, top + 6, 1, self.white);
        let meter_width = 180;
        let loaded_ticks = CHARGE_RELOAD_TICKS - battle.charge_reload_ticks;
        let loaded_width = meter_width * loaded_ticks as i32 / CHARGE_RELOAD_TICKS as i32;
        canvas.fill_rectangle(808, top + 19, meter_width, 12, self.black);
        canvas.fill_rectangle(808, top + 19, loaded_width, 12, self.accent_color);
    }

    fn render_grave(&self, center_x: i32, foot_y: i32, canvas: &mut Canvas) {
        canvas.fill_rectangle(center_x - 5, foot_y - 40, 10, 40, self.panel_color);
        canvas.fill_rectangle(center_x - 14, foot_y - 31, 28, 10, self.panel_color);
        canvas.fill_rectangle(center_x - 3, foot_y - 38, 6, 38, self.white);
        canvas.fill_rectangle(center_x - 12, foot_y - 29, 24, 6, self.white);
        canvas.fill_rectangle(center_x - 12, foot_y - 7, 24, 3, self.terrace_color);
        canvas.fill_rectangle(center_x - 18, foot_y - 4, 36, 4, self.terrace_color);
    }

    fn render_camp(&self, campaign: &Campaign, tick: usize, pointer: PointerPosition, canvas: &mut Canvas) {
        let width = canvas.width as i32;
        canvas.fill_rectangle(0, 0, width, canvas.height as i32, self.night_color);
        for star in 0..60 {
            let x = (unit_hash(star, 31) * width as f32) as i32;
            let y = (unit_hash(star, 32) * 260.0) as i32;
            canvas.fill_rectangle(x, y, 2, 2, self.muted_color);
        }
        for row in (130..520).step_by(2) {
            let jagged = (unit_hash(row / 10, 33) * 16.0) as i32;
            let half_width = 60 + (row - 130) * 12 / 10 + jagged;
            let color = if row < 190 + jagged { self.terrace_color } else { self.ridge_color };
            canvas.fill_rectangle(540 - half_width, row, half_width * 2 - 40, 2, color);
        }
        for terrace in 0..3 {
            let (first_x, foot_y) = recruit_spot(terrace * RECRUITS_PER_TERRACE);
            let (last_x, _) = recruit_spot(terrace * RECRUITS_PER_TERRACE + RECRUITS_PER_TERRACE - 1);
            canvas.fill_rectangle(first_x - 46, foot_y, last_x - first_x + 92, 16, self.terrace_color);
        }
        self.render_tent(430, 176, canvas);
        self.render_tent(610, 182, canvas);
        self.render_campfire(520, 184, tick, canvas);

        let hovered = self.recruit_under(campaign, pointer);
        for (index, recruit) in campaign.roster.iter().enumerate() {
            let (center_x, foot_y) = recruit_spot(index);
            let name_left = center_x - recruit.name.len() as i32 * 4;
            if recruit.fallen {
                self.render_grave(center_x, foot_y, canvas);
                canvas.draw_text(recruit.name, name_left, foot_y + 4, 1, self.panel_color);
                continue;
            }
            if recruit.selected || hovered == Some(index) {
                let color = if recruit.selected { self.title_color } else { self.white };
                canvas.fill_rectangle(center_x - 20, foot_y - 36, 40, 36, color);
                canvas.fill_rectangle(center_x - 17, foot_y - 33, 34, 33, self.ridge_color);
            }
            self.render_figure(true, center_x, foot_y, index % 2 == 1, false, false, false, canvas);
            canvas.draw_text(recruit.name, name_left, foot_y + 4, 1, self.black);
            for medal in 0..recruit.missions_survived as i32 {
                canvas.fill_rectangle(center_x - 16 + medal * 11, foot_y - 46, 8, 8, self.accent_color);
            }
        }

        let mission = campaign.mission();
        canvas.draw_text("COLD BOOTS", 24, 20, 4, self.title_color);
        let heading = format!("Mission {} of {}: {}", campaign.mission_index + 1, MISSIONS.len(), mission.name);
        canvas.draw_text(&heading, 24, 64, 2, self.white);
        let picked = format!("Squad {}/{SQUAD_SIZE}", campaign.selected_count());
        canvas.draw_text(&picked, 800, 24, 2, self.white);
        canvas.draw_text("Click volunteers to", 800, 50, 1, self.muted_color);
        canvas.draw_text("add or remove them", 800, 62, 1, self.muted_color);

        canvas.fill_rectangle(0, 520, width, 80, self.panel_color);
        for (line_index, line) in wrap_words(mission.briefing, 46).iter().enumerate() {
            canvas.draw_text(line, 24, 526 + line_index as i32 * 22, 2, self.white);
        }
        let button_color = if campaign.selected_count() == 0 {
            self.muted_color
        } else if self.is_over_depart(pointer) {
            self.title_color
        } else {
            self.accent_color
        };
        canvas.fill_rectangle(self.depart_left, self.depart_top, self.depart_width, self.depart_height, button_color);
        canvas.draw_text("DEPART", self.depart_left + 37, self.depart_top + 14, 2, self.black);
    }

    fn render_sound_choice(&self, sound: &Sound, pointer: PointerPosition, canvas: &mut Canvas) {
        canvas.draw_text("Sound - click to choose and test", self.sound_buttons_left, 94, 1, self.white);
        for (output, label) in [(SoundOutput::Card, "HD AUDIO"), (SoundOutput::Speaker, "PC SPEAKER")] {
            let left = self.sound_button_left(output);
            let available = output == SoundOutput::Speaker || sound.card_works();
            let (button_color, text_color) = if !available {
                (self.panel_color, self.muted_color)
            } else if sound.output == output {
                (self.title_color, self.black)
            } else if self.sound_output_under(pointer) == Some(output) {
                (self.white, self.black)
            } else {
                (self.ridge_color, self.white)
            };
            let (top, width) = (self.sound_buttons_top, self.sound_button_width);
            canvas.fill_rectangle(left, top, width, self.sound_button_height, button_color);
            let text_left = left + (width - label.len() as i32 * 16) / 2;
            canvas.draw_text(label, text_left, top + 5, 2, text_color);
        }
        let description_top = self.sound_buttons_top + self.sound_button_height + 6;
        canvas.draw_text(&sound.card_description(), self.sound_buttons_left, description_top, 1, self.muted_color);
    }

    fn render_tent(&self, center_x: i32, foot_y: i32, canvas: &mut Canvas) {
        for row in 0..30 {
            canvas.fill_rectangle(center_x - row, foot_y - 30 + row, row * 2, 1, BltPixel::new(0x30, 0x80, 0x78));
        }
        for row in 0..18 {
            canvas.fill_rectangle(center_x - row / 3, foot_y - 18 + row, row * 2 / 3, 1, self.title_color);
        }
    }

    fn render_campfire(&self, center_x: i32, foot_y: i32, tick: usize, canvas: &mut Canvas) {
        canvas.fill_rectangle(center_x - 12, foot_y - 4, 24, 5, BltPixel::new(0x58, 0x38, 0x20));
        for flame in 0..7 {
            let flicker = (unit_hash(flame + (tick / 6) as i32 * 7, 41) * 16.0) as i32;
            let color = if flame % 2 == 0 { self.accent_color } else { self.squad_shot_color };
            canvas.fill_rectangle(center_x - 10 + flame * 3, foot_y - 8 - flicker, 3, flicker + 4, color);
        }
    }

    fn render_message(&self, campaign: &Campaign, canvas: &mut Canvas) {
        let (title, body) = match campaign.stage {
            Stage::Camp | Stage::Battle => return,
            Stage::MissionWon => ("Station silent", "The huts are gone. Three new volunteers are climbing up to the camp."),
            Stage::MissionLost => ("Squad lost", "Nobody came back. Pick another squad on the ridge and try again."),
            Stage::CampaignWon => ("Signal off", "The last robot stopped moving. The mountains and the jungle are quiet again."),
            Stage::CampaignLost => ("Empty ridge", "There is nobody left to send. The robots keep the weather to themselves."),
        };
        canvas.fill_rectangle(180, 180, 640, 220, self.accent_color);
        canvas.fill_rectangle(184, 184, 632, 212, self.panel_color);
        canvas.draw_text(title, 210, 206, 3, self.title_color);
        for (line_index, line) in wrap_words(body, 36).iter().enumerate() {
            canvas.draw_text(line, 210, 250 + line_index as i32 * 26, 2, self.white);
        }
        canvas.draw_text("Click or ENTER to continue", 210, 362, 2, self.accent_color);
    }
}

fn recruit_spot(index: usize) -> (i32, i32) {
    let place = (index % RECRUITS_PER_TERRACE) as i32;
    match index / RECRUITS_PER_TERRACE {
        0 => (240 + place * 112, 480),
        1 => (290 + place * 92, 385),
        _ => (340 + place * 72, 290),
    }
}
