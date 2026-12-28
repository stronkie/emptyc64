#include "cpc.h"
u8 joy,hit,key,dev,tmode=1;
static u8 rep,lastj,old[10];
static u8 fwpal[17]; extern volatile u8 keyacc[10];
extern const u8 font4[];
static const u8 hw[27]={0x54,0x44,0x55,0x5C,0x58,0x5D,0x4C,0x45,0x4D,0x56,0x46,0x57,0x5E,0x40,0x5F,0x4E,0x47,0x4F,0x52,0x42,0x53,0x5A,0x59,0x5B,0x4A,0x43,0x4B};
static const u8 kt[80]={0,0,0,K_F(9),K_F(6),K_F(3),13,'.', 0,0,K_F(7),K_F(8),K_F(5),K_F(1),K_F(2),K_F(0), 0,'[',13,']',K_F(4),0,'\\',0, '^','-','@','P',';',':','/','.',
 '0','9','O','I','L','K','M',',', '8','7','U','Y','H','J','N',' ', '6','5','R','T','G','F','B','V', '4','3','E','W','S','D','C','X',
 '1','2',27,'Q',9,'A',0,'Z', 0,0,0,0,0,0,0,8};
void in(void){
 u8 i,b,m,n,z; static u8 lt; vsync(); key=0; z=(u8)frame-lt>2; lt=(u8)frame;   /* z: the game was busy, look at the taps of the last frames too */
 for(i=0;i!=10;i++){ n=keymap[i]; if(z) keymap[i]=n|=keyacc[i]; keyacc[i]=0; b=n&~old[i]; old[i]=n;
  if(b) for(m=0;m!=8;m++) if(b&(1<<m)){ u8 c=kt[(u8)((i<<3)+m)]; if(c) key=c; } }
 joy=keymap[9]&15; if(keymap[9]&32) joy|=J_FIRE; if(keymap[9]&16) joy|=J_FIRE2;
 n=keymap[0]; if(n&1) joy|=J_UP; if(n&4) joy|=J_DOWN; if(n&2) joy|=J_RIGHT; if(keymap[1]&1) joy|=J_LEFT;
 if(keymap[5]&128) joy|=J_FIRE;
 n=joy&15;
 if(n&&n==lastj){ if(!--rep){ hit=n; rep=4; } else hit=0; }
 else { hit=n&~lastj; rep=14; }
 lastj=n;
 { static u8 of; n=joy&48; hit|=n&~of; of=n; }
 if(key==13) hit|=J_FIRE;
 if(typing) return;
 if(key=='M') music_key();
 if(key=='D'&&KEYDOWN(KN_CTRL)&&(KEYDOWN(KN_COPY)||KEYDOWN(KN_SHIFT))){ key=0; devkey(); }
}
void waitf(u8 f){ while(f--) vsync(); }
void nokeys(void){ do in(); while(joy||key); }
u8 waitkey(void){ nokeys(); for(;;){ in(); if(hit&J_FIRE) return 13; if(key) return key; if(hit) return 1; } }
u8 wait_or_key(u16 f){ while(f--){ in(); if(hit||key) return 1; } return 0; }
void ch(u8 x,u8 y,char c){
 u8 k=c; if(y>24) return;
 if(tmode){ putg1(x,y,font8+((u16)(u8)(k-32)<<3)); return; }
 if(k>=96) k-=32;
 putg0(x,y,font4+((u16)(u8)(k-32)<<3));
}
void txt(u8 x,u8 y,const char*s){ while(*s) ch(x++,y,*s++); }
void txtw(u8 x,u8 y,u8 w,const char*s){ while(w--){ if(*s) ch(x++,y,*s++); else ch(x++,y,' '); } }
void ctr(u8 y,const char*s){ u8 n=0; const char*p=s; while(*p++) n++; txt(20-(n>>1),y,s); }
static char nb[12];
char*ntoa_(s32 v){ u8 i=11,neg=0; nb[11]=0; if(v<0){neg=1;v=-v;}
 if(v<65536){ u16 w=(u16)v; do{ nb[--i]='0'+w%10; w/=10; }while(w); }
 else do{ nb[--i]='0'+(u8)(v%10); v/=10; }while(v);
 if(neg) nb[--i]='-'; return nb+i; }
