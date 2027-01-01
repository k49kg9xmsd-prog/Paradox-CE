// SPDX-License-Identifier: GPL-3.0-or-later
#include "Machine.h"
#include "core/lcd.h"
#include "core/mem.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define CHECK(e)                                                                                   \
    do {                                                                                           \
        if (!(e)) {                                                                                \
            fprintf(stderr, "check failed, line %d: %s\n", __LINE__, #e);                          \
            exit(1);                                                                               \
        }                                                                                          \
    } while (0)
// All fixtures in this suite have single, extended TI entries.
typedef struct {
    uint8_t entry[15];
    bool archive, found;
} Expected;

static void checkEntry(const YZFile *f, const uint8_t *data, void *ctx) {
    Expected *expected = ctx;
    const uint8_t *header = expected->entry;
    if ((f->type == 21) != (header[4] == 21) || memcmp(f->name, header + 5, 8)) return;
    CHECK(!expected->found && f->type == header[4] && f->archive == expected->archive);
    expected->found = true;
    (void)data;
}

static void verify(const char *path, int archive) {
    CHECK(compareGuestFile(path) == TI_IDENTICAL);
    FILE *in = fopen(path, "rb");
    Expected expected = {.archive = archive};
    CHECK(in && !fseek(in, 55, SEEK_SET));
    CHECK(fread(expected.entry, 1, sizeof expected.entry, in) == sizeof expected.entry);
    CHECK(!fclose(in) && yzVisit(checkEntry, &expected) && expected.found);
}

// Use palette indices so the animated background cannot change the comparison.
static void panel(const char *path) {
    FILE *out = fopen(path, "wb");
    CHECK(out && (lcd.upbase == 0xd40000 || lcd.upbase == 0xd52c00));
    for (int i = 0; i < 320 * 240; ++i)
        CHECK(fputc(mem_peek_byte(lcd.upbase + i), out) != EOF);
    CHECK(fputc(255 - mem_peek_byte(0xf60024), out) != EOF);
    CHECK(!fclose(out));
}

static YZFile prg;
static uint8_t bytes[65536];
static void inspect(const YZFile *f, const uint8_t *data, void *name) {
    if (name && (f->type == 5 || f->type == 6) && !strcmp(f->display, name)) {
        prg = *f;
        memcpy(bytes, data, f->size);
    }
    if (!name && f->type == 21 &&
        (!strcmp(f->display, "YUZUCFGA") || !strcmp(f->display, "YUZUCFGB"))) {
        printf("%s:%c:", f->display, f->archive ? 'A' : 'R');
        for (int i = 0; i < f->size && i < 14; i++)
            printf("%02x", data[i]);
        putchar(' ');
    }
}
static void send(const char *path, int archive) {
    CHECK(compareGuestFile(path) == TI_ABSENT && transfer(&path, 1, archive));
    for (int i = 0; !transferState && i < 1800; i++)
        advance(17);
    CHECK(transferState == 1);
    disconnectCable();
    advance(1100);
    verify(path, archive);
}
static void capture(const char *path) {
    static uint32_t pixels[320 * 240];
    renderLCD(pixels);
    FILE *f = fopen(path, "wb");
    CHECK(f && fwrite(pixels, sizeof pixels, 1, f) == 1 && !fclose(f));
}
static void tap(int key) {
    keyEvent(key, 1);
    advance(key == 60 ? 30 : 90);
    keyEvent(key, 0);
    advance(350);
}

// The English lab guest has only visible programs with plain ASCII names.
typedef struct {
    const char *name;
    unsigned preceding;
    bool found;
} Selection;

static void rankProgram(const YZFile *f, const uint8_t *data, void *ctx) {
    (void)data;
    if (f->type != 5 && f->type != 6) return;
    Selection *s = ctx;
    int order = strcmp(f->display, s->name);
    if (order < 0) s->preceding++;
    if (!order) s->found = true;
}

static void selectProgram(const char *name) {
    Selection s = {.name = name};
    size_t len = strlen(name);
    CHECK(len && len <= 8 && yzHome() == YZ_HOME);
    CHECK(yzVisit(rankProgram, &s) && s.found);
    tap(46); // PRGM
    for (unsigned i = 0; i < s.preceding; i++) tap(70); // Down
    tap(60);
    // Require exactly prgmNAME before the caller can press ENTER.
    unsigned start = mem_peek_long(0xd02437);
    CHECK(mem_peek_long(0xd0243a) == start + 1 + len);
    CHECK(mem_peek_long(0xd0243d) == mem_peek_long(0xd02440));
    CHECK(mem_peek_byte(start) == 0x5f);
    for (size_t i = 0; i < len; i++)
        CHECK(mem_peek_byte(start + 1 + i) == (uint8_t)name[i]);
}

int main(int argc, char **argv) {
    CHECK(argc >= 2 && boot(argv[1], true));
    uint8_t *before = NULL;
    size_t length = 0;
    for (int i = 2; i < argc; i++) {
        const char *p = argv[i] + 1;
        switch (argv[i][0]) {
        case ':':
            // Keep the entire Flash comparison private to the emulator process.
            if (!strcmp(p, "baseline")) {
                CHECK(!before && mem.flash.size);
                length = mem.flash.size;
                before = malloc(length);
                CHECK(before);
                memcpy(before, mem.flash.block, length);
            } else {
                CHECK(!strcmp(p, "unchanged") && before && length == mem.flash.size);
                CHECK(!memcmp(before, mem.flash.block, length));
                free(before);
                before = NULL;
            }
            break;
        case 'h': { // TI-OS 5.8.1 parser and catalog hook flags.
            CHECK(!strcmp(p, "0") || !strcmp(p, "1"));
            bool enabled = *p == '1';
            CHECK(!!(mem_peek_byte(0xd000b6) & 2) == enabled);
            CHECK(!!(mem_peek_byte(0xd000b4) & 64) == enabled);
            break;
        }
        case '?':
            printf("%s home=%d ", p, yzHome());
            CHECK(yzVisit(inspect, NULL));
            puts("");
            break;
        case 'k': { // One 100 ms pulse without an implicit release delay.
            CHECK(*p && strspn(p, "0123456789") == strlen(p));
            int k = atoi(p);
            CHECK(k >= 0 && k / 10 < 8 && k % 10 < 8);
            keyEvent(k, true);
            advance(100);
            keyEvent(k, false);
            break;
        }
        case '+':
            advance(atoi(p));
            break;
        case '%': {
            // The Memory menu has just refreshed TI-OS tempFreeArc.
            FILE *out = fopen(p, "w");
            CHECK(out && fprintf(out, "%u\n", (unsigned)mem_peek_long(0xd02655)) > 0);
            CHECK(!fclose(out));
            break;
        }
        case '^':
            panel(p);
            break;
        case '@':
            capture(p);
            break;
        case 'a':
        case 'r':
            send(p, argv[i][0] == 'a');
            break;
        case 'R':
        case 'A':
            verify(p, argv[i][0] == 'A');
            break;
        case '!':
            CHECK(compareGuestFile(p) == TI_IDENTICAL);
            break;
        case '-':
            prg.size = 0;
            CHECK(yzVisit(inspect, (void *)p) && !prg.size);
            break;
        case '>':
            selectProgram(p);
            break;
        case '*':
            prg.size = 0;
            CHECK(yzVisit(inspect, (void *)p) && prg.size && yzLaunch(&prg, bytes));
            break;
        default: {
            CHECK(strspn(argv[i], "0123456789") == strlen(argv[i]));
            int k = atoi(argv[i]);
            tap(k);
        }
        }
    }
    CHECK(!before);
}
