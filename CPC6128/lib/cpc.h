/* Stronkie Soft CPC6128 toolkit - C side. See docs/LIBRARY.md */
#ifndef CPC_H
#define CPC_H
typedef unsigned char u8; typedef signed char s8; typedef unsigned int u16; typedef int s16; typedef unsigned long u32; typedef long s32;
#define A0 __sdcccall(0)
/* --- crt0.s --- */
extern volatile u8 intn;                 /* interrupt number in this frame: 0 = vsync, 4 = the beam is at line 138 */
extern volatile u16 frame; extern volatile u8 keymap[10];
extern u8 bmode[5], bpal[85], bpens, bsplit, bdelay, kbd_on, mus_on, music_vol, ink, paper, font8[768];
extern const u8 pen0tab[16];
extern u16 seed;
void vsync(void); void wait300(void); void setcrtc_r7(u8 r) A0;
void blit(u8 xb,u8 y,u8 wb,u8 h,const void*p) A0;      /* x,w in bytes; y,h in lines */
void blitm(u8 xb,u8 y,u8 wb,u8 h,const void*p) A0;     /* mode 0, pen 0 see-through */
void grab(u8 xb,u8 y,u8 wb,u8 h,void*p) A0;
void fillb(u8 xb,u8 y,u8 wb,u8 h,u8 v) A0;
/* flicker-free sprites: clean copy of the screen in bank bgbank (set it to 4-6), see docs/LIBRARY.md */
extern u8 bgbank; void sprbg(u8 xb,u8 y,u8 wb,u8 h,const void*p) A0; void clean(u8 xb,u8 y,u8 wb,u8 h) A0;
void tobg(u8 xb,u8 y,u8 wb,u8 h) A0; void blitbg(u8 xb,u8 y,u8 wb,u8 h,const void*p) A0;
extern u8 sprm; /* 1: sprbg()/sput() data = pairs mask, byte (mode 1 sprites) */
struct sp{ u8 x,y,w,h,on; }; void sput(struct sp*s,u8 xb,u8 y,const void*p); void soff(struct sp*s);  /* set w,h first; on = 0 */
void tile(u8 col,u8 row,const u8*t) A0;                /* 16 bytes, col 0-39 row 0-24 */
void tilemap8(const u8*map,const u8*tiles,u8 col,u8 row,u8 w,u8 h) A0;
void putg1(u8 col,u8 row,const u8*g) A0; void putg0(u8 col,u8 row,const u8*g) A0;
#define bbuf ((u8*)0x9E00)              /* 512 bytes, always visible: use it as target for bankcopy() */
void bank(u8 b) A0; void bankcopy(u8 b,const void*src,void*dst,u16 n) A0;
void unzx0(const void*src,void*dst) A0; void unzx0bank(u8 b,const void*src,void*dst) A0;
u8 rnd(void);
void mus_play(const void*song) A0; void mus_stop(void); void sfx_(const u8*p) A0;
void fw_on(void); void fw_off(void); u8 fload_(void) A0; u8 fsave_(void) A0;
void chain_(void); extern char fio_name[16]; extern u8 fio_len; extern void*fio_addr; extern u16 fio_size;
/* --- util.c --- */
#define J_UP 1
#define J_DOWN 2
#define J_LEFT 4
#define J_RIGHT 8
#define J_FIRE 16
#define J_FIRE2 32
#define K_RET 13
#define K_ESC 27
#define K_DEL 8
#define K_F(n) (200+(n))                  /* function keys f0-f9 */
extern u8 joy, hit, key, dev, tmode;   /* held, new (with repeat), new key as ASCII, dev mode, text mode */
#define KEYDOWN(n) (keymap[(n)>>3]&(1<<((n)&7)))
#define KN_COPY 9
#define KN_CTRL 23
#define KN_SHIFT 21
void in(void);                         /* wait a frame + read keys */
void waitf(u8 frames); u8 waitkey(void); void nokeys(void);
u8 wait_or_key(u16 frames);
void ch(u8 x,u8 y,char c); void txt(u8 x,u8 y,const char*s); void ctr(u8 y,const char*s);
void txtw(u8 x,u8 y,u8 w,const char*s);                 /* pad with spaces to width w */
void num(u8 x,u8 y,u16 v,u8 w); void num0(u8 x,u8 y,u16 v,u8 w); void lnum(u8 x,u8 y,s32 v,u8 w);
char*ntoa_(s32 v);
void cls(void); void fill(u8 x,u8 y,u8 w,u8 h,u8 pen);  /* cells */
void frm(u8 x,u8 y,u8 w,u8 h,u8 pen,u8 back);           /* framed box, cells */
void setpal(u8 band,const u8*inks);                     /* band 0-4, 255 = all; inks = firmware numbers + border */
void mode(u8 m);                                        /* all bands same mode, clears */
void black(void); void fadein(const u8*inks); void fadeout(void);
u8 rn(u8 n);                                            /* 0..n-1 */
u8 save(const char*name,void*p,u16 n); u8 load(const char*name,void*p);
void chain(const char*name);                            /* load + start another program part; 128 bytes at PASS stay */
#define PASS ((void*)0xA180)
u8 penb(u8 pen);                                        /* solid byte in the current text mode */
void music_key(void); void devkey(void);                /* M and CTRL+COPY+D: called by in() */
extern u8 typing;                                       /* 1 = M / D are letters, not switches */
void setpal4(u8 band,const u8*inks5);                   /* mode 1 colours for one band of a split screen */
void split(u8 m0,u8 m1,u8 m2,u8 m3,u8 m4);              /* mode per band (lines 0-33,34-85,86-137,138-189,190-199) */
void pic(const void*z,const u8*inks17,const u8*inks5);  /* title: mode 0 picture rows 0-16 + mode 1 text rows 18-24 */
extern u8 picbank;                                      /* bank (4-7) that holds the picture for pic(), 0 = main memory */
u8 menu(u8 x,u8 y,const void*items,u8 n,u8 sel);  /* mode 1 menu with > cursor, returns the choice, 255 = ESC */
u8 ask(const char*q);                                   /* yes/no box in the middle: 1 = yes (screen is put back) */
void initials(u8 x,u8 y,char*s,u8 n);                   /* joystick or keys */

/* sound: SEG(frames, period, period change, volume 0-255, volume drop per frame, noise 0-31) ... END */
#define SEG(d,p,dp,v,dc,n) (d),(u8)(p),(u8)((u16)(p)>>8),(u8)(dp),(u8)((u16)(dp)>>8),(v),(dc),(n)
#define END 0
#define sfx(p) sfx_(p)
extern const u8 S_click[],S_ok[],S_bad[],S_bloop[],S_ding[],S_boom[],S_win[],S_lose[],S_up[],S_drop[],S_splash[],S_whistle[];
#endif
