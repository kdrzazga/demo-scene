#include "c64.h"

void c64_main(void)
{
    timer_init();
    video_init();
    screen_init();
    basic_run();
}
