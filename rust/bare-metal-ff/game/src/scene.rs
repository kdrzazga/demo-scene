use alloc::vec::Vec;
use uefi::proto::console::gop::BltPixel;

use crate::canvas::Canvas;
use crate::random::{Random, floor_to_i32, unit_hash};
use crate::sprites::{
    Animation, BUILDING_END, CODY_WALK, DAMND_PUNCH, DAMND_STAND, DAMND_WALK, DOOR_WALL, FENCE, FLOOR,
    HAGGARD_WALK, Image, ORIBER_LYING, SKYLINE, WINDOW_WALL, WRECK,
};

#[derive(Clone, Copy, PartialEq)]
enum DamndAction {
    Standing,
    Walking,
    Punching,
}

struct Enemy {
    animation: &'static Animation,
    mirrored: bool,
    world_x: f32,
    ground_y: f32,
    lift: f32,
    walking_speed: f32,
    hits_taken: u32,
    knocked_out: bool,
    spawned_at_tick: usize,
}

struct Drawable {
    image: &'static Image,
    center_x: i32,
    center_y: i32,
    depth_y: i32,
    mirrored: bool,
}

pub struct Scene {
    pub view_width: usize,
    pub view_height: usize,
    pub ticks_per_second: usize,
    tick: usize,
    camera_x: f32,
    damnd_world_x: f32,
    damnd_y: f32,
    damnd_action: DamndAction,
    action_started_at_tick: usize,
    distance_since_rest: f32,
    enemies: Vec<Enemy>,
    next_spawn_world_x: f32,
    random: Random,
    sky_color: BltPixel,
    damnd_walking_speed: f32,
    damnd_vertical_speed: f32,
    damnd_highest_y: f32,
    damnd_lowest_y: f32,
    scroll_threshold_x: f32,
    stand_duration_ticks: usize,
    punch_duration_ticks: usize,
    rest_after_distance: f32,
    punch_trigger_distance: f32,
    hit_reach_behind: f32,
    hit_reach_ahead: f32,
    hit_tolerance_y: f32,
    knockback_distance: f32,
    hits_to_knock_out: u32,
    knocked_out_speed_x: f32,
    knocked_out_rise_speed: f32,
    enemy_spawn_gap_minimum: f32,
    enemy_spawn_gap_variation: f32,
    enemy_ground_y_highest: f32,
    enemy_ground_y_range: f32,
    haggard_first_world_x: f32,
    haggard_probability: f32,
    segment_width: f32,
    floor_tile_width: f32,
    wall_spacing: f32,
    wall_center_y: i32,
    wreck_center_y: i32,
    floor_center_y: i32,
    oriber_spacing: f32,
    oriber_first_world_x: f32,
    oriber_scatter: f32,
    offscreen_margin: f32,
}

impl Scene {
    pub fn new(seed: u32) -> Self {
        Self {
            view_width: 1000,
            view_height: 600,
            ticks_per_second: 60,
            tick: 0,
            camera_x: 0.0,
            damnd_world_x: 300.0,
            damnd_y: 450.0,
            damnd_action: DamndAction::Standing,
            action_started_at_tick: 0,
            distance_since_rest: 0.0,
            enemies: Vec::new(),
            next_spawn_world_x: 1800.0,
            random: Random::new(seed),
            sky_color: BltPixel::new(0x66, 0x99, 0xcc),
            damnd_walking_speed: 5.0,
            damnd_vertical_speed: 10.0 / 3.0,
            damnd_highest_y: 360.0,
            damnd_lowest_y: 480.0,
            scroll_threshold_x: 525.0,
            stand_duration_ticks: 300,
            punch_duration_ticks: 54,
            rest_after_distance: 3000.0,
            punch_trigger_distance: 140.0,
            hit_reach_behind: 30.0,
            hit_reach_ahead: 170.0,
            hit_tolerance_y: 45.0,
            knockback_distance: 180.0,
            hits_to_knock_out: 3,
            knocked_out_speed_x: 14.0,
            knocked_out_rise_speed: 9.0,
            enemy_spawn_gap_minimum: 700.0,
            enemy_spawn_gap_variation: 900.0,
            enemy_ground_y_highest: 390.0,
            enemy_ground_y_range: 60.0,
            haggard_first_world_x: 11111.0,
            haggard_probability: 0.25,
            segment_width: 5280.0,
            floor_tile_width: 240.0,
            wall_spacing: 262.0,
            wall_center_y: 220,
            wreck_center_y: 242,
            floor_center_y: 527,
            oriber_spacing: 2222.0,
            oriber_first_world_x: 1000.0,
            oriber_scatter: 1000.0,
            offscreen_margin: 500.0,
        }
    }

    pub fn update(&mut self) {
        self.tick += 1;
        self.update_damnd();
        self.update_enemies();
        self.spawn_enemies();
    }

    fn change_action(&mut self, action: DamndAction) {
        self.damnd_action = action;
        self.action_started_at_tick = self.tick;
    }

    fn ticks_in_action(&self) -> usize {
        self.tick - self.action_started_at_tick
    }

