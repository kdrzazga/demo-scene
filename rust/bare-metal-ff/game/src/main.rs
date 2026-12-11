#![no_std]
#![no_main]

extern crate alloc;

mod canvas;
mod random;
mod scene;
mod sprites;

use core::ffi::c_void;
use core::ptr::NonNull;
use core::sync::atomic::{AtomicUsize, Ordering};
use core::time::Duration;

use uefi::boot::{self, EventType, ScopedProtocol, TimerTrigger, Tpl};
use uefi::proto::console::gop::{BltOp, BltPixel, BltRegion, GraphicsOutput};
use uefi::proto::console::text::{Key, ScanCode};
use uefi::{Event, Status, entry, system};

use canvas::Canvas;
use scene::Scene;

static TIMER_INTERRUPTS: AtomicUsize = AtomicUsize::new(0);

unsafe extern "efiapi" fn count_timer_interrupt(_event: Event, _context: Option<NonNull<c_void>>) {
    TIMER_INTERRUPTS.fetch_add(1, Ordering::Relaxed);
}

fn select_smallest_mode_fitting(graphics: &mut GraphicsOutput, minimum_width: usize, minimum_height: usize) {
    let fitting_mode = graphics
        .modes()
        .filter(|mode| {
            let (width, height) = mode.info().resolution();
            width >= minimum_width && height >= minimum_height
        })
        .min_by_key(|mode| {
            let (width, height) = mode.info().resolution();
            width * height
        });
    if let Some(mode) = fitting_mode {
        let _ = graphics.set_mode(&mode);
    }
}

fn escape_pressed() -> bool {
    system::with_stdin(|input| {
        let mut escape_seen = false;
        while let Ok(Some(key)) = input.read_key() {
            if key == Key::Special(ScanCode::ESCAPE) {
                escape_seen = true;
            }
        }
        escape_seen
    })
}

fn present(graphics: &mut ScopedProtocol<GraphicsOutput>, canvas: &Canvas, left: usize, top: usize) {
    let _ = graphics.blt(BltOp::BufferToVideo {
        buffer: &canvas.pixels,
        src: BltRegion::Full,
        dest: (left, top),
        dims: (canvas.width, canvas.height),
    });
}

#[entry]
fn main() -> Status {
    uefi::helpers::init().unwrap();

    let mut scene = Scene::new(0x1992_0b0e);
    let timer_period = Duration::from_millis(10);
    let timer_interrupts_per_second = 100;

    let graphics_handle = boot::get_handle_for_protocol::<GraphicsOutput>().unwrap();
    let mut graphics = boot::open_protocol_exclusive::<GraphicsOutput>(graphics_handle).unwrap();
    select_smallest_mode_fitting(&mut graphics, scene.view_width, scene.view_height);
    let (screen_width, screen_height) = graphics.current_mode_info().resolution();
    let _ = graphics.blt(BltOp::VideoFill {
        color: BltPixel::new(0, 0, 0),
        dest: (0, 0),
        dims: (screen_width, screen_height),
    });

    let mut canvas = Canvas::new(scene.view_width.min(screen_width), scene.view_height.min(screen_height));
    let canvas_left = (screen_width - canvas.width) / 2;
    let canvas_top = (screen_height - canvas.height) / 2;

    let timer = unsafe {
        boot::create_event(EventType::TIMER | EventType::NOTIFY_SIGNAL, Tpl::CALLBACK, Some(count_timer_interrupt), None)
    }
    .unwrap();
    boot::set_timer(&timer, TimerTrigger::Periodic(timer_period)).unwrap();

    let mut simulated_ticks = 0;
    while !escape_pressed() {
        let due_ticks = TIMER_INTERRUPTS.load(Ordering::Relaxed) * scene.ticks_per_second / timer_interrupts_per_second;
        if simulated_ticks == due_ticks {
            boot::stall(Duration::from_millis(1));
            continue;
        }
        while simulated_ticks < due_ticks {
            scene.update();
            simulated_ticks += 1;
        }
        scene.render(&mut canvas);
        present(&mut graphics, &canvas, canvas_left, canvas_top);
    }

    let _ = boot::set_timer(&timer, TimerTrigger::Cancel);
    let _ = boot::close_event(timer);
    Status::SUCCESS
}
