use alloc::vec;
use alloc::vec::Vec;

use crate::{Cable, Tile, far_tunnel_mouth, neighbours};

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Voltage {
    Dead,
    Feeder,
    Supplied,
    Overloaded,
}

#[derive(Default)]
pub struct Network {
    pub voltages: Vec<Voltage>,
    pub transformer_loads: Vec<usize>,
    pub transformer_capacities: Vec<usize>,
    pub customers_lit: usize,
    pub customers_total: usize,
}

impl Network {
    pub fn all_customers_lit(&self) -> bool {
        self.customers_lit == self.customers_total
    }

    pub fn analyse(tiles: &[Tile], cables: &[Cable]) -> Self {
        let cell_count = tiles.len();
        let mut voltages = vec![Voltage::Dead; cell_count];

        let substations = cells_where(tiles, |tile| tile == Tile::Substation);
        for cell in flood(tiles, &substations, |cell| cables[cell] == Cable::Intact) {
            voltages[cell] = Voltage::Feeder;
        }

        let live_transformers: Vec<usize> = cells_where(tiles, |tile| matches!(tile, Tile::Transformer { .. }))
            .into_iter()
            .filter(|cell| neighbours(*cell).any(|next| voltages[next] == Voltage::Feeder))
            .collect();

        let customers = cells_where(tiles, |tile| matches!(tile, Tile::Customer(_)));
        let mut transformer_loads = vec![0; cell_count];
        let mut transformer_capacities = vec![0; cell_count];
        let mut grouped = vec![false; cell_count];
        let mut customer_served = vec![false; cell_count];
        let mut customers_lit = 0;

        for &transformer in &live_transformers {
            if grouped[transformer] {
                continue;
            }
            let group = flood(tiles, &[transformer], |cell| {
                voltages[cell] != Voltage::Feeder
                    && (cables[cell] == Cable::Intact || live_transformers.contains(&cell))
            });
            let capacity: usize = group
                .iter()
                .map(|cell| match tiles[*cell] {
                    Tile::Transformer { capacity } => capacity,
                    _ => 0,
                })
                .sum();
            let is_supply_cable = |cell: usize| {
                group.contains(&cell) && tiles[cell].carries_cable() && voltages[cell] != Voltage::Feeder
            };
            let served: Vec<usize> = customers
                .iter()
                .copied()
                .filter(|customer| !customer_served[*customer] && neighbours(*customer).any(is_supply_cable))
                .collect();
            let load: usize = served
                .iter()
                .map(|cell| match tiles[*cell] {
                    Tile::Customer(customer) => customer.load(),
                    _ => 0,
                })
                .sum();
            let supplied = load <= capacity;
            let group_voltage = if supplied { Voltage::Supplied } else { Voltage::Overloaded };

            for &customer in &served {
                customer_served[customer] = true;
                voltages[customer] = group_voltage;
            }
            if supplied {
                customers_lit += served.len();
            }
            for &cell in &group {
                if voltages[cell] != Voltage::Feeder {
                    voltages[cell] = group_voltage;
                }
                if matches!(tiles[cell], Tile::Transformer { .. }) {
                    grouped[cell] = true;
                    transformer_loads[cell] = load;
                    transformer_capacities[cell] = capacity;
                }
            }
        }

        Self {
            voltages,
            transformer_loads,
            transformer_capacities,
            customers_lit,
            customers_total: customers.len(),
        }
    }
}

fn cells_where(tiles: &[Tile], matches_tile: impl Fn(Tile) -> bool) -> Vec<usize> {
    (0..tiles.len()).filter(|cell| matches_tile(tiles[*cell])).collect()
}

fn flood(tiles: &[Tile], starts: &[usize], conducts: impl Fn(usize) -> bool) -> Vec<usize> {
    let mut visited = vec![false; tiles.len()];
    let mut reached = starts.to_vec();
    for &start in starts {
        visited[start] = true;
    }
    let mut next_index = 0;
    while next_index < reached.len() {
        let cell = reached[next_index];
        next_index += 1;
        for candidate in neighbours(cell).chain(far_tunnel_mouth(tiles, cell)) {
            if !visited[candidate] && conducts(candidate) {
                visited[candidate] = true;
                reached.push(candidate);
            }
        }
    }
    reached
}
