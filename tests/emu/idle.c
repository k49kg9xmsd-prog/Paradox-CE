// SPDX-License-Identifier: GPL-3.0-or-later
// English CE panel, first row selected. No fast-forward of the OS timer.
#include "Machine.h"
#include "core/control.h"
#include "core/lcd.h"
#include "core/mem.h"
#include <stdio.h>
#include <stdlib.h>

static void tap(int key) {
    keyEvent(key, true);
    advance(key == 60 ? 30 : 90);
    keyEvent(key, false);
    advance(350);
}

int main(int argc, char **argv) {
    if (argc != 2 || !boot(argv[1], true) || (lcd.control & 255) != 0x27) return 1;
    const int initial = mem_peek_byte(0xf60024);
    if (initial == 255) return 1;
    for (int i = 0; i < 4; ++i) tap(70);
    tap(71);
    if (mem_peek_byte(0xf60024) != initial + 1) return 1;
    for (int t = 0; t <= 360; t += 30) {
        printf("%3ds timer=%u LCD=%x off=%d brightness=%d\n", t,
               mem_peek_byte(0xd00591), lcd.control, control.off,
               255 - mem_peek_byte(0xf60024));
        fflush(stdout);
        if (control.off || t == 360) break;
        advance(30000);
    }
    if (!control.off) return 1;
    tap(20); // ON
    advance(1800);
    tap(66); // dismiss the OS shortcuts screen if present
    advance(700);
    if (yzHome() != YZ_HOME) return 1;
    const int awake = mem_peek_byte(0xf60024);
    tap(36);
    tap(70);
    tap(60);
    advance(900);
    if ((lcd.control & 255) != 0x27 || mem_peek_byte(0xf60024) != awake) return 1;
    puts("PASS automatic power off, wake, home, panel preserved the live backlight");
    return 0;
}
