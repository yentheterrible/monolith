"""Run Monolith's documented native capture matrix on Linux."""
import argparse
import concurrent.futures
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile

from paths import infra, repo
renderer = repo / '.dev-tools/linux-x86_64/rur-native'
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--png', action='store_true')
parser.add_argument('--baseline', type=Path, help='Compare PNG pixels against a prior run directory')
parser.add_argument('--case', help='Only run case names containing this string')
parser.add_argument('--jobs', type=int, default=2)
args = parser.parse_args()
if args.baseline and not args.png:
    parser.error('--baseline requires --png')
os.environ.setdefault('RUR_VIEWPORT_WORKER', str(infra / 'tools/ror/ror'))
os.environ.setdefault('XDG_CACHE_HOME', str(infra / 'cache'))
Path(os.environ['XDG_CACHE_HOME']).mkdir(parents=True, exist_ok=True)
output_root = infra / 'output'
output_root.mkdir(exist_ok=True)
output = Path(tempfile.mkdtemp(prefix='native-', dir=output_root))
script = (repo / 'tools/check-native.ps1').read_text()
matrix = []
for line in script.splitlines():
    if "@{ Story = '" not in line:
        continue
    case = dict(re.findall(r"(\w+) = '([^']+)'", line))
    if 'Size' not in case:
        continue
    for key in ('Launcher','ExpectSidebar'):
        match = re.search(rf'{key} = \$(true|false)',line)
        if match:
            case[key] = match.group(1) == 'true'
    if case['Story'] == 'ThemePresets':
        presets = re.search(r'foreach \(\$preset in @\(([^\n]+)\)\)',script)
        for preset in re.findall(r"'([^']+)'",presets.group(1)):
            matrix.append(dict(case, Preset=preset, Name=f'Theme-{preset}'))
    else:
        matrix.append(case)

def viewports_before(marker):
    prefix = script.split(marker,1)[0]
    spec = re.findall(r"foreach \(\$viewport in @\(([^\n]+)\)\)",prefix)[-1]
    return re.findall(r"'([^']+)'",spec)

if "Launcher = $true" in script:
    launcher_sizes = viewports_before("ExpectSidebar = $viewport -notin")
    baseline_sizes = viewports_before("Resize = 'Baseline'; Name")
    dynamic = [
        dict(Story='TopbarLauncher', Size=size, Device='touch', Launcher=True,
             ExpectSidebar=size not in ('390x844','320x568'))
        for size in launcher_sizes
    ] + [
        dict(Story='TopbarLauncher', Size=size, Device='touch', Launcher=True,
             ExpectSidebar=size=='844x390', Resize='Baseline', Name=f'Resize-Baseline-{size}')
        for size in baseline_sizes
    ]
    matrix = dynamic + matrix

def assert_touch_layout(case, scene, nodes, label):
    def named(name):
        return next(node for node in nodes if node['name']==name)

    if case.get('Launcher'):
        window = named('MonolithWindow')['rect']
        launcher, stone = named('MonolithLauncher'), named('LauncherStone')
        assert any(n['name']=='WindowSidebar' for n in nodes)==case['ExpectSidebar'], label
        assert not launcher.get('props',{}).get('text'), label
        for axis in (0,1):
            center = lambda rect: rect[axis]+rect[axis+2]/2
            assert abs(center(launcher['rect'])-center(stone['rect']))<=1, label
    if 'Resize' in case:
        grip = named('WindowResizeGrip')['rect']
        assert min(grip[2:])>=43, label
        if case['Resize']=='Baseline':
            assert window[2]<=scene['viewport']['width']*.89, label
            assert window[3]<=(scene['viewport']['height']-58)*.81, label
        return window
    if 'Tabs' in case:
        nav = named('SidebarNavigation')['rect']
        assert any(n['name']==case['ActiveTab'] and n['class']=='ScrollingFrame' for n in nodes),label
        buttons = [n for n in nodes if '.SidebarNavigation.' in n.get('path','') and n['class']=='TextButton']
        required = buttons if case['Tabs']=='Fit' else [n for n in buttons if n['name']==case['ActiveTab']]
        assert required and (case['Tabs']!='Fit' or len(required)==5),label
        for tab in required:
            y,h=tab['rect'][1::2]
            assert y>=nav[1]-1 and y+h<=nav[1]+nav[3]+1,label
    return None

