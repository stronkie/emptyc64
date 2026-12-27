/* SSINTRO - the Stronkie Soft CPC 6128 boot intro. Don't change it per game. */
#include "cpc.h"
#include <string.h>
extern const u8 logo_z[],logo_ink[],loader[]; extern const u8 logo_n,logo_w,logo_h; extern const u16 loader_n; extern const u8 jingle[];

static u8 buf[8200]; static u8 pal0[17],pal1[5];
static const u8 rain[]={3,6,15,24,21,18,20,11,2,4,8,7};
static const u8 wave[]={26,25,24,15,6,8,17,14,23,26,26,26,26,26,26,26};
#define R0 9            /* pens 9-15: rainbow bars */
static u8 sx[14],sy[14];
static void go(void) __naked { __asm
	di
	ld	sp,#0xA3FE
	ld	hl,#_loader
	ld	de,#0xA000
	ld	bc,(_loader_n)
	ldir
	jp	0xA000
 __endasm; }
static u8 skip(void){ return (hit&(J_FIRE|J_FIRE2))||key==27; }
void main(void){
 u8 i,p,y; u16 t; s8 v; s16 py;
 mode(0); music_vol=1; unzx0(logo_z,buf);
 bmode[3]=bmode[4]=1; bsplit=1;
 for(i=0;i!=7;i++){ fillb(0,8+i*2,80,2,pen0tab[R0+i]); fillb(0,122+i*2,80,2,pen0tab[R0+6-i]); }
 for(i=0;i!=14;i++){ sx[i]=rn(80); sy[i]=26+rn(92); }
 tmode=1; ink=1; ctr(18,"Many worlds, one hero, one universe.");
 ink=2; ctr(20,"Created By Mark Stronks, Stronkie Soft");
 ink=3; ctr(22,"Amstrad CPC 6128  -  (C) 2026");
 pal0[0]=1; for(i=0;i!=logo_n;i++) pal0[1+i]=logo_ink[i]; pal0[16]=0;
 for(i=0;i!=14;i++) fillb(sx[i],sy[i],1,1,pen0tab[8]&0xAA);
 mus_play(jingle);
 py=-(s16)logo_h; v=1; 
 for(t=0;t!=500;t++){
  in(); if(skip()) break;
  p=t>>2;
  for(i=0;i!=7;i++) pal0[R0+i]=rain[(i+p)%12];
  pal0[8]=(t&16)?26:13;
  pal1[0]=0; pal1[1]=(t<40)?0:(t<50)?13:26; pal1[2]=(t<90)?0:wave[(t>>2)&15]; pal1[3]=(t<140)?0:(t<150)?10:20; pal1[4]=0;
  if(t<60&&!(t&1)){             /* the logo drops in, bounces */
   y=(t<30)?(u8)(((u16)t*t)/18):(t<44)?50-(((t-30)*(44-t))>>2):50; if(y>50)y=50;
   if(y<50||t<48){ static u8 ly; u8 top=26,h=logo_h,off=0; s16 yy=(s16)y-18;
    if(ly<y&&t){ }
    { s16 a=yy-6; u8 tp; if(a<26){ off=26-a; tp=26; } else tp=a; if(off<h){ blit(0,tp,logo_w,(tp+h-off>120)?120-tp:h-off,buf+(u16)off*logo_w); }
      if(tp>26) fillb(0,26,80,tp-26,pen0tab[0]);
      { u8 e=tp+(h-off); if(e<120&&t>30) fillb(0,e,80,120-e,pen0tab[0]); } } ly=y; }
  }
  bpens=16; { u8 b; for(b=0;b!=3;b++) setpal(b,pal0); }
  { u8 k; for(k=3;k!=5;k++){ u8*d=bpal+k*17; bpens=4; setpal(k,pal1); d[16]=0x54; bpens=16; } }
 }
 for(i=1;i!=3;i++){ u8 j,c,r,g,b; for(j=0;j!=17;j++){ c=pal0[j]; g=c/9;c%=9;r=c/3;b=c%3; if(g)g--; if(r)r--; if(b)b--; pal0[j]=g*9+r*3+b; }
  bpens=16; for(j=0;j!=5;j++) setpal(j,pal0); music_vol+=4; waitf(6); }
 black(); mus_stop(); waitf(2); kbd_on=0; go();
}
