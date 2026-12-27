#include <stdio.h>
#include <stdlib.h>
#include "libsalvador.h"
int main(int c,char**v){FILE*f=fopen(v[1],"rb");unsigned char*a=malloc(1<<20);size_t n=fread(a,1,1<<20,f);fclose(f);
size_t m=salvador_get_max_compressed_size(n);unsigned char*o=malloc(m);size_t r=salvador_compress(a,o,n,m,FLG_IS_INVERTED,0,0,NULL,NULL);
f=fopen(v[2],"wb");fwrite(o,1,r,f);fclose(f);return r==(size_t)-1;}
