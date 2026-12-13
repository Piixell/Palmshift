import ctypes as c,sys,subprocess,os,tempfile,shutil,pathlib,time
P=pathlib.Path
l=c.CDLL(sys.argv[1])
l.luaL_newstate.restype=c.c_void_p
L=c.c_void_p(l.luaL_newstate())
l.luaL_openlibs(L)
l.lua_tolstring.restype=c.c_char_p
def run(s):
 if l.luaL_loadstring(L,s.encode()) or l.lua_pcallk(L,0,0,0,0,None):
  raise RuntimeError(l.lua_tolstring(L,-1,None))
root=P(__file__).resolve().parent
from contextlib import chdir
with tempfile.TemporaryDirectory(dir=root) as tmp, chdir(tmp):
 exe=P('plugins/Palmshift/Palmshift.exe')
 exe.parent.mkdir(parents=True)
 shutil.copy(root.parent/'build/bin'/exe,exe)
 shutil.copytree(root.parent/'build/bin/plugins/Palmshift/locales',exe.parent/'locales')
 shutil.copy(root/'test.lua',tmp)
 shutil.copy(root.parent/'build/bin/scripts/palmshift.luau',tmp)

 P('scripts/.data').mkdir(parents=True)
 run('dofile("test.lua")')
 run('selectHome()')  # Persist a previous press before starting the helper.
 p=subprocess.Popen([str(P(tmp)/exe),'123','native-home'],stdin=-1,stdout=-1,env=dict(os.environ,LOCALAPPDATA=tmp))
 try:
  def frame():
   assert p.stdout.read(1)==b'\1'
   frame=p.stdout.read(512*1024*4)
   assert len(frame)==2097152 and frame[:4]==bytes([12,25,32,255])
  # A stale launch would put byte 3 ahead of the requested frame.
  time.sleep(.5)
  p.stdin.write(bytes([1]));p.stdin.flush();frame()
  run('selectHome()')
  p.stdin.write(bytes([7]));p.stdin.flush()
  assert p.stdout.read(1)==b'\2'
  # A launch recorded while open must not replay during idle polling.
  time.sleep(.5)
  p.stdin.write(bytes([1]));p.stdin.flush();frame()
  p.stdin.write(bytes([7]));p.stdin.flush()
  assert p.stdout.read(1)==b'\2'
  run('selectHome()')
  assert p.stdout.read(1)==bytes([3])
  for k in (1,2,6,2,5,7,6,6,6,3,6):
   p.stdin.write(bytes([k]));p.stdin.flush();frame()
  assert P('scripts/.data/palmshift-language.txt').read_text('utf-8-sig')=='en-US'
  assert P('VISE/custom_menu_cmd.json').read_text()=='{"palmshift_v2":"1-1:buy:banshee:1"}'
  run('tick(.2);tick(.2)')
  frame()
  assert not P('VISE/custom_menu_cmd.json').exists()
  p.stdin.write(bytes([7,7]));p.stdin.flush();frame()
  assert p.stdout.read(1)==b'\2'
  run('selectHome()')
  assert p.stdout.read(1)==bytes([3])
  p.kill();p.wait()
  run("probe()")
  print("PASS native launch / persistence / pipe RGBA / buy / duplicate / denial / spawn / timeout / sell / legacy / corrupt / exit")
 finally:
  p.kill();p.wait()
