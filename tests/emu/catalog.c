// SPDX-License-Identifier: GPL-3.0-or-later
// English home snapshot, empty input. Never save the modified state.
#include "Machine.h"
#include <stdio.h>
#include <stdlib.h>

enum { SECOND = 15, ZERO = 30, DOWN = 70, UP = 73, ENTER = 60, PLUS = 61, ESC = 10 };
static uint32_t pixels[320 * 240];

static void press(int key) {
    keyEvent(key, true);
    advance(90);
    keyEvent(key, false);
    advance(350);
}

static uint32_t screenHash(void) {
    renderLCD(pixels);
    // Exclude the status strip. Keep input text and menu selection.
    uint32_t hash = 2166136261u;
    for (int y = 30; y < 240; ++y) {
        for (int x = 0; x < 320; ++x) {
            uint32_t color = pixels[y * 320 + x];
            for (int shift = 0; shift < 24; shift += 8)
                hash = (hash ^ ((color >> shift) & 255u)) * 16777619u;
        }
    }
    return hash;
}

static void capture(const char *name) {
    printf("%s %08x\n", name, screenHash());
}

typedef struct {
    uint32_t clear, drawn;
    int x;
} Cursor;

// English CE HELP pages. The two complete cursor phases serve as
// independent baselines. A partial refresh must stay in the cursor cell.
static const Cursor pages[] = {
    {0x835d1bb0, 0xf8bfdb64, 98},  // Archive
    {0xd9acfa7b, 0x10f4e1e3, 50},  // Asm(
    {0xa8e4ee11, 0x3084d45d, 98},  // AsmComp(
    {0x7ea7bee9, 0x24da6ae9, 134}, // Asm84CEPrgm
    {0x96d9fb85, 0x6790f8ed, 98},  // augment(
};

static int failures;
static void captureHelp(const char *name, int index) {
    const Cursor page = pages[index];
    static uint32_t initial[320 * 240];
    unsigned mask = 0;
    uint32_t first = 0, observedClear = 0, observedDrawn = 0;
    int invalid = 0;
    for (int n = 0; n < 15; ++n) {
        if (n) advance(75);
        uint32_t hash = screenHash();
        if (!n) {
            first = hash;
            for (int i = 30 * 320; i < 240 * 320; ++i) initial[i] = pixels[i];
        }
        if (hash == page.clear) {
            observedClear = hash;
            mask |= 1;
        }
        if (hash == page.drawn) {
            observedDrawn = hash;
            mask |= 2;
        }
        for (int i = 30 * 320; i < 240 * 320; ++i) {
            if (initial[i] == pixels[i]) continue;
            int x = i % 320, y = i / 320;
            if (x < page.x || x >= page.x + 10 || y < 59 || y >= 73)
                invalid = 1;
        }
    }
    fprintf(stderr, "%s index=%d first=%08x clear=%08x drawn=%08x outside=%d\n",
            name, index, first, observedClear, observedDrawn, invalid);
    if (mask != 3 || invalid) ++failures;
    printf("%s %08x\n", name, mask == 3 && !invalid ? observedClear : first);
}

int main(int argc, char **argv) {
    if (argc != 3 || !boot(argv[1], true)) return 2;
    int row = atoi(argv[2]);
    if (row < 0 || row > 4 || yzHome() != YZ_HOME) return 2;
    advance(500);
    press(SECOND);
    press(ZERO);
    if (row == 4) {
        capture("catalog-first");
        press(UP);
        capture("catalog-last");
        press(DOWN);
        capture("catalog-wrap");
        return failures != 0;
    }
    for (int i = 0; i < 6 + row; ++i) press(DOWN);
    capture("highlight");
    press(PLUS);
    captureHelp("help", row + 1);
    if (row < 3) {
        press(ENTER);
        capture("paste");
        return failures != 0;
    }
    for (int i = 0; i < 4; ++i) {
        press(UP);
        captureHelp("previous", 3 - i);
    }
    for (int i = 0; i < 4; ++i) {
        press(DOWN);
        captureHelp("next", i + 1);
    }
    press(ESC);
    capture("cancel");
    return failures != 0;
}
