// SPDX-License-Identifier: GPL-3.0-or-later
// Use a disposable settings snapshot with the top row selected.
// Read the displayed indexed page every simulated millisecond.
#include "Machine.h"
#include "core/lcd.h"
#include "core/mem.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { DOWN = 70, UP = 73, HIGHLIGHT = 248, TAPS = 28 };
static int selection(void) {
    int selected = -1;
    for (int i = 0; i < 8; ++i) {
        unsigned addr = lcd.upbase + (48 + 22 * i) * 320 + 180;
        if (mem_peek_byte(addr) == HIGHLIGHT) {
            if (selected != -1) return -1;
            selected = i;
        }
    }
    return selected;
}

int main(int argc, char **argv) {
    if (argc != 6) return 2;
    int period = atoi(argv[2]), hold = atoi(argv[3]), phase = atoi(argv[4]);
    int alternate = !strcmp(argv[5], "alternate");
    int single = !strcmp(argv[5], "hold");
    int count = single ? 1 : TAPS;
    if ((!single && !alternate && strcmp(argv[5], "down")) ||
        period < 2 || period > 5000 || hold <= 0 || hold >= period ||
        phase < 0 || phase > 1000 || !boot(argv[1], true)) return 2;
    advance(500 + phase);
    if (selection() != 0) {
        fprintf(stderr, "Expected the first row to be selected.\n");
        return 2;
    }
    int previous = 0, changes = 0, errors = 0, key = DOWN, elapsed[TAPS];
    for (int ms = 0; ms < count * period + 600; ++ms) {
        if (ms < count * period && ms % period == 0) {
            key = alternate && (ms / period) % 2 ? UP : DOWN;
            keyEvent(key, true);
        }
        if (ms < count * period && ms % period == hold) keyEvent(key, false);
        advance(1);
        int current = selection();
        if (current < 0) { ++errors; continue; }
        if (current == previous) continue;
        if (current != (previous + (key == DOWN ? 1 : 7)) % 8) ++errors;
        if (changes < TAPS) elapsed[changes] = ms + 1 - changes * period;
        ++changes;
        previous = current;
    }
    printf("%s %d %d %d %d %d %d", argv[5], period, hold, phase,
           changes, previous + 1, errors);
    // Do not report latency unless every transition can be paired to a tap.
    if (!single && !errors && changes == count) {
        for (int i = 0; i < count; ++i)
            if (elapsed[i] <= 0 || elapsed[i] > period) ++errors;
        if (!errors) for (int i = 0; i < count; ++i) printf(" %d", elapsed[i]);
    }
    puts("");
    return errors || (single ? changes != 7 : changes != count);
}