def render(case):
    label = case.get('Name', f"{case['Story']}-{case['Size']}")
    target = output / label
    command = [str(renderer),'render','--offline','--rojo','showcase.project.json',
               '--story',f"examples/{case['Story']}.story.luau",'--dir',str(target),
               '--viewport',case['Size'],'--scale','1']
    if not args.png:
        command += ['--no-png']
    for field in ('Actions','Device'):
        if field in case:
            command += ['--'+field.lower(),case[field]]
    controls_data = {}
    if case.get('Launcher'):
        controls_data['PreviewDropdown'] = 'Resize' not in case
    if 'Tabs' in case:
        controls_data.update(NativeClient=True,ExtraTabs=case['Tabs']=='Scroll')
    if case.get('Launcher') or 'Tabs' in case:
        command += ['--mode','play','--topbar-inset','58','--all-layers','1']
    if 'Preset' in case:
        controls_data['Preset'] = case['Preset']
    if controls_data:
        controls = output / (label + '.json')
        controls.write_text(json.dumps(controls_data))
        command += ['--controls',str(controls)]
    report = subprocess.run(command,cwd=repo,text=True,capture_output=True,timeout=240)
    if report.returncode:
        raise RuntimeError(f'{label}: {report.stderr}')
    result = json.loads(report.stdout)
    if result['status'] != 'ok' or result['renderErrors']:
        raise RuntimeError(f'{label}: {result}')
    scene = json.loads((target/'scene.json').read_text())
    nodes = [node for node in scene['nodes'] if node['visible']]
    assert nodes, label
    resize = assert_touch_layout(case, scene, nodes, label)
    if 'Selected' in case:
        assert not any(n['name']=='PopupShield' for n in nodes), label
        assert any(n['class']=='TextLabel' and n.get('props',{}).get('text')==case['Selected'] for n in nodes), label
    if 'Preset' in case:
        assert any(n.get('props',{}).get('text')==case['Preset'] for n in nodes), label
    if 'Contained' in case:
        y, h = next((n['rect'][1],n['rect'][3]) for n in nodes if n['name']==case['Contained'])
        assert y >= 11.5 and y+h <= scene['viewport']['height']-11.5, label
    camera = None
    if 'Camera' in case:
        camera = next(n['viewport']['camera']['components'] for n in nodes if n['name']=='ModelViewport')
        assert camera, label
    if args.png:
        image = target/'render.png'
        assert image.read_bytes()[:8] == b'\x89PNG\r\n\x1a\n', label
        if args.baseline:
            baseline = args.baseline / label / 'render.png'
            assert baseline.is_file(), baseline
            diff = subprocess.run(['compare','-metric','AE',str(baseline),str(image),str(target/'diff.png')],capture_output=True,text=True)
            assert diff.returncode == 0, f'{label}: pixel comparison failed ({diff.stderr})'
    return label, camera, case, resize

selected = [c for c in matrix if not args.case or args.case in c.get('Name',f"{c['Story']}-{c['Size']}")]
if not selected:
    parser.error('no cases matched')
needed = {c['Size'] for c in selected if c.get('Resize') not in (None,'Baseline')}
selected = [c for c in matrix if c in selected or (c.get('Resize')=='Baseline' and c['Size'] in needed)]
print(f'{len(selected)} captures in {output}',flush=True)
with concurrent.futures.ThreadPoolExecutor(args.jobs) as workers:
    results = {}
    baselines = {}
    for label,camera,case,resize in workers.map(render,selected):
        results[label] = camera
        operation = case.get('Resize')
        if operation == 'Baseline':
            baselines[case['Size']] = resize
        elif operation:
            original = baselines[case['Size']]
            x,y,w,h = (value-base for value,base in zip(resize,original))
            assert abs(x)<=1 and abs(y)<=1,label
            if operation=='Width':
                assert abs(w+80)<=1 and abs(h)<=1,label
            elif operation=='Height':
                assert abs(h+48)<=1 and abs(w)<=1,label
            elif operation=='Limits':
                assert abs(resize[2]-560)<=1 and abs(resize[3]-245)<=1,label
        print(f'PASS {label}',flush=True)
if {'Viewport-Default','Viewport-Orbit'} <= results.keys():
    assert results['Viewport-Default'] != results['Viewport-Orbit'], 'viewport camera did not move'