static void rj(u8 x,u8 y,const char*p,u8 w,char pad){ u8 n=0; const char*q=p; while(*q++) n++; while(w>n){ ch(x++,y,pad); w--; } txt(x,y,p); }
void num(u8 x,u8 y,u16 v,u8 w){ rj(x,y,ntoa_(v),w,' '); }
void num0(u8 x,u8 y,u16 v,u8 w){ rj(x,y,ntoa_(v),w,'0'); }
void lnum(u8 x,u8 y,s32 v,u8 w){ rj(x,y,ntoa_(v),w,' '); }
u8 penb(u8 p){ if(!tmode) return pen0tab[p]; return ((p&1)?0xF0:0)|((p&2)?0x0F:0); }
void cls(void){ fillb(0,0,80,200,penb(paper)); }
void fill(u8 x,u8 y,u8 w,u8 h,u8 p){ fillb(x<<1,y<<3,w<<1,h<<3,penb(p)); }
void frm(u8 x,u8 y,u8 w,u8 h,u8 p,u8 b){
 u8 xb=x<<1,yl=y<<3,wb=w<<1,hl=h<<3,c=penb(p);
 fillb(xb,yl,wb,hl,penb(b)); fillb(xb,yl+2,wb,2,c); fillb(xb,yl+hl-4,wb,2,c);
 { u8 l=tmode?0x33:0x55,r=tmode?0xCC:0xAA,bb=penb(b);
   fillb(xb,yl+2,1,hl-4,(c&l)|(bb&~l)); fillb(xb+wb-1,yl+2,1,hl-4,(c&r)|(bb&~r)); } }
void setpal(u8 band,const u8*inks){
 u8 b,i; const u8*p; u8*d;
 for(b=0;b!=5;b++) if(band==255||b==band){ d=bpal+b*17; p=inks; for(i=0;i!=bpens;i++) d[i]=hw[*p++]; d[16]=hw[*p]; }
 if(band==255||band==1){ for(i=0;i!=bpens;i++) fwpal[i]=inks[i]; fwpal[16]=inks[bpens]; }
}
void mode(u8 m){ u8 i; bsplit=0; for(i=0;i!=5;i++) bmode[i]=m; bpens=m?4:16; tmode=m; paper=0; black(); vsync(); vsync(); cls(); }
void black(void){ u8 i; for(i=0;i!=85;i++) bpal[i]=0x54; }
static void dim(const u8*inks,u8 s){ static u8 t[17]; u8 i,c,r,g,b; for(i=0;i<=bpens;i++){ c=inks[i]; g=c/9; c%=9; r=c/3; b=c%3;
  g=g>s?g-s:0; r=r>s?r-s:0; b=b>s?b-s:0; t[i]=g*9+r*3+b; } setpal(255,t); }
static const u8*lastpal;
void fadein(const u8*k){ dim(k,1); waitf(5); setpal(255,k); lastpal=k; }
void fadeout(void){ if(lastpal){ dim(lastpal,1); waitf(5);} black(); waitf(3); }
u8 rn(u8 n){ return ((u16)rnd()*n)>>8; }
static void setname(const char*n){ u8 i=0; while(n[i]){ fio_name[i]=n[i]; i++; } fio_len=i; }
extern u8 fwi[17]; extern u8 fwi_n; void fwinks_(void);
static void on(void){ u8 i; for(i=0;i!=bpens;i++) fwi[i]=fwpal[i]; fwi_n=bpens; fwi[16]=fwpal[16]; mus_stop(); fw_on(); fwinks_(); }
u8 save(const char*n,void*p,u16 len){ u8 r; setname(n); fio_addr=p; fio_size=len; on(); r=fsave_(); fw_off(); return r; }
u8 load(const char*n,void*p){ u8 r; setname(n); fio_addr=p; on(); r=fload_(); fw_off(); return r; }
void chain(const char*n){ setname(n); on(); chain_(); }

void soff(struct sp*s){ if(s->on){ s->on=0; clean(s->x,s->y,s->w,s->h); } }
void sput(struct sp*s,u8 x,u8 y,const void*p){ u8 ox=s->x,oy=s->y,w=s->w,h=s->h,d; sprbg(x,y,w,h,p);
 if(s->on&&(ox!=x||oy!=y)){
  if(ox<x){ d=x-ox; clean(ox,oy,d<w?d:w,h); } else if(ox>x){ d=ox-x; if(d<w) clean(x+w,oy,d,h); else clean(ox,oy,w,h); }
  if(oy<y){ d=y-oy; clean(ox,oy,w,d<h?d:h); } else if(oy>y){ d=oy-y; if(d<h) clean(ox,y+h,w,d); else clean(ox,oy,w,h); } }
 s->x=x; s->y=y; s->on=1; }

u8 typing,picbank;
void music_key(void){ mus_on^=1; }
void devkey(void){ dev^=1; { u8 i=ink,p=paper,t=tmode; tmode=bmode[0]; ink=tmode?1:0; paper=0; if(!tmode) paper=1; txt(37,0,dev?"DEV":"   "); ink=i; paper=p; tmode=t; } }
void setpal4(u8 b,const u8*k){ u8*d=bpal+b*17; u8 i; for(i=0;i!=4;i++) d[i]=hw[k[i]]; d[16]=hw[k[4]]; }
void split(u8 a,u8 b,u8 c,u8 d,u8 e){ bmode[0]=a;bmode[1]=b;bmode[2]=c;bmode[3]=d;bmode[4]=e; bsplit=1; bpens=16; }
void pic(const void*z,const u8*p0,const u8*p1){
 u8 b; mode(0); if(picbank) unzx0bank(picbank,z,(void*)0xC000); else unzx0(z,(void*)0xC000); fillb(0,136,80,64,0); split(0,0,0,1,1); tmode=1; ink=1; paper=0;
 for(b=0;b!=3;b++) setpal(b,p0); setpal4(3,p1); setpal4(4,p1); lastpal=0; }
