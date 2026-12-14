use alloc::collections::BinaryHeap;
use alloc::vec;
use alloc::vec::Vec;
use core::cmp::Reverse;

use crate::Point;

pub const TILE_SIZE: f32 = 32.0;
pub const UNREACHABLE: u32 = u32::MAX;

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Terrain {
    Ground,
    Water,
    Rock,
    Tree,
    Plateau,
    Ramp,
    HutWall,
}

impl Terrain {
    pub fn walkable(self) -> bool {
        matches!(self, Terrain::Ground | Terrain::Water | Terrain::Plateau | Terrain::Ramp)
    }
}

pub struct TerrainMap {
    pub columns: usize,
    pub rows: usize,
    pub tiles: Vec<Terrain>,
}

impl TerrainMap {
    pub fn parse(map: &[&str]) -> Self {
        let terrain_of = |symbol: u8| match symbol {
            b'~' => Terrain::Water,
            b'#' => Terrain::Rock,
            b'T' => Terrain::Tree,
            b'^' | b'R' => Terrain::Plateau,
            b'/' => Terrain::Ramp,
            b'H' | b'K' | b'h' => Terrain::HutWall,
            _ => Terrain::Ground,
        };
        Self {
            columns: map[0].len(),
            rows: map.len(),
            tiles: map.iter().flat_map(|row| row.bytes().map(terrain_of)).collect(),
        }
    }

    pub fn tile_index(&self, column: usize, row: usize) -> usize {
        row * self.columns + column
    }

    pub fn tile_center(&self, tile: usize) -> Point {
        let column = (tile % self.columns) as f32;
        let row = (tile / self.columns) as f32;
        Point::new((column + 0.5) * TILE_SIZE, (row + 0.5) * TILE_SIZE)
    }

    pub fn tile_at(&self, position: Point) -> usize {
        let column = (position.x / TILE_SIZE).clamp(0.0, self.columns as f32 - 1.0) as usize;
        let row = (position.y / TILE_SIZE).clamp(0.0, self.rows as f32 - 1.0) as usize;
        self.tile_index(column, row)
    }

    pub fn terrain_at(&self, position: Point) -> Terrain {
        self.tiles[self.tile_at(position)]
    }

    pub fn is_high(&self, position: Point) -> bool {
        matches!(self.terrain_at(position), Terrain::Plateau | Terrain::Ramp)
    }

    fn joins(&self, from: usize, to: usize) -> bool {
        let (from, to) = (self.tiles[from], self.tiles[to]);
        let either_is_ramp = from == Terrain::Ramp || to == Terrain::Ramp;
        let same_height = (from == Terrain::Plateau) == (to == Terrain::Plateau);
        from.walkable() && to.walkable() && (either_is_ramp || same_height)
    }

    pub fn can_step(&self, from: usize, to: usize) -> bool {
        if from == to {
            return true;
        }
        let (from_column, from_row) = (from % self.columns, from / self.columns);
        let (to_column, to_row) = (to % self.columns, to / self.columns);
        if from_column.abs_diff(to_column) > 1 || from_row.abs_diff(to_row) > 1 || !self.joins(from, to) {
            return false;
        }
        if from_column == to_column || from_row == to_row {
            return true;
        }
        [self.tile_index(to_column, from_row), self.tile_index(from_column, to_row)]
            .into_iter()
            .all(|corner| self.joins(from, corner) && self.joins(corner, to))
    }

    pub fn exits(&self, tile: usize) -> impl Iterator<Item = usize> + '_ {
        let column = tile % self.columns;
        let row = tile / self.columns;
        (row.saturating_sub(1)..=(row + 1).min(self.rows - 1))
            .flat_map(move |next_row| {
                (column.saturating_sub(1)..=(column + 1).min(self.columns - 1))
                    .map(move |next_column| self.tile_index(next_column, next_row))
            })
            .filter(move |next| *next != tile && self.can_step(tile, *next))
    }

    pub fn distances_from(&self, origin: usize) -> Vec<u32> {
        let mut distances = vec![UNREACHABLE; self.tiles.len()];
        if !self.tiles[origin].walkable() {
            return distances;
        }
        let mut pending = BinaryHeap::from([Reverse((0, origin))]);
        distances[origin] = 0;
        while let Some(Reverse((distance, tile))) = pending.pop() {
            if distance > distances[tile] {
                continue;
            }
            for next in self.exits(tile) {
                let diagonal = tile % self.columns != next % self.columns && tile / self.columns != next / self.columns;
                let length = if diagonal { 14 } else { 10 };
                let wading = self.tiles[tile] == Terrain::Water || self.tiles[next] == Terrain::Water;
                let next_distance = distance + if wading { length * 2 } else { length };
                if next_distance < distances[next] {
                    distances[next] = next_distance;
                    pending.push(Reverse((next_distance, next)));
                }
            }
        }
        distances
    }

    pub fn step(&self, position: Point, movement: Point) -> Point {
        let from = self.tile_at(position);
        [movement, Point::new(movement.x, 0.0), Point::new(0.0, movement.y)]
            .into_iter()
            .map(|attempt| position + attempt)
            .find(|destination| self.can_step(from, self.tile_at(*destination)))
            .unwrap_or(position)
    }

    pub fn follow(&self, position: Point, destination: Point, distances: &[u32], speed: f32) -> Point {
        let tile = self.tile_at(position);
        let waypoint = if distances[tile] == 0 {
            destination
        } else {
            match self.exits(tile).min_by_key(|exit| distances[*exit]) {
                Some(exit) if distances[exit] < distances[tile] => self.tile_center(exit),
                _ => return position,
            }
        };
        let towards = waypoint - position;
        self.step(position, if towards.length() <= speed { towards } else { towards.scaled_to(speed) })
    }

    pub fn stops_shot(&self, position: Point, fired_from_high: bool) -> bool {
        match self.terrain_at(position) {
            Terrain::HutWall | Terrain::Rock => true,
            Terrain::Tree | Terrain::Plateau => !fired_from_high,
            _ => false,
        }
    }

    pub fn clear_shot(&self, from: Point, to: Point) -> bool {
        let fired_from_high = self.is_high(from);
        let path = to - from;
        let samples = (path.length() / 8.0) as usize + 1;
        (1..=samples).all(|sample| !self.stops_shot(from + path * (sample as f32 / samples as f32), fired_from_high))
    }
}
