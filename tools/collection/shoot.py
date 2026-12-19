"""Run at repository root with tools/cloud-env.sh sourced."""
from catalog import items,controls,mobile_sizes
from pathlib import Path
import sys, json, subprocess as sp, os
base=Path('.dev-tools/prism')
worker=base/'object/r-object'
if worker.exists(): os.environ['RUR_VIEWPORT_WORKER']=str(worker.resolve())
story='examples/film/Collection.story.luau'
rur='.dev-tools/rur/rur-native'
def capture(key,scale):
 i=int(key.strip('mf'))
 mobile=key.startswith('m')
 film=key.startswith('f')
 cfg=controls(i,mobile,film)
 if i==40 and not os.getenv("RUR_VIEWPORT_WORKER"): raise RuntimeError("Run bash tools/collection/viewport.sh before rendering the 3D study")
 folder=base/('final' if scale>1 else 'draft')/key
 folder.mkdir(parents=True,exist_ok=True)
 size=mobile_sizes[i] if mobile else '1000x700' if film else f"{cfg['Width']+190}x{cfg['Height']+164}"
 cmd=[rur,'render','--offline','--rojo','showcase.project.json','--story',story,'--dir',folder,'--scale',str(scale),'--viewport',size,'--controls',json.dumps(cfg)]
 if mobile: cmd+=['--device','touch','--mode','play','--topbar-inset','58','--all-layers','1']
 with (folder/'report.json').open('w') as out,(folder/'log').open('w') as err:
  result=sp.run(cmd,stdout=out,stderr=err)
 if result.returncode or json.loads((folder/'report.json').read_text())['renderErrors']:
  print('FAIL',key,(folder/'log').read_text()[-620:],flush=True)
  return False
 print('OK',key,flush=True)
 return True
if __name__=='__main__':
 keys=sys.argv[1:] or list(map(str,range(1,len(items)+1)))
 sys.exit(0 if all([capture(k,int(os.getenv("SCALE","1"))) for k in keys]) else 1)
