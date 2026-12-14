use alloc::vec;
use alloc::vec::Vec;
use uefi::proto::console::gop::BltPixel;

use font8x8::legacy::BASIC_LEGACY;

use crate::sprites::Image;

pub struct Canvas {
    pub width: usize,
    pub height: usize,
    pub pixels: Vec<BltPixel>,
}

impl Canvas {
    pub fn new(width: usize, height: usize) -> Self {
        Self { width, height, pixels: vec![BltPixel::new(0, 0, 0); width * height] }
    }

    pub fn fill_rectangle(&mut self, left: i32, top: i32, width: i32, height: i32, color: BltPixel) {
        let first_column = left.max(0) as usize;
        let last_column = (left + width).clamp(0, self.width as i32) as usize;
        let first_row = top.max(0) as usize;
        let last_row = (top + height).clamp(0, self.height as i32) as usize;
        if first_column >= last_column {
            return;
        }
        for row in first_row..last_row {
            let row_start = row * self.width;
            self.pixels[row_start + first_column..row_start + last_column].fill(color);
        }
    }

    pub fn draw_centered(&mut self, image: &Image, center_x: i32, center_y: i32, mirrored: bool) {
        let left = center_x - image.width as i32 / 2;
        let top = center_y - image.height as i32 / 2;
        self.draw(image, left, top, mirrored);
    }

    pub fn draw(&mut self, image: &Image, left: i32, top: i32, mirrored: bool) {
        let first_column = (-left).max(0) as usize;
        let last_column = (self.width as i32 - left).clamp(0, image.width as i32) as usize;
        let first_row = (-top).max(0) as usize;
        let last_row = (self.height as i32 - top).clamp(0, image.height as i32) as usize;
        if first_column >= last_column || first_row >= last_row {
            return;
        }

        for image_row in first_row..last_row {
            let canvas_row_start = (top + image_row as i32) as usize * self.width;
            let image_row_start = image_row * image.width;
            for image_column in first_column..last_column {
                let source_column = if mirrored { image.width - 1 - image_column } else { image_column };
                let source_offset = (image_row_start + source_column) * 4;
                let alpha = image.pixels[source_offset + 3];
                if alpha == 0 {
                    continue;
                }
                let destination = &mut self.pixels[canvas_row_start + (left + image_column as i32) as usize];
                let source_blue = image.pixels[source_offset];
                let source_green = image.pixels[source_offset + 1];
                let source_red = image.pixels[source_offset + 2];
                if alpha == 255 {
                    *destination = BltPixel::new(source_red, source_green, source_blue);
                } else {
                    let remaining = 255 - alpha as u32;
                    *destination = BltPixel::new(
                        source_red.saturating_add(scale(destination.red, remaining)),
                        source_green.saturating_add(scale(destination.green, remaining)),
                        source_blue.saturating_add(scale(destination.blue, remaining)),
                    );
                }
            }
        }
    }
}

impl Canvas {
    pub fn draw_enlarged(&mut self, image: &Image, left: i32, top: i32, magnification: i32) {
        for (index, pixel) in image.pixels.chunks_exact(4).enumerate() {
            if pixel[3] == 0 {
                continue;
            }
            let column = (index % image.width) as i32;
            let row = (index / image.width) as i32;
            self.fill_rectangle(
                left + column * magnification,
                top + row * magnification,
                magnification,
                magnification,
                BltPixel::new(pixel[2], pixel[1], pixel[0]),
            );
        }
    }

    pub fn draw_text(&mut self, text: &str, left: i32, top: i32, magnification: i32, color: BltPixel) {
        for (position, character) in text.chars().enumerate() {
            let glyph = BASIC_LEGACY.get(character as usize).unwrap_or(&BASIC_LEGACY['?' as usize]);
            let glyph_left = left + position as i32 * 8 * magnification;
            for (row, bits) in glyph.iter().enumerate() {
                for column in (0..8).filter(|column| bits & (1 << column) != 0) {
                    self.fill_rectangle(
                        glyph_left + column * magnification,
                        top + row as i32 * magnification,
                        magnification,
                        magnification,
                        color,
                    );
                }
            }
        }
    }
}

fn scale(channel: u8, factor: u32) -> u8 {
    let product = channel as u32 * factor + 128;
    ((product + (product >> 8)) >> 8) as u8
}
