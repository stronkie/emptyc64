#!/usr/bin/env python3
"""cpcrun.py disc.dsk script.txt [--cmd 'RUN"DISC'] - run a disc in the patched Caprice32 without a screen.
Script commands: wait N | tap key [frames] | keys a b c | down/up key.. | shot x.png | peek addr n | poke addr bytes |
waitmem addr val timeout | dump file | pc | echo text | savedsk file   (frames = 1/50 s)"""
import sys,os,subprocess,tempfile,glob,re
from PIL import Image
CAP=os.environ.get('CAP32','/home/claude/ext/caprice32')
def run(dsk,script,cmd='RUN"DISC',timeout=600):
    t=tempfile.mkdtemp(); cfg=open(CAP+'/cap32.cfg.tmpl').read().replace('__SHARE_PATH__',CAP)
    cfg=re.sub(r'\nenabled=1','\nenabled=0',cfg); cfg=cfg.replace('scr_fps=1','scr_fps=0').replace('scr_led=1','scr_led=0').replace('speed=4','speed=4\nlimit_speed=0')
    cfg=re.sub(r'\nscr_style=.*','\nscr_style=1',cfg)
    cfg=re.sub(r'\nscr_scale=.*','\nscr_scale=2',cfg)
    open(t+'/c.cfg','w').write(cfg); shots=[]
    def f(m): shots.append(m.group(1)); return f'shot {t}/s{len(shots)-1}.bmp'
    s=re.sub(r'(?m)^\s*shot (\S+)',f,script); typed=''.join('down shift\ntap 2\nup shift\n' if c=='"' else f'tap {c.lower()}\n' for c in cmd)
    open(t+'/s.txt','w').write('wait 160\n'+typed+'tap return\n'+s+'\n')
    env=dict(os.environ,CAPSCRIPT=t+'/s.txt',SDL_VIDEODRIVER='dummy',SDL_AUDIODRIVER='dummy')
    r=subprocess.run([CAP+'/cap32','-c',t+'/c.cfg',os.path.abspath(dsk)],env=env,capture_output=True,text=True,timeout=timeout)
    for i,o in enumerate(shots):
        b=f'{t}/s{i}.bmp'
        if os.path.exists(b): Image.open(b).convert('RGB').save(o)
    return '\n'.join(l for l in (r.stdout+r.stderr[-1500:]).splitlines() if 'joystick' not in l.lower() and 'configuration file' not in l)
if __name__=='__main__':
    c='RUN"DISC'
    if '--cmd' in sys.argv: i=sys.argv.index('--cmd'); c=sys.argv[i+1]; del sys.argv[i:i+2]
    print(run(sys.argv[1],open(sys.argv[2]).read() if os.path.exists(sys.argv[2]) else sys.argv[2].replace(';','\n'),c))