    fn update_damnd(&mut self) {
        match self.damnd_action {
            DamndAction::Standing => {
                if self.ticks_in_action() >= self.stand_duration_ticks {
                    self.change_action(DamndAction::Walking);
                }
            }
            DamndAction::Walking => self.walk_damnd(),
            DamndAction::Punching => {
                if self.ticks_in_action() >= self.punch_duration_ticks {
                    self.change_action(DamndAction::Walking);
                } else if self.punch_is_landing() {
                    self.land_punch();
                }
            }
        }
    }

    fn walk_damnd(&mut self) {
        self.damnd_world_x += self.damnd_walking_speed;
        self.distance_since_rest += self.damnd_walking_speed;
        if self.damnd_world_x - self.camera_x > self.scroll_threshold_x {
            self.camera_x = self.damnd_world_x - self.scroll_threshold_x;
        }

        if let Some(target_y) = self.nearest_enemy_ahead_y() {
            let difference = target_y - self.damnd_y;
            let step = difference.clamp(-self.damnd_vertical_speed, self.damnd_vertical_speed);
            self.damnd_y = (self.damnd_y + step).clamp(self.damnd_highest_y, self.damnd_lowest_y);
        }

        if self.enemy_in_punch_range() {
            self.change_action(DamndAction::Punching);
        } else if self.distance_since_rest >= self.rest_after_distance {
            self.distance_since_rest = 0.0;
            self.change_action(DamndAction::Standing);
        }
    }

    fn nearest_enemy_ahead_y(&self) -> Option<f32> {
        self.enemies
            .iter()
            .filter(|enemy| !enemy.knocked_out && enemy.world_x > self.damnd_world_x)
            .min_by(|first, second| first.world_x.total_cmp(&second.world_x))
            .map(|enemy| enemy.ground_y)
    }

    fn enemy_in_punch_range(&self) -> bool {
        self.enemies.iter().any(|enemy| {
            let distance_ahead = enemy.world_x - self.damnd_world_x;
            !enemy.knocked_out
                && distance_ahead > 0.0
                && distance_ahead < self.punch_trigger_distance
                && (enemy.ground_y - self.damnd_y).abs() < self.hit_tolerance_y
        })
    }

    fn punch_is_landing(&self) -> bool {
        let frame_index = DAMND_PUNCH.frame_index_at(self.ticks_in_action(), self.ticks_per_second);
        matches!(frame_index, 1 | 2 | 5 | 6)
    }

    fn land_punch(&mut self) {
        for enemy in self.enemies.iter_mut().filter(|enemy| !enemy.knocked_out) {
            let distance_ahead = enemy.world_x - self.damnd_world_x;
            let within_reach = distance_ahead > -self.hit_reach_behind && distance_ahead < self.hit_reach_ahead;
            if within_reach && (enemy.ground_y - self.damnd_y).abs() < self.hit_tolerance_y {
                enemy.world_x += self.knockback_distance;
                enemy.hits_taken += 1;
                enemy.knocked_out = enemy.hits_taken >= self.hits_to_knock_out;
            }
        }
    }

    fn update_enemies(&mut self) {
        for enemy in &mut self.enemies {
            if enemy.knocked_out {
                enemy.world_x += self.knocked_out_speed_x;
                enemy.lift += self.knocked_out_rise_speed;
            } else {
                enemy.world_x -= enemy.walking_speed;
            }
        }
        let left_limit = self.camera_x - self.offscreen_margin;
        let right_limit = self.camera_x + self.view_width as f32 + self.offscreen_margin * 2.0;
        let sky_limit = self.view_height as f32 + self.offscreen_margin;
        self.enemies.retain(|enemy| {
            enemy.world_x > left_limit && enemy.world_x < right_limit && enemy.lift < sky_limit
        });
    }

    fn spawn_enemies(&mut self) {
        let spawn_line = self.camera_x + self.view_width as f32 + self.offscreen_margin / 2.0;
        while self.next_spawn_world_x < spawn_line {
            let is_haggard = self.next_spawn_world_x > self.haggard_first_world_x
                && self.random.next_unit() < self.haggard_probability;
            let enemy = Enemy {
                animation: if is_haggard { &HAGGARD_WALK } else { &CODY_WALK },
                mirrored: is_haggard,
                world_x: spawn_line,
                ground_y: self.enemy_ground_y_highest + self.enemy_ground_y_range * self.random.next_unit(),
                lift: 0.0,
                walking_speed: 3.0 + 4.0 * self.random.next_unit(),
                hits_taken: 0,
                knocked_out: false,
                spawned_at_tick: self.tick,
            };
            self.enemies.push(enemy);
            self.next_spawn_world_x +=
                self.enemy_spawn_gap_minimum + self.enemy_spawn_gap_variation * self.random.next_unit();
        }
    }

    fn screen_x(&self, world_x: f32) -> i32 {
        floor_to_i32(world_x - self.camera_x)
    }

