use std::env;
use std::fmt::Write as _;
use std::fs::{self, File};
use std::io::BufReader;
use std::path::{Path, PathBuf};

struct SpriteSource {
    constant_name: &'static str,
    file_name: &'static str,
}

const SPRITE_SOURCES: &[SpriteSource] = &[
    SpriteSource { constant_name: "DAMND_STAND_1", file_name: "d1.png" },
    SpriteSource { constant_name: "DAMND_STAND_2", file_name: "d2.png" },
    SpriteSource { constant_name: "DAMND_STAND_3", file_name: "d3.png" },
    SpriteSource { constant_name: "DAMND_WALK_1", file_name: "dw1.png" },
    SpriteSource { constant_name: "DAMND_WALK_2", file_name: "dw2.png" },
    SpriteSource { constant_name: "DAMND_WALK_3", file_name: "dw3.png" },
    SpriteSource { constant_name: "DAMND_PUNCH_1", file_name: "dp1.png" },
    SpriteSource { constant_name: "DAMND_PUNCH_2", file_name: "dp2.png" },
    SpriteSource { constant_name: "DAMND_PUNCH_3", file_name: "dp3.png" },
    SpriteSource { constant_name: "DAMND_PUNCH_4", file_name: "dp4.png" },
    SpriteSource { constant_name: "CODY_WALK_1", file_name: "codyw1.png" },
    SpriteSource { constant_name: "CODY_WALK_2", file_name: "codyw2.png" },
    SpriteSource { constant_name: "CODY_WALK_3", file_name: "codyw3.png" },
    SpriteSource { constant_name: "CODY_WALK_4", file_name: "codyw4.png" },
    SpriteSource { constant_name: "CODY_WALK_5", file_name: "codyw5.png" },
    SpriteSource { constant_name: "HAGGARD_WALK_1", file_name: "haggard1.png" },
    SpriteSource { constant_name: "HAGGARD_WALK_2", file_name: "haggard2.png" },
    SpriteSource { constant_name: "HAGGARD_WALK_3", file_name: "haggard3.png" },
    SpriteSource { constant_name: "HAGGARD_WALK_4", file_name: "haggard4.png" },
    SpriteSource { constant_name: "HAGGARD_WALK_5", file_name: "haggard5.png" },
    SpriteSource { constant_name: "ORIBER_LYING", file_name: "ffOriber.png" },
    SpriteSource { constant_name: "FLOOR", file_name: "floor.png" },
    SpriteSource { constant_name: "DOOR_WALL", file_name: "door-wall.png" },
    SpriteSource { constant_name: "WINDOW_WALL", file_name: "window-wall.png" },
    SpriteSource { constant_name: "BUILDING_END", file_name: "building-end.png" },
    SpriteSource { constant_name: "WRECK", file_name: "wreck.png" },
    SpriteSource { constant_name: "FENCE", file_name: "barbed-wire2.png" },
    SpriteSource { constant_name: "SKYLINE", file_name: "skyline.png" },
];

struct Crop {
    left: usize,
    top: usize,
    width: usize,
    height: usize,
}

struct ScaledSource {
    constant_name: &'static str,
    file_name: &'static str,
    crop: Option<Crop>,
    target_height: usize,
}

const ELECTRICIAN_SOURCES: &[ScaledSource] = &[
    ScaledSource { constant_name: "WORKER_STAND", file_name: "electrician.png", crop: None, target_height: 40 },
    ScaledSource { constant_name: "WORKER_STRIDE", file_name: "electricianWalk.png", crop: None, target_height: 40 },
    ScaledSource { constant_name: "WORKER_CLIMB_LEFT", file_name: "electricianClimp.png", crop: None, target_height: 40 },
    ScaledSource { constant_name: "WORKER_CLIMB_RIGHT", file_name: "electricianClimpR.png", crop: None, target_height: 40 },
    ScaledSource { constant_name: "RAT", file_name: "rat.png", crop: None, target_height: 18 },
    ScaledSource { constant_name: "SPIDER", file_name: "spider.png", crop: None, target_height: 32 },
    ScaledSource { constant_name: "BAT", file_name: "bat.png", crop: None, target_height: 24 },
    ScaledSource {
        constant_name: "HOME_INTERIOR",
        file_name: "livingRoom.png",
        crop: Some(Crop { left: 410, top: 10, width: 94, height: 94 }),
        target_height: 32,
    },
    ScaledSource {
        constant_name: "OFFICE_INTERIOR",
        file_name: "office.png",
        crop: Some(Crop { left: 58, top: 12, width: 88, height: 88 }),
        target_height: 32,
    },
    ScaledSource {
        constant_name: "GYM_INTERIOR",
        file_name: "gym.png",
        crop: Some(Crop { left: 82, top: 10, width: 92, height: 92 }),
        target_height: 32,
    },
];

