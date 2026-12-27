/* <Game> - Amstrad CPC 6128. Created By Mark Stronks, Stronkie Soft (C) 2026 */
#include "cpc.h"
#include "banks.h"
#define VERSION "V0.1"
extern const u8 title_ink[],inks[],inkt[],man[],song[]; struct{ u16 best; } sv;
static void play(void){ u8 x=38,y=80,n=0; u16 score=0; static u8 bg[64]; mode(0); ink=2; txt(1,0,"SCORE"); setpal(255,inks); grab(x,y,4,16,bg); blitm(x,y,4,16,man);
 for(;;){ in(); if(key==27&&ask("STOP THE GAME?")) break; if(!(joy&15)) continue; blit(x,y,4,16,bg); if((joy&J_LEFT)&&x) x--; if((joy&J_RIGHT)&&x<76) x++; if((joy&J_UP)&&y>10) y-=2; if((joy&J_DOWN)&&y<180) y+=2; grab(x,y,4,16,bg); blitm(x,y,4,16,man);
  if(++n==25){ n=0; score++; num(7,0,score,5); sfx(S_click);
#ifdef DEMO
   if(score==20) break;
#endif
  } }
 if(score>sv.best&&!dev){ sv.best=score; save("GAME.SAV",&sv,sizeof sv); } }
void main(void){ static const char*const it[2]={"START THE GAME","HOW TO PLAY"}; u8 s=0; mus_on=1; load("GAME.SAV",&sv);
 for(;;){ picbank=TITLE_Z_B; pic(TITLE_Z_A,title_ink,inkt); mus_play(song); ink=3; txt(26,21,"BEST"); num(31,21,sv.best,5); ink=2; ctr(24,"Created By Mark Stronks, Stronkie Soft"); ink=1; txt(30,22,VERSION);
#ifdef DEMO
  txt(4,22,"FREE DEMO");
#endif
  s=menu(6,19,it,2,s); if(s==255) s=0; else if(!s) play(); else { mode(1); setpal(255,inkt); ink=1; ctr(10,"MOVE WITH THE JOYSTICK OR CURSORS."); waitkey(); } } }
