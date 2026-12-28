/* texts in the extra 64K, see tools/strpool.py */
#ifndef STRPOOL_H
#define STRPOOL_H
extern const u8 str_b; extern const u8*const str_a; 
#ifdef STR_PACK
extern const u8 str_p[];
#define str_t ((u8*)strt_)
static void bankstr(u16 i,char*d){ u8 st[20],n=0,c; const u8*s=str_t; bankcopy(str_b,str_a+i*2,str_t,2); bankcopy(str_b,str_a+*(u16*)str_t,str_t,176); for(;;){ c=n?st[--n]:*s++; while(c&128){ const u8*q=str_p+(u8)((c&127)<<1); st[n++]=q[1]; c=q[0]; } if(!(*d++=c)) return; } }
#else
extern const u16 str_o[]; static void bankstr(u16 i,char*d){ bankcopy(str_b,str_a+str_o[i],d,240); }
#endif
static u8 tx_n; static char*tx(u16 i){ char*d=(char*)(0x9E00+(u16)tx_n*168); if(++tx_n==3) tx_n=0; 
#ifdef STR_PACK
 bankstr(i,d);
#else
 bankcopy(str_b,str_a+str_o[i],d,168);
#endif
 return d; }
#endif
