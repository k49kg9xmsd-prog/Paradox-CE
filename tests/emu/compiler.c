// SPDX-License-Identifier: GPL-3.0-or-later
// Exercise the existing PXHEX and PXCMP examples on a disposable snapshot.
#include "Machine.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define CHECK(x) do { if (!(x)) { fprintf(stderr, "Failed at line %d: %s\n", __LINE__, #x); exit(1); } } while (0)
static uint8_t record[65536], expected[65536];
static YZFile file;
static int found;

static void match(const YZFile *f, const uint8_t *data, void *name) {
    if ((f->type != 5 && f->type != 6) || strcmp(f->display, name)) return;
    CHECK(!found);
    file = *f;
    memcpy(record, data, file.size);
    found = 1;
}
static int selectProgram(const char *name) {
    found = 0;
    CHECK(yzVisit(match, (void *)name));
    return found;
}
static void sendExample(const char *path, int archived) {
    CHECK(compareGuestFile(path) == TI_ABSENT);
    CHECK(transfer(&path, 1, archived));
    for (int i = 0; i < 1800 && !transferState; ++i) advance(17);
    CHECK(transferState == 1);
    disconnectCable();
    advance(1100);
    CHECK(compareGuestFile(path) == TI_IDENTICAL);
}
static int digit(uint8_t c) {
    if (c >= '0' && c <= '9') return c - '0';
    CHECK(c >= 'A' && c <= 'F');
    return c - 'A' + 10;
}
static unsigned decodeText(void) {
    CHECK(file.size >= 4 && record[2] == 0xef && record[3] == 0x7a);
    int high = -1;
    unsigned out = 0;
    for (unsigned i = 4; i < file.size; ++i) {
        if (record[i] == 0x3f || record[i] == 0x29) continue;
        if (high < 0) high = digit(record[i]);
        else {
            expected[out++] = (high << 4) | digit(record[i]);
            high = -1;
        }
    }
    CHECK(high == -1 && out > 0);
    return out;
}
int main(int argc, char **argv) {
    CHECK(argc == 3 && boot(argv[1], true) && yzHome() == YZ_HOME);
    CHECK(!selectProgram("PXSHOW"));
    sendExample("PXHEX.8xp", argv[2][0] == 'A');
    sendExample("PXCMP.8xp", argv[2][1] == 'A');
    CHECK(selectProgram("PXHEX") && file.type == 5 && file.archive == (argv[2][0] == 'A'));
    unsigned bytes = decodeText();
    CHECK(selectProgram("PXCMP") && file.type == 5 && file.archive == (argv[2][1] == 'A'));
    CHECK(yzLaunch(&file, record));
    advance(900);
    CHECK(yzHome() == YZ_HOME && selectProgram("PXSHOW"));
    CHECK(file.type == 6 && !file.archive && file.size == bytes + 4);
    CHECK(record[2] == 0xef && record[3] == 0x7b);
    CHECK(!memcmp(expected, record + 4, bytes));
    CHECK(compareGuestFile("PXHEX.8xp") == TI_IDENTICAL);
    CHECK(compareGuestFile("PXCMP.8xp") == TI_IDENTICAL);
    CHECK(selectProgram("PXHEX") && file.type == 5 && file.archive == (argv[2][0] == 'A'));
    CHECK(selectProgram("PXCMP") && file.type == 5 && file.archive == (argv[2][1] == 'A'));
    printf("%s PASS %u compiled bytes, source and caller intact\n", argv[2], bytes);
}
