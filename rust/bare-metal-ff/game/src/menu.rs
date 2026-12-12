use alloc::string::String;
use alloc::vec::Vec;

use uefi::proto::console::gop::BltPixel;
use uefi::proto::console::text::{Key, ScanCode};

use crate::canvas::Canvas;
use crate::catalog::CatalogEntry;
use crate::console::Console;
use crate::mouse::{Mouse, PointerPosition};
use crate::sprites::KAPLUS_LOGO;

const POINTER_SHAPE: [&str; 17] = [
    "#",
    "##",
    "#.#",
    "#..#",
    "#...#",
    "#....#",
    "#.....#",
    "#......#",
    "#.......#",
    "#........#",
    "#.....####",
    "#..#..#",
    "#.# #..#",
    "##  #..#",
    "#    #..#",
    "     #..#",
    "      ##",
];

enum MenuChoice {
    Launch,
    Leave,
}

pub struct Menu {
    entries: &'static [CatalogEntry],
    selected_index: usize,
    visible_rows: usize,
    pointer_position: PointerPosition,
    left_margin: i32,
    logo_top: i32,
    logo_magnification: i32,
    description_top: i32,
    description_line_length: usize,
    divider_x: i32,
    list_left: i32,
    list_top: i32,
    row_height: i32,
    footer_top: i32,
    background_color: BltPixel,
    highlight_color: BltPixel,
    title_color: BltPixel,
    text_color: BltPixel,
    muted_color: BltPixel,
}

impl Menu {
    pub fn new(entries: &'static [CatalogEntry]) -> Self {
        Self {
            entries,
            selected_index: 0,
            visible_rows: 10,
            pointer_position: PointerPosition { x: 480.0, y: 300.0 },
            left_margin: 40,
            logo_top: 40,
            logo_magnification: 2,
            description_top: 200,
            description_line_length: 30,
            divider_x: 560,
            list_left: 600,
            list_top: 110,
            row_height: 40,
            footer_top: 560,
            background_color: BltPixel::new(0x08, 0x0c, 0x24),
            highlight_color: BltPixel::new(0xc8, 0x10, 0x20),
            title_color: BltPixel::new(0xff, 0xd8, 0x40),
            text_color: BltPixel::new(0xff, 0xff, 0xff),
            muted_color: BltPixel::new(0x80, 0x90, 0xc0),
        }
    }

    pub fn run(&mut self, console: &mut Console) {
        loop {
            let mut mouse = Mouse::enable(self.pointer_position, console.canvas.width, console.canvas.height);
            let choice = self.choose(console, &mut mouse);
            self.pointer_position = mouse.position;
            drop(mouse);
            match choice {
                MenuChoice::Launch => (self.entries[self.selected_index].launch)(console),
                MenuChoice::Leave => return,
            }
        }
    }

    fn choose(&mut self, console: &mut Console, mouse: &mut Mouse) -> MenuChoice {
        self.show(console, mouse);
        loop {
            let previous_index = self.selected_index;
            for key in console.pressed_keys() {
                match key {
                    Key::Special(ScanCode::ESCAPE) => return MenuChoice::Leave,
                    Key::Special(ScanCode::UP) => self.move_selection(self.entries.len() - 1),
                    Key::Special(ScanCode::DOWN) => self.move_selection(1),
                    Key::Printable(character) if matches!(char::from(character), '\r' | ' ') => {
                        return MenuChoice::Launch;
                    }
                    _ => {}
                }
            }
            let activity = mouse.poll();
            if (activity.moved || activity.clicked)
                && let Some(entry_index) = self.entry_under(mouse.position)
            {
                self.selected_index = entry_index;
                if activity.clicked {
                    return MenuChoice::Launch;
                }
            }
            if activity.moved || self.selected_index != previous_index {
                self.show(console, mouse);
            }
            console.rest();
        }
    }

