use alloc::vec::Vec;
use core::ffi::c_void;
use core::ptr::NonNull;
use core::sync::atomic::{AtomicUsize, Ordering};
use core::time::Duration;

use uefi::boot::{self, EventType, ScopedProtocol, TimerTrigger, Tpl};
use uefi::proto::console::gop::{BltOp, BltPixel, BltRegion, GraphicsOutput};
use uefi::proto::console::text::Key;
use uefi::{Event, system};

use crate::canvas::Canvas;

static TIMER_INTERRUPTS: AtomicUsize = AtomicUsize::new(0);

unsafe extern "efiapi" fn count_timer_interrupt(_event: Event, _context: Option<NonNull<c_void>>) {
    TIMER_INTERRUPTS.fetch_add(1, Ordering::Relaxed);
}

pub struct Console {
    pub canvas: Canvas,
    graphics: ScopedProtocol<GraphicsOutput>,
    canvas_left: usize,
    canvas_top: usize,
    timer: Event,
    timer_interrupts_per_second: usize,
}

impl Console {
    pub fn open() -> Self {
        let view_width = 1000;
        let view_height = 600;
        let timer_interrupts_per_second = 100;

        let graphics_handle = boot::get_handle_for_protocol::<GraphicsOutput>().unwrap();
        let mut graphics = boot::open_protocol_exclusive::<GraphicsOutput>(graphics_handle).unwrap();
        select_smallest_mode_fitting(&mut graphics, view_width, view_height);
        let (screen_width, screen_height) = graphics.current_mode_info().resolution();
        let _ = graphics.blt(BltOp::VideoFill {
            color: BltPixel::new(0, 0, 0),
            dest: (0, 0),
            dims: (screen_width, screen_height),
        });
        let canvas = Canvas::new(view_width.min(screen_width), view_height.min(screen_height));

        let timer = unsafe {
            boot::create_event(
                EventType::TIMER | EventType::NOTIFY_SIGNAL,
                Tpl::CALLBACK,
                Some(count_timer_interrupt),
                None,
            )
        }
        .unwrap();
        let timer_period = Duration::from_millis(1000 / timer_interrupts_per_second as u64);
        boot::set_timer(&timer, TimerTrigger::Periodic(timer_period)).unwrap();

        Self {
            canvas_left: (screen_width - canvas.width) / 2,
            canvas_top: (screen_height - canvas.height) / 2,
            canvas,
            graphics,
            timer,
            timer_interrupts_per_second,
        }
    }

    pub fn close(self) {
        let _ = boot::set_timer(&self.timer, TimerTrigger::Cancel);
        let _ = boot::close_event(self.timer);
    }

    pub fn elapsed_ticks(&self, ticks_per_second: usize) -> usize {
        TIMER_INTERRUPTS.load(Ordering::Relaxed) * ticks_per_second / self.timer_interrupts_per_second
    }

    pub fn rest(&self) {
        boot::stall(Duration::from_millis(1));
    }

    pub fn pressed_keys(&self) -> Vec<Key> {
        system::with_stdin(|input| {
            let mut keys = Vec::new();
            while let Ok(Some(key)) = input.read_key() {
                keys.push(key);
            }
            keys
        })
    }

    pub fn present(&mut self) {
        let _ = self.graphics.blt(BltOp::BufferToVideo {
            buffer: &self.canvas.pixels,
            src: BltRegion::Full,
            dest: (self.canvas_left, self.canvas_top),
            dims: (self.canvas.width, self.canvas.height),
        });
    }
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