    pub fn render(&self, canvas: &mut Canvas) {
        canvas.fill_rectangle(0, 0, canvas.width as i32, canvas.height as i32, self.sky_color);
        self.render_repeating_layer(canvas, &SKYLINE, 19..28);
        self.render_repeating_layer(canvas, &FENCE, 19..28);
        self.render_floor(canvas);
        self.render_buildings(canvas);
        self.render_lying_oribers(canvas);
        self.render_fighters(canvas);
    }

    fn visible_segments(&self) -> core::ops::RangeInclusive<i32> {
        let first = floor_to_i32(self.camera_x / self.segment_width) - 2;
        let last = floor_to_i32((self.camera_x + self.view_width as f32) / self.segment_width);
        first..=last
    }

    fn render_repeating_layer(&self, canvas: &mut Canvas, image: &Image, tile_indices: core::ops::Range<i32>) {
        for segment in self.visible_segments() {
            let segment_x = segment as f32 * self.segment_width;
            for tile_index in tile_indices.clone() {
                let world_x = segment_x + tile_index as f32 * self.floor_tile_width;
                canvas.draw_centered(image, self.screen_x(world_x), self.wall_center_y, false);
            }
        }
    }

    fn render_floor(&self, canvas: &mut Canvas) {
        let first_tile = floor_to_i32((self.camera_x - self.offscreen_margin) / self.floor_tile_width);
        let last_tile = floor_to_i32((self.camera_x + self.view_width as f32 + self.offscreen_margin) / self.floor_tile_width);
        for tile_index in first_tile..=last_tile {
            let world_x = tile_index as f32 * self.floor_tile_width;
            canvas.draw_centered(&FLOOR, self.screen_x(world_x), self.floor_center_y, false);
        }
    }

    fn render_buildings(&self, canvas: &mut Canvas) {
        for segment in self.visible_segments() {
            let segment_x = segment as f32 * self.segment_width;
            for wall_index in 5..8 {
                let world_x = segment_x + wall_index as f32 * self.wall_spacing;
                canvas.draw_centered(&WINDOW_WALL, self.screen_x(world_x), self.wall_center_y, false);
            }
            let building_end_x = segment_x + 8.5 * (self.floor_tile_width + 11.0);
            canvas.draw_centered(&BUILDING_END, self.screen_x(building_end_x), self.wall_center_y, false);
            let wreck_x = segment_x + 8.5 * (self.floor_tile_width + 88.0);
            canvas.draw_centered(&WRECK, self.screen_x(wreck_x), self.wreck_center_y, false);
            for wall_index in 13..18 {
                let world_x = segment_x + wall_index as f32 * self.wall_spacing;
                let image = match wall_index {
                    15 => &DOOR_WALL,
                    17 => &BUILDING_END,
                    _ => &WINDOW_WALL,
                };
                canvas.draw_centered(image, self.screen_x(world_x), self.wall_center_y, false);
            }
        }
    }

    fn render_lying_oribers(&self, canvas: &mut Canvas) {
        let first_slot = floor_to_i32(
            (self.camera_x - self.offscreen_margin - self.oriber_first_world_x - self.oriber_scatter) / self.oriber_spacing,
        )
        .max(1);
        let last_slot = floor_to_i32(
            (self.camera_x + self.view_width as f32 + self.offscreen_margin - self.oriber_first_world_x) / self.oriber_spacing,
        );
        for slot in first_slot..=last_slot {
            let world_x = self.oriber_first_world_x
                + slot as f32 * self.oriber_spacing
                + self.oriber_scatter * unit_hash(slot, 1);
            let center_y = self.enemy_ground_y_highest + self.enemy_ground_y_range * unit_hash(slot, 2);
            canvas.draw_centered(&ORIBER_LYING, self.screen_x(world_x), center_y as i32, slot % 2 == 0);
        }
    }

    fn damnd_image(&self) -> &'static Image {
        let animation = match self.damnd_action {
            DamndAction::Standing => &DAMND_STAND,
            DamndAction::Walking => &DAMND_WALK,
            DamndAction::Punching => &DAMND_PUNCH,
        };
        animation.frame_at(self.ticks_in_action(), self.ticks_per_second)
    }

    fn render_fighters(&self, canvas: &mut Canvas) {
        let mut drawables: Vec<Drawable> = self
            .enemies
            .iter()
            .map(|enemy| {
                let image = if enemy.knocked_out {
                    enemy.animation.frames[0]
                } else {
                    enemy.animation.frame_at(self.tick - enemy.spawned_at_tick, self.ticks_per_second)
                };
                Drawable {
                    image,
                    center_x: self.screen_x(enemy.world_x),
                    center_y: (enemy.ground_y - enemy.lift) as i32,
                    depth_y: enemy.ground_y as i32,
                    mirrored: enemy.mirrored,
                }
            })
            .collect();
        drawables.push(Drawable {
            image: self.damnd_image(),
            center_x: self.screen_x(self.damnd_world_x),
            center_y: self.damnd_y as i32,
            depth_y: self.damnd_y as i32,
            mirrored: false,
        });
        drawables.sort_by_key(|drawable| drawable.depth_y);
        for drawable in &drawables {
            canvas.draw_centered(drawable.image, drawable.center_x, drawable.center_y, drawable.mirrored);
        }
    }
}