    fn show(&self, console: &mut Console, mouse: &Mouse) {
        self.render(&mut console.canvas);
        if mouse.is_in_use() {
            self.render_pointer(&mut console.canvas, mouse.position);
        }
        console.present();
    }

    fn first_visible_entry(&self) -> usize {
        (self.selected_index + 1).saturating_sub(self.visible_rows)
    }

    fn entry_under(&self, position: PointerPosition) -> Option<usize> {
        let rows_top = self.list_top - 8;
        if (position.x as i32) < self.list_left - 12 || (position.y as i32) < rows_top {
            return None;
        }
        let row = ((position.y as i32 - rows_top) / self.row_height) as usize;
        let entry_index = self.first_visible_entry() + row;
        (row < self.visible_rows && entry_index < self.entries.len()).then_some(entry_index)
    }

    fn render_pointer(&self, canvas: &mut Canvas, position: PointerPosition) {
        for (row, shape_row) in POINTER_SHAPE.iter().enumerate() {
            for (column, symbol) in shape_row.bytes().enumerate() {
                let color = match symbol {
                    b'#' => BltPixel::new(0, 0, 0),
                    b'.' => self.text_color,
                    _ => continue,
                };
                let left = position.x as i32 + column as i32;
                let top = position.y as i32 + row as i32;
                canvas.fill_rectangle(left, top, 1, 1, color);
            }
        }
    }

    fn move_selection(&mut self, steps_down: usize) {
        self.selected_index = (self.selected_index + steps_down) % self.entries.len();
    }

    fn render(&self, canvas: &mut Canvas) {
        let width = canvas.width as i32;
        let height = canvas.height as i32;
        canvas.fill_rectangle(0, 0, width, height, self.background_color);
        canvas.draw_enlarged(&KAPLUS_LOGO, self.left_margin, self.logo_top, self.logo_magnification);
        canvas.fill_rectangle(self.divider_x, self.logo_top, 2, self.footer_top - self.logo_top * 2, self.muted_color);
        self.render_description(canvas);
        self.render_list(canvas);
        canvas.draw_text(
            "UP/DOWN or mouse select   ENTER or click start   ESC exit",
            self.left_margin,
            self.footer_top,
            2,
            self.muted_color,
        );
    }

    fn render_description(&self, canvas: &mut Canvas) {
        let entry = &self.entries[self.selected_index];
        canvas.draw_text(entry.title, self.left_margin, self.description_top, 3, self.title_color);
        for (line_index, line) in wrap_words(entry.description, self.description_line_length).iter().enumerate() {
            let line_top = self.description_top + 48 + line_index as i32 * 26;
            canvas.draw_text(line, self.left_margin, line_top, 2, self.text_color);
        }
    }

    fn render_list(&self, canvas: &mut Canvas) {
        canvas.draw_text("GAMES", self.list_left, self.logo_top, 4, self.title_color);
        let first_visible = self.first_visible_entry();
        let visible_entries = self.entries.iter().enumerate().skip(first_visible).take(self.visible_rows);
        for (row, (entry_index, entry)) in visible_entries.enumerate() {
            let row_top = self.list_top + row as i32 * self.row_height;
            if entry_index == self.selected_index {
                let highlight_width = canvas.width as i32 - self.list_left - self.left_margin + 12;
                canvas.fill_rectangle(self.list_left - 12, row_top - 8, highlight_width, 32, self.highlight_color);
            }
            canvas.draw_text(entry.title, self.list_left, row_top, 2, self.text_color);
        }
    }
}

pub fn wrap_words(text: &str, line_length: usize) -> Vec<String> {
    let mut lines: Vec<String> = Vec::new();
    for word in text.split_whitespace() {
        match lines.last_mut() {
            Some(line) if line.len() + 1 + word.len() <= line_length => {
                line.push(' ');
                line.push_str(word);
            }
            _ => lines.push(word.into()),
        }
    }
    lines
}