#ifndef NO_MENU
u8 menu(u8 x,u8 y,const void*items,u8 n,u8 s){
 const char**it=(const char**)items;
 u8 i,d=1; nokeys();
 for(;;){
  if(d) for(d=0,i=0;i!=n;i++){ ink=(i==s)?1:2; ch(x-2,y+i,(i==s)?'>':' '); txt(x,y+i,it[i]); }
  in(); if(!(frame&127)) rnd();
  if((hit&J_UP)&&s){ s--; d=1; sfx(S_click); } if((hit&J_DOWN)&&s<n-1){ s++; d=1; sfx(S_click); }
  if(hit&J_FIRE){ sfx(S_ok); return s; } if(key==27) return 255; if(d) seed+=frame; } }
#endif
#ifndef NO_ASK
static void part_(u8 put){ u8 i; u8*m=(u8*)0x7880; for(i=0;i!=48;i+=12,m+=480){ if(put){ bankcopy(7,m,bbuf,480); blit(20,80+i,40,12,bbuf); } else { grab(20,80+i,40,12,bbuf); bankcopy(7,bbuf,m,480); } } }
u8 ask(const char*q){                 /* the picture under the box waits in bank 7, &7880-&7FFF (keep that free) */
 u8 r,oi=ink,op=paper; part_(0); frm(10,10,20,6,1,0); ink=1; paper=0; ctr(12,q); ctr(14,"Y = YES   N = NO"); nokeys();
 for(;;){ in(); if(key=='Y'||(hit&J_FIRE)){r=1;break;} if(key=='N'||key==27||(hit&J_FIRE2)){r=0;break;} }
 part_(1); ink=oi; paper=op; nokeys(); return r; }
#endif
#ifndef NO_INITIALS
void initials(u8 x,u8 y,char*s,u8 n){
 u8 i=0,k; for(k=0;k!=n;k++) if(!s[k]) s[k]='A'; s[n]=0; nokeys(); typing=1;
 for(;;){ for(k=0;k!=n;k++){ ink=(k==i)?3:1; ch(x+k,y,s[k]); }
  in(); if(hit&J_UP) s[i]=s[i]>='Z'?' ':s[i]==' '?'A':s[i]+1; if(hit&J_DOWN) s[i]=s[i]==' '?'Z':s[i]=='A'?' ':s[i]-1;
  if((hit&J_LEFT)&&i) i--; if((hit&J_RIGHT)&&i<n-1) i++;
  if((key>='A'&&key<='Z')||(key==' '&&!(keymap[9]&32))){ s[i]=key; if(i<n-1) i++; continue; }
  if(key==8){ s[i]=' '; if(i) i--; }
  if(key==13||((hit&J_FIRE)&&key!=' ')){ if(key!=13&&i<n-1){ i++; sfx(S_click); } else break; } }
 typing=0; ink=1; nokeys(); }
#endif
const u8 S_click[]={SEG(2,300,0,160,60,0),END};
const u8 S_ok[]={SEG(3,300,0,200,20,0),SEG(4,200,0,200,30,0),END};
const u8 S_bad[]={SEG(8,900,20,220,15,0),END};
const u8 S_bloop[]={SEG(6,600,-70,220,12,0),END};
const u8 S_ding[]={SEG(14,60,0,230,14,0),END};
const u8 S_boom[]={SEG(5,0,0,250,4,8),SEG(18,0,0,230,12,26),END};
const u8 S_win[]={SEG(6,239,0,230,12,0),SEG(6,190,0,230,12,0),SEG(6,159,0,230,12,0),SEG(20,119,0,240,10,0),END};
const u8 S_lose[]={SEG(10,319,2,230,10,0),SEG(10,379,3,230,10,0),SEG(26,506,6,230,7,0),END};
const u8 S_up[]={SEG(3,319,0,220,10,0),SEG(3,253,0,220,10,0),SEG(3,213,0,220,10,0),SEG(8,159,0,230,18,0),END};
const u8 S_drop[]={SEG(5,0,0,220,34,20),END};
const u8 S_splash[]={SEG(20,0,0,200,9,6),END};
const u8 S_whistle[]={SEG(20,55,0,220,1,0),SEG(4,58,0,180,40,0),END};
