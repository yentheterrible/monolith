"""Repeat the repository comparison fixture and capture process peak RSS."""
import argparse
import json
import math
import statistics
import subprocess
import sys
import tempfile
import time

from paths import infra, repo
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--samples', type=int, default=8, choices=range(3,41), metavar='3..40')
args = parser.parse_args()
output_root = infra/'output'
output_root.mkdir(exist_ok=True)
output = Path(tempfile.mkdtemp(prefix='benchmark-',dir=output_root))
wind = infra/'references/ui/WindUI/dist/main.lua'
ree = repo/'.dev-tools/linux-x86_64/ree'
rows = []
for count in (0,25,100,300):
    for sample in range(args.samples):
        libraries = ('Monolith','WindUI') if sample%2==0 else ('WindUI','Monolith')
        for library in libraries:
            key = f'{library}-{count}-{sample+1}'
            usage = output/(key+'.rss')
            context = json.dumps({'Library':library,'Controls':count})
            measure = ("import pathlib, resource, subprocess, sys; "
                       "result = subprocess.run(sys.argv[2:]); "
                       "pathlib.Path(sys.argv[1]).write_text(str(resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss)); "
                       "raise SystemExit(result.returncode)")
            command = [sys.executable,'-c',measure,str(usage),str(ree),'run','--offline',
                       '--seconds','3','--rojo','tests/runtime.project.json','--mount',
                       f'ReplicatedStorage/WindUI={wind}','--context',context,
                       '--harness','tests/comparison.harness.luau']
            start = time.perf_counter()
            process = subprocess.run(command,cwd=repo,text=True,capture_output=True,check=True,timeout=90)
            elapsed = (time.perf_counter()-start)*1000
            (output/(key+'.json')).write_text(process.stdout)
            report = json.loads(process.stdout)
            assert report['status']=='ok' and report['errors']==0, key
            measurement = next(json.loads(x['message']) for x in reversed(report['output'])
                               if x['kind']=='print' and x['message'].startswith('{'))
            if library=='Monolith':
                assert measurement['remainingNodes']==0, key
            rows.append(dict(measurement,library=library,controls=count,sample=sample+1,
                             processWallMs=elapsed,peakRssKiB=int(usage.read_text())))
summary = []
for count in (0,25,100,300):
    for library in ('Monolith','WindUI'):
        group = [row for row in rows if row['library']==library and row['controls']==count]
        measurements = {}
        for key in ('processWallMs','peakRssKiB','windowNodes','controlNodes','dropdownNodes','remainingNodes'):
            values = sorted(row[key] for row in group if key in row)
            if values:
                measurements[key] = {'median':statistics.median(values),'p95':values[math.ceil(0.95*len(values))-1]}
        summary.append(dict(library=library,controls=count,samples=len(group),measurements=measurements))
(output/'samples.json').write_text(json.dumps(rows,indent=2)+'\n')
(output/'summary.json').write_text(json.dumps(summary,indent=2)+'\n')
print(f'{len(rows)} benchmark samples in {output}')
