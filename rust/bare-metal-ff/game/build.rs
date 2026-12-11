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

fn main() {
    let sprite_directory = sprite_directory();
    let output_directory = PathBuf::from(env::var_os("OUT_DIR").unwrap());
    let mut generated = String::new();

    for source in SPRITE_SOURCES {
        let png_path = sprite_directory.join(source.file_name);
        println!("cargo:rerun-if-changed={}", png_path.display());
        let (width, height, bgra) = decode_premultiplied_bgra(&png_path);
        let raw_path = output_directory.join(format!("{}.bgra", source.constant_name.to_lowercase()));
        fs::write(&raw_path, &bgra).unwrap();
        writeln!(
            generated,
            "pub static {}: Image = Image {{ width: {width}, height: {height}, pixels: include_bytes!(r\"{}\") }};",
            source.constant_name,
            raw_path.display()
        )
        .unwrap();
    }

    fs::write(output_directory.join("sprites.rs"), generated).unwrap();
}
