import sys,os; T=os.environ['CPCTK']; sys.path.insert(0,T+'/tools')
from cpcgfx import *; import cpcmusic
from PIL import ImageDraw
B=Banks(); o='#include "cpc.h"\n'
im=Image.new('RGB',(320,200),(20,20,90)); d=ImageDraw.Draw(im); d.ellipse([110,20,210,120],fill=(250,200,40)); d.rectangle([0,120,320,200],fill=(30,140,40))   # <- your own title picture (PNG)
im.save('/tmp/tpl_loading.png'); o+=titlepic(im.crop((0,0,320,136)),bank=B)
art=np.zeros((16,8),int); art[2:14,1:7]=6; art[4:7,2:6]=1; art[5,3]=0; art[5,5]=0       # 8 x 16 sprite, colour numbers = pens
o+=c_array('man',enc(art,0).tobytes())+c_array('inks',[0,26,24,6,2,18,15,13,9,3,20,11,8,1,25,16,0])+c_array('inkt',[0,26,24,18,0])
o+=cpcmusic.emit('song',cpcmusic.compile_song(open('song.txt').read())); B.write('build/game'); open('data.c','w').write(o)