fn crop_and_shrink(width: usize, height: usize, bgra: &[u8], source: &ScaledSource) -> (u32, u32, Vec<u8>) {
    let full_image = Crop { left: 0, top: 0, width, height };
    let crop = source.crop.as_ref().unwrap_or(&full_image);
    assert!(crop.left + crop.width <= width && crop.top + crop.height <= height, "{}", source.file_name);
    let target_height = source.target_height;
    let target_width = crop.width * target_height / crop.height;
    let mut shrunk = Vec::with_capacity(target_width * target_height * 4);
    for target_row in 0..target_height {
        let rows = target_row * crop.height / target_height..(target_row + 1) * crop.height / target_height;
        for target_column in 0..target_width {
            let columns = target_column * crop.width / target_width..(target_column + 1) * crop.width / target_width;
            let sample_count = rows.len() * columns.len();
            for channel in 0..4 {
                let sum: usize = rows
                    .clone()
                    .flat_map(|row| columns.clone().map(move |column| (row, column)))
                    .map(|(row, column)| bgra[((crop.top + row) * width + crop.left + column) * 4 + channel] as usize)
                    .sum();
                shrunk.push((sum / sample_count) as u8);
            }
        }
    }
    (target_width as u32, target_height as u32, shrunk)
}

fn sprite_directory() -> PathBuf {
    println!("cargo:rerun-if-env-changed=FF_SPRITES");
    match env::var_os("FF_SPRITES") {
        Some(directory) => PathBuf::from(directory),
        None => Path::new(env!("CARGO_MANIFEST_DIR")).join("../../../../ts-playwright/games/fight-final"),
    }
}

fn decode_premultiplied_bgra(path: &Path) -> (u32, u32, Vec<u8>) {
    let file = File::open(path).unwrap_or_else(|error| panic!("cannot open {}: {error}", path.display()));
    let mut decoder = png::Decoder::new(BufReader::new(file));
    decoder.set_transformations(png::Transformations::normalize_to_color8());
    let mut reader = decoder.read_info().expect("png header");
    let mut decoded = vec![0u8; reader.output_buffer_size().expect("png size")];
    let frame = reader.next_frame(&mut decoded).expect("png frame");
    let decoded = &decoded[..frame.buffer_size()];
    let channels = match frame.color_type {
        png::ColorType::Grayscale => 1,
        png::ColorType::GrayscaleAlpha => 2,
        png::ColorType::Rgb => 3,
        png::ColorType::Rgba => 4,
        png::ColorType::Indexed => panic!("{} stayed indexed after expansion", path.display()),
    };
    let mut bgra = Vec::with_capacity((frame.width * frame.height * 4) as usize);
    for pixel in decoded.chunks_exact(channels) {
        let (red, green, blue, alpha) = match channels {
            1 => (pixel[0], pixel[0], pixel[0], 255),
            2 => (pixel[0], pixel[0], pixel[0], pixel[1]),
            3 => (pixel[0], pixel[1], pixel[2], 255),
            _ => (pixel[0], pixel[1], pixel[2], pixel[3]),
        };
        let premultiply = |channel: u8| ((channel as u32 * alpha as u32 + 127) / 255) as u8;
        bgra.extend_from_slice(&[premultiply(blue), premultiply(green), premultiply(red), alpha]);
    }
    (frame.width, frame.height, bgra)
}

fn write_image(output_directory: &Path, generated: &mut String, constant_name: &str, image: (u32, u32, Vec<u8>)) {
    let (width, height, bgra) = image;
    let raw_path = output_directory.join(format!("{}.bgra", constant_name.to_lowercase()));
    fs::write(&raw_path, &bgra).unwrap();
    writeln!(
        generated,
        "pub static {constant_name}: Image = Image {{ width: {width}, height: {height}, pixels: include_bytes!(r\"{}\") }};",
        raw_path.display()
    )
    .unwrap();
}

fn main() {
    let sprite_directory = sprite_directory();
    let output_directory = PathBuf::from(env::var_os("OUT_DIR").unwrap());
    let mut generated = String::new();
    let logo_path = Path::new(env!("CARGO_MANIFEST_DIR")).join("assets/kaplus.png");
    let images = SPRITE_SOURCES
        .iter()
        .map(|source| (source.constant_name, sprite_directory.join(source.file_name)))
        .chain([("KAPLUS_LOGO", logo_path)]);

    for (constant_name, png_path) in images {
        println!("cargo:rerun-if-changed={}", png_path.display());
        write_image(&output_directory, &mut generated, constant_name, decode_premultiplied_bgra(&png_path));
    }

    let electrician_directory = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../../electrician/files");
    for source in ELECTRICIAN_SOURCES {
        let png_path = electrician_directory.join(source.file_name);
        println!("cargo:rerun-if-changed={}", png_path.display());
        let (width, height, bgra) = decode_premultiplied_bgra(&png_path);
        let shrunk = crop_and_shrink(width as usize, height as usize, &bgra, source);
        write_image(&output_directory, &mut generated, source.constant_name, shrunk);
    }

    fs::write(output_directory.join("sprites.rs"), generated).unwrap();
}
