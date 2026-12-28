/* program parts that share &8000-&9DFF and live in the extra 64K (packed) or on the disc. In the C file: void ov_begin1(void){} functions...
   void ov_end1(void){} (declare them before use) and call ov(1); before a function of part 1. A part may call the main program, never another part.
   Parts 1-7. Main program: up to &7FFF. Part on the disc: ovl.py ... --disc 3 and mkgame.py ... --file build/game.ov3:PART3.BIN:8000 */
#ifndef OVERLAY_H
#define OVERLAY_H
const u8 ov_tab[40]={0,0,0,0,0,1}; static u8 ov_cur;
static void ov(u8 n){ const u8*p=ov_tab+(u8)(n*5); if(n==ov_cur) return; ov_cur=n; 
#ifdef OV_DISC
 if(!p[0]){ static char f[]="PART0.BIN"; f[4]='0'+n; black(); while(!load(f,(void*)0x8000)); return; }
#endif
 unzx0bank(p[0],*(const void**)(p+1),(void*)0x8000); }
#endif
