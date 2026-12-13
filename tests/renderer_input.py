"""Run the actual input and frame protocol functions on synthetic samples."""
from pathlib import Path
import subprocess
import sys
import tempfile

src = (Path(sys.argv[1]) / 'crates/larp-gpu/src/phone_media.rs').read_text('utf8')
assert all(name not in src for name in ['draw_tile', 'TILE_X', 'home_focus', 'LABEL'])
code = (src[:src.index('use windows')] +
        src[src.index('const WIDTH'):src.index('fn start_player')] +
        src[src.index('fn read_frames'):src.index('pub(crate) fn copy_to_screen')] +
        src[src.index('const SELECT:'):src.index('pub(crate) struct Sample')] +
        src[src.index('fn pixel('):] + """
fn main(){
 let now=Instant::now();
 let (tx,rx)=mpsc::channel();
 PLAYER.set(tx).unwrap();
 let mut p=vec![0u8;SAMPLE_BYTES];
 assert!(!is_home(&p));
 for (cx,cy,ch) in [(432,353,1),(204,577,0)]{
 for y in cy-9..cy+10 {for x in cx-9..cx+10 {p[((y-304)*512+x)*4+ch]=255;}}}
 assert!(is_home(&p));
 {
 let mut h=HOME.lock().unwrap();
 h.seen=Some(now);
 for key in [LEFT,0,RIGHT,0,SELECT,0,BACK,0] {assert_eq!(h.input(key,now),key);}
 assert!(!h.opened);
 }
 let _=read_frames(&mut &[3u8][..]);
 assert_eq!(rx.try_recv().unwrap(),1);
 {
 let mut h=HOME.lock().unwrap();
 assert!(h.opened);
 assert_eq!(h.input(DOWN,now),0);
 assert_eq!(rx.try_recv().unwrap(),3);
 assert_eq!(h.input(DOWN,now),0);
 assert!(rx.try_recv().is_err());
 }
 let _=read_frames(&mut &[2u8][..]);
 let mut h=HOME.lock().unwrap();
 h.input(0,now);
 assert!(!h.opened);
 assert_eq!(rx.try_recv().unwrap(),0);
 assert_eq!(h.input(SELECT,now),SELECT);
 println!("PASS native home passthrough, open, D-pad, exit and Settings");
}""")
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp)
    (path/'test.rs').write_text(code, encoding='utf8')
    subprocess.run(['rustc','--edition=2021','-Awarnings','test.rs','-o','test.exe'],cwd=tmp,check=True)
    subprocess.run([str(path/'test.exe')],cwd=tmp,check=True)
