from pathlib import Path
from zipfile import ZipFile
import subprocess,sys,hashlib
if len(sys.argv)!=3:
    raise SystemExit("Usage: python tools/renderer.py ARCHIVE_FOLDER NEW_FOLDER")
base=Path(sys.argv[1]).resolve()
out=Path(sys.argv[2]).resolve()
def archive(n,d):
 f=base/n
 if hashlib.sha256(f.read_bytes()).hexdigest()!=d: raise ValueError(n)
 return ZipFile(f)
game=archive('DropItLikeItsHot-1.4.zip','f2f88115a956894784fec442ddc356febb900af840a17444e151a14d62bbf178')
phone=archive('scorpion-youtube-phone-main.zip','4b6bf700b1e56f494ee5d29aecc48f17490bab7d3c62b01b8fb9ddad385bb399')
def get(z,n):return z.read(next(k for k in z.namelist() if k.endswith('/'+n))).decode()
def edit(s,a,b):
 if s.count(a)!=1:raise ValueError(a)
 return s.replace(a,b)
gpu='crates/larp-gpu/src/'
hle='crates/larp-hle/src/modules/gameinput.rs'
def save(n,s):Path(n).write_bytes(s.encode())
p=get(phone,'youtube-integration.patch').replace('scorpion','larp')
# Only stage the five affected upstream files. Never edit a live installation.
out.mkdir(parents=True,exist_ok=False)
import os
os.chdir(out)
for name in [gpu+n+'.rs' for n in ('lib','draw','list','host')]+[hle]:
    Path(name).parent.mkdir(parents=True,exist_ok=True)
    save(name,get(game,name))
for f in ['draw.rs','list.rs']:
 if Path(gpu+f).read_bytes().decode()!=get(game,gpu+f):raise ValueError('Use fresh sources')
subprocess.run(['git','apply','--no-index','--include='+gpu+'draw.rs','--include='+gpu+'list.rs','-'],input=p.encode(),check=True,env=dict(os.environ,GIT_CEILING_DIRECTORIES=str(out.parent)))
for name in ('draw.rs','list.rs'):
    if Path(gpu+name).read_bytes()==get(game,gpu+name).encode():
        raise ValueError('Patch did not apply to '+name)
save(gpu+'lib.rs',edit(get(game,gpu+'lib.rs'),'mod draw;','mod draw;\nmod phone_media;\npub use phone_media::filter_phone_pad;'))
s=get(game,gpu+'host.rs')
for a,b in [('held: Vec<Box<dyn std::any::Any + Send>>,','\n    phone_samples: Vec<crate::phone_media::Sample>,'),('\n            held,','\n            phone_samples,'),('\n        held.reuse();','\n        phone_samples.reuse();'),('fn read_backs(list: &HostList) {','\n    for sample in std::mem::take(&mut list.deferred().phone_samples) { sample.land(); }')]:
 s=edit(s,a,a+b)
a='    pub(crate) fn hold(&self, thing:'
save(gpu+'host.rs',edit(s,a,'    pub(crate) fn defer_phone_sample(&self,sample:crate::phone_media::Sample){self.deferred().phone_samples.push(sample);}\n'+a))
s=edit(get(game,hle),'let given = with_keys(pad, &typed);','''let mut given = with_keys(pad, &typed);
        let (filtered, capture) = larp_gpu::filter_phone_pad(given.buttons,given.left_x,given.left_y);
        given.buttons = filtered;
        if capture { given.left_x=0.0; given.left_y=0.0; }''')
s=edit(s,'crate::native::set_pad_sticks([pad.left_x, pad.left_y,','crate::native::set_pad_sticks([if capture {0.0}else{pad.left_x}, if capture {0.0}else{pad.left_y},')
save(hle,s)
s=get(phone,'phone_media.rs').replace('SCORPION_PHONE_MEDIA','MM_PHONE_MEDIA')
s=edit(s,'self.blocked |= buttons & (SELECT | BACK | FULLSCREEN);','self.blocked |= buttons & (SELECT | BACK | FULLSCREEN | UP | DOWN | LEFT | RIGHT);')

def replace_block(start,end,value):
 global s
 i=s.index(start)
 s=s[:i]+value+s[s.index(end,i):]

# VISE owns the entire home screen. Only copy a full frame after a launch event.
s=edit(s,'.arg(std::process::id().to_string())','.arg(std::process::id().to_string()).arg("native-home")')
s=edit(s,'            2 => {','''            3 => {
                let mut state = HOME.lock().unwrap_or_else(|e| e.into_inner());
                if state.current(Instant::now()) { state.set_opened(true); }
                continue;
            }
            2 => {''')
s=edit(s,'let (sample, opened, selected, tile)', 'let (sample, opened)')
replace_block('(sample, home && state.opened,','    };','(sample, home && state.opened)\n')
replace_block('    } else if let Some(tile) = tile {','    } else {','')
replace_block('const TILE_X:', 'const SELECT:', '')
replace_block('    focus: Option<usize>,','    last_buttons:', '')
replace_block('    focus: None,','    last_buttons:', '')
replace_block('    fn tile_focus(', '    fn should_sample(', '')
replace_block('        } else if self.selected {', '        buttons & !self.blocked','        }\n')
replace_block('    let was_selected =','pub(crate) struct Sample', '''    let result = state.input(buttons | stick, Instant::now()) & buttons;
    (result, was_open || state.opened)
}

''')
replace_block('            let focus = home_focus(', '            let mut state = HOME.', '')
replace_block('            state.focus = focus;', '            drop(state);', '')
s=s[:s.index('fn home_focus(')]
s='\n'.join(line for line in s.splitlines() if 'selected' not in line)+'\n'
assert all(x not in s for x in ('draw_tile','TILE_', 'LABEL','self.focus','selected'))
save(gpu+'phone_media.rs',s)
