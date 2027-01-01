// SPDX-License-Identifier: GPL-3.0-or-later
// UI regression test. Each invocation boots a fresh, already-enabled copy.
// No snapshot saves, direct guest writes, reset commands or recovery actions.
#include "Machine.h"
#include "core/mem.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define REQUIRE(e) do { if (!(e)) { fprintf(stderr, "FAIL line %d: %s\n", __LINE__, #e); exit(1); } } while (0)
static const char *const names[] = {
    "YDIRECT", "YEXPL", "YOPEN", "YCOLON", "YNEST", "YLOOP",
    "YZCALL", "YZPROBE", "YKEEP"
};
enum { CALLERS=6, PROBE=7, KEEP=8, COUNT=9 };
static char paths[COUNT][24];
static int archive[COUNT];
static YZFile selected;
static unsigned char content[65536];
static int requested, found;

static void visit(const YZFile *f, const uint8_t *data, void *unused) {
    (void)unused;
    if ((f->type != 5 && f->type != 6) || strcmp(f->display,names[requested])) return;
    REQUIRE(!found && f->archive == archive[requested]);
    REQUIRE(f->type == (requested == PROBE ? 6 : 5));
    selected = *f;
    memcpy(content,data,f->size);
    found = 1;
}
static void select_file(int i) {
    requested=i;
    found=0;
    REQUIRE(yzVisit(visit,NULL) && found);
}
static void send_file(int i) {
    const char *p=paths[i];
    REQUIRE(compareGuestFile(p)==TI_ABSENT);
    REQUIRE(transfer(&p,1,archive[i]));
    for(int k=0; k<1800 && !transferState; k++) advance(17);
    REQUIRE(transferState==1);
    disconnectCable();
    advance(1100);
}
static void key(int code) {
    keyEvent(code,true); advance(100);
    keyEvent(code,false); advance(400);
}
static void screen(uint32_t expected) {
    static uint32_t pixels[320*240];
    uint32_t hash=2166136261u;
    renderLCD(pixels);
    // Exclude only the clock, battery and other status bars.
    for(int i=30*320; i<240*320; i++)
        for(int b=0; b<32; b+=8)
            hash=(hash^((pixels[i]>>b)&255u))*16777619u;
    if(hash!=expected) fprintf(stderr,"LCD %08x expected %08x\n",hash,expected);
    REQUIRE(hash==expected);
}
static uint32_t hook(void) {
    return mem_peek_byte(0xd000b6)&2 ? mem_peek_long(0xd025f9) : 0;
}
static void verify(uint32_t initial) {
    REQUIRE(hook()==initial && yzHome()==YZ_HOME);
    for(int i=0;i<COUNT;i++) {
        REQUIRE(compareGuestFile(paths[i])==TI_IDENTICAL);
        select_file(i);
    }
}
int main(int argc, char **argv) {
    REQUIRE(argc==4 && strlen(argv[2])==2 && strspn(argv[2],"RA")==2);
    int repeat=atoi(argv[3]);
    REQUIRE(repeat>0 && repeat<=100);
    REQUIRE(boot(argv[1],true));
    uint32_t initial=hook();
    char os[11];
    REQUIRE(initial && readOS(os) && !strcmp(os,"5.8.1.0012") && yzHome()==YZ_HOME);
    for(int i=0;i<COUNT;i++){
        snprintf(paths[i],sizeof paths[i],"%s.8xp",names[i]);
        archive[i]= i==KEEP ? 0 : argv[2][i==PROBE]=='A';
    }
    send_file(KEEP);
    send_file(PROBE);
    for(int i=0;i<PROBE;i++) send_file(i);
    verify(initial);
    for(int i=0;i<CALLERS;i++) {
        for(int j=0;j<repeat;j++) {
            printf("%s %s #%d ",argv[2],names[i],j+1); fflush(stdout);
            select_file(i);
            // Allow the CE home screen to finish redrawing after CLEAR
            // before the next virtual key sequence.
            advance(275);
            REQUIRE(yzLaunch(&selected,content));
            advance(750);
            for(int n=0;n<(i==5 ? 2 : 1);n++){
                screen(0xcf7daa84u); // YZPROBE is waiting
                key(60);
            }
            screen(0x61d8adadu); // BASIC returned and printed 43, Done
            verify(initial);
            puts("PASS probe,43,hook,9 files");
            key(66);
        }
    }
    return 0;
}
