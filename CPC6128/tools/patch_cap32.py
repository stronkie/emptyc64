#!/usr/bin/env python3
"""patch_cap32.py <caprice32 folder> - adds the CAPSCRIPT test harness (see docs/TESTING.md)."""
import sys,re
p=sys.argv[1]+'/src/cap32.cpp'; s=open(p).read()
if 'CAPSCRIPT' in s: sys.exit(0)
h=r'''
// ---- Stronkie Soft test harness: CAPSCRIPT=<file> drives the emulator ----
#include <fstream>
#include <sstream>
#include <vector>
#include <map>
#include "slotshandler.h"
static std::vector<std::string> hs; static size_t hpc=0; static long hwait=0; static int hinit=0;
static std::vector<std::pair<int,long>> hrel; static long hframe=0;
static int hkey(const std::string&k){ static std::map<std::string,int> m={{"up",0},{"right",1},{"down",2},{"left",8},{"copy",9},{"enter",6},{"f0",15},{"f1",13},{"f2",14},{"f3",5},{"f4",20},{"f5",12},{"f6",4},{"f7",10},{"f8",11},{"f9",3},{"clr",16},{"return",18},{"shift",21},{"ctrl",23},{"space",47},{"esc",66},{"tab",68},{"del",79},{"jup",72},{"jdown",73},{"jleft",74},{"jright",75},{"fire2",76},{"fire",77},
{"0",32},{"1",64},{"2",65},{"3",57},{"4",56},{"5",49},{"6",48},{"7",41},{"8",40},{"9",33},{"a",69},{"b",54},{"c",62},{"d",61},{"e",58},{"f",53},{"g",52},{"h",44},{"i",35},{"j",45},{"k",37},{"l",36},{"m",38},{"n",46},{"o",34},{"p",27},{"q",67},{"r",50},{"s",60},{"t",51},{"u",42},{"v",55},{"w",59},{"x",63},{"y",43},{"z",71},{".",31},{"-",25},{",",39}};
 auto i=m.find(k); if(i==m.end()){fprintf(stderr,"bad key %s\n",k.c_str());exit(3);} return i->second;}
static void hset(int k,bool d){ if(d) keyboard_matrix[k>>3]&=~(1<<(k&7)); else keyboard_matrix[k>>3]|=(1<<(k&7)); }
static void harness_frame(){
 if(!hinit){hinit=1;const char*f=getenv("CAPSCRIPT"); if(!f)return; std::ifstream in(f);std::string l;while(std::getline(in,l))hs.push_back(l);}
 if(hs.empty())return;
 hframe++;
 for(size_t i=0;i<hrel.size();){ if(--hrel[i].second<=0){hset(hrel[i].first,false);hrel.erase(hrel.begin()+i);} else i++; }
 if(hwait>0){hwait--;return;}
 while(hpc<hs.size()){ std::istringstream is(hs[hpc]);std::string c;is>>c;
  if(c.empty()||c[0]=='#'){hpc++;continue;}
  if(c=="wait"){is>>hwait;hpc++;return;}
  if(c=="down"){std::string k;while(is>>k)hset(hkey(k),true);hpc++;continue;}
  if(c=="up"){std::string k;while(is>>k)hset(hkey(k),false);hpc++;continue;}
  if(c=="tap"){std::string k;long n=4;is>>k>>n;int q=hkey(k);hset(q,true);hrel.push_back({q,n});hwait=n+3;hpc++;return;}
  if(c=="keys"){ std::string k; if(is>>k){int q=hkey(k);hset(q,true);hrel.push_back({q,4});hwait=7;std::string r;std::getline(is,r);hs[hpc]="keys "+r;return;} hpc++;continue;}
  if(c=="shot"){std::string f;is>>f;SDL_SaveBMP(back_surface,f.c_str());hpc++;continue;}
  if(c=="peek"){std::string a;int n;is>>a>>n;unsigned ad=strtoul(a.c_str(),nullptr,16);printf("%04X:",ad);for(int i=0;i<n;i++)printf(" %02X",pbRAM[ad+i]);printf("\n");hpc++;continue;}
  if(c=="poke"){std::string a,v;is>>a;unsigned ad=strtoul(a.c_str(),nullptr,16);while(is>>v)pbRAM[ad++]=strtoul(v.c_str(),nullptr,16);hpc++;continue;}
  if(c=="waitmem"){std::string a,v;long t;is>>a>>v>>t;unsigned ad=strtoul(a.c_str(),nullptr,16);if(pbRAM[ad]==strtoul(v.c_str(),nullptr,16)){hpc++;continue;}
    if(t<=0){printf("TIMEOUT %s (is %02X) frame %ld\n",hs[hpc].c_str(),pbRAM[ad],hframe);hpc++;continue;} hs[hpc]="waitmem "+a+" "+v+" "+std::to_string(t-1);return;}
  if(c=="dump"){std::string f;is>>f;FILE*o=fopen(f.c_str(),"wb");fwrite(pbRAM,1,131072,o);fclose(o);hpc++;continue;}
  if(c=="pc"){printf("PC %04X SP %04X frame %ld\n",z80.PC.w.l,z80.SP.w.l,hframe);hpc++;continue;}
  if(c=="echo"){printf("%s\n",hs[hpc].size()>5?hs[hpc].c_str()+5:"");hpc++;continue;}
  if(c=="savedsk"){std::string f;is>>f;dsk_save(f,&driveA);hpc++;continue;}
  fprintf(stderr,"bad cmd %s\n",c.c_str());exit(3);
 }
 fflush(stdout);_exit(0);
}
'''
m=re.search(r'^(int \w*main\s*\(|void doCleanUp|int \w+\(int argc)',s,re.M)
i=m.start(); s=s[:i]+h+s[i:]
a='            video_display(); // update PC display\n'
assert a in s
s=s.replace(a,'            harness_frame();\n'+a,1)
open(p,'w').write(s)
