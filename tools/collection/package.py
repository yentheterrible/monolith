"""Package the selected offline captures. Only include verified images and video."""
import base64
import hashlib
import json
import re
import struct
import subprocess as sp
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
from catalog import items, families, mobile_sizes
from motion import shots
from shoot import base, story

features = [
    "SegmentedControl · Keybind · RangeSlider · Slider · Toggle",
    "ColorPicker · GradientEditor · Button · wallpaper",
    "DataTable · LineChart · Dropdown · Group",
    "ListBox · RadioGroup · Badge · Paragraph · NavigationRow",
    "TabBox · Slider · Toggle · SegmentedControl",
    "NumberInput · Stepper · BarChart",
    "LineChart · RangeSlider · Progress",
    "Progress · IconButton · ListBox · Badge",
    "DataTable · sorting · filtering · NavigationRow",
    "LineChart · BarChart · horizontal tabs",
    "Statistic · RadioGroup · Stepper · Checkbox",
    "Console · MultiSelect · Keybind · sidebar search",
    "TreeView · TriStateCheckbox · Progress · Dropdown",
    "SearchableDropdown · MultiSelect · SegmentedControl",
    "BarChart · RadioGroup · Progress",
    "Input · MultilineInput · EmptyState · RadioGroup",
    "ListBox · Statistic · RichText · Progress",
    "TreeView · Stepper · categorized navigation",
    "Dialog · Statistic · Checkbox",
    "DataTable · NumberInput · LineChart",
    "ListBox · Badge · ColorPicker · subtab · categories",
    "LineChart · RangeSlider · Dropdown · Toggle",
    "TabBox · Heading · Paragraph · Checkbox",
    "MultiSelect · TriStateCheckbox · Badge",
    "Input · ColorPicker · GradientEditor · Group",
    "GradientEditor · Slider · SegmentedControl",
    "Keybind · SearchField · Group",
    "Profiles · context menu · Slider · Toggle",
    "Console · ErrorState · IconButton · SearchField",
    "CodeViewer · Badge · NavigationRow",
    "TreeView · CodeViewer · Label · Progress",
    "LineChart · BarChart · Row · Statistic",
    "Dropdown · ColorPicker · window controls · appearance",
    "Localization · Label · Checkbox · SegmentedControl",
    "Notification · TabBox · Toggle",
    "High contrast · RadioGroup · TriStateCheckbox",
    "Spinner · DataTable · NavigationRow",
    "Command palette · Keybind · navigation",
    "Image · ImageGallery · local Lucide masks · custom registry",
    "Viewport · ColorPicker · SegmentedControl",
]
mobile_features = [
    "Free camera · tracking, field of view and damping",
    "Monitor · three-channel mixer with nested tabs",
    "Lap trace · timing plot with minimum",
    "Matchmaking · arena and party size",
    "Crafting · materials and assembly progress",
    "Fishing · depth range and bait",
    "Skate trails · two gradients and lifetime",
    "Profiler · timing sample and frame budget",
    "Localization · Spanish round prompt and captions",
    "Command palette · touch layout",
]
actions = {
    "camera":"Orbit mode, field of view and zoom limits",
    "monitor":"Switch voice, music and game tabs, then adjust ambience",
    "grade":"Drag the color selector, choose a violet preset and apply",
    "circuit":"Sort lap results, then inspect telemetry and race control",
    "match":"Choose Sky gardens, set party size and queue",
    "trade":"Review the offer, confirm and receive a notice",
    "trails":"Remove and add a gradient stop, then apply",
    "profiles":"Open the profile menu and recall Cinema and Arcade",
    "presets":"Switch Graphite to Light to Midnight and open Language",
    "commands":"Navigate the command palette and page through room symbols",
}
assert len(items)==len(features)==40 and len(set(row[2] for row in items))==40
assert len(set(row[0] for row in items))==40
assert len(mobile_features)==len(mobile_sizes)
supported=set(re.findall(r'function Controls\.(\w+)', '\n'.join(f.read_text() for f in Path('src/Runtime').glob('*.luau'))))
assert len(supported)==39 and supported <= set(re.findall(r':(\w+)\(',Path(story).read_text()))
assert all(any(k in row.split(' · ') for row in features) for k in supported)
sp.run(['node','tools/collection/compact.cjs'],check=True)
dest=base/'delivery'
dest.mkdir(exist_ok=True)
files={}
browser=[]
manifest=[
    '# Monolith • Forty tools for play','',
    '40 desktop compositions in 10 linked workspaces, 10 touch landscape variants and 10 silent interaction clips. Every control uses Monolith source. The archive contains unscaled 3× native PNGs and 2× MP4s. Window shadows and the neutral renderer background are baked in. All files are opaque. The separate HTML viewer uses smaller copies of these stills.',
    '',
    'The 39 control constructors occur across the story. Some are on linked tabs or under open overlays. The matrix lists the principal controls for each composition. Motion and game data are simulated locally. The recordings use no cursor layer, audio, frame interpolation or edits. Each clip contains 180 emulator frames sampled at 1/60 s. Unchanged frames recur during holds. The distinct counts compare source PNG hashes and do not measure real-time performance.',
    '',
    'Capture used Roblox Engine Emulator and Roblox UI Renderer 0.21.0 offline with Builder Sans. The native Viewport in Lighting uses r-object 0.31.0. Room symbols use local Monolith Lucide masks for the matching catalog assets. Windows with colored light fields use local EditableImage wallpapers. The mobile views use touch emulation with landscape top bars. Studio, live network delivery, player hardware and real touch performance remain untested.',
    '',
    'For a future edit, use the camera, mixer and gradient views for control close-ups, the circuit and developer tools for data, and Profiles, Quick actions and the mobile pairs for transitions. The assets contain no advertising titles or soundtrack.',
    '',
    '| File | Pixels | Theme and accent | Features or recorded interaction |',
    '| --- | --- | --- | --- |',
]
def add(i,kind,name,data,detail,dims,small):
    item=items[i-1]
    files[name]=data
    title=Path(name).stem[3:].replace('-',' ').title()
    caption=item[1]+' · #'+item[2]+(' · wallpaper' if len(item)>6 else '')
    manifest.append(f'| {name} | {dims} | {caption} | {detail} |')
    mime='video/mp4' if name.endswith('.mp4') else 'image/png'
    browser.append(dict(kind=kind,title=title,workspace=families[(i-1)//4],theme=item[1],accent=item[2],detail=detail.split(' · distinct')[0],file=Path(name).name,url='data:'+mime+';base64,'+base64.b64encode(small).decode()))
for k in list(map(str,range(1,41)))+['m'+str(i) for i in mobile_sizes]:
    mobile=k.startswith('m')
    i=int(k.lstrip('m'))
    folder=base/'final'/k
    image=(folder/'plate.png').read_bytes()
    size=struct.unpack('>II',image[16:24])
    scene=json.loads((folder/'scene.json').read_text())
    vp=scene['viewport']
    assert vp['scale']==3 and size==(vp['width']*3,vp['height']*3)
    assert not json.loads((folder/'report.json').read_text())['renderErrors']
    if i==40:
        assert any(n['visible'] and n.get('viewport',{}).get('instances') for n in scene['nodes'])
    group='mobile' if mobile else 'desktop'
    feature=mobile_features[list(mobile_sizes).index(i)] if mobile else features[i-1]
    add(i,group,f'{group}/{i:02}-{items[i-1][0]}.png',image,feature,'%d × %d'%size,(base/'mini'/f'{k}.png').read_bytes())
for key,(i,_) in shots.items():
    folder=base/key
    f=folder/(key+'.mp4')
    meta=json.loads(sp.check_output(['ffprobe','-v','error','-show_streams','-of','json',f]))
    v,=meta['streams']
    assert (v['width'],v['height'],v['codec_name'],v['avg_frame_rate'],v['nb_frames'])==(2000,1400,'h264','60/1','180')
    assert float(v['duration'])==3
    distinct=int((folder/'distinct').read_text())
    assert 1<distinct<=180
    add(i,'motion',f'recordings/{i:02}-{key}.mp4',f.read_bytes(),f'{actions[key]} · distinct frames {distinct}/180 · 3 s at 60 fps','2000 × 1400',f.read_bytes())
assert len(browser)==60 and len(set(hashlib.sha256(v).digest() for v in files.values()))==60
files['manifest.md']=('\n'.join(manifest)+'\n').encode()
for name in ['Lucide','Feather']:
    path=Path('licenses')/(name+'.txt')
    files[str(path)]=path.read_bytes()
files['SHA256SUMS']=''.join(f'{hashlib.sha256(data).hexdigest()}  {name}\n' for name,data in files.items()).encode()
archive=dest/'Monolith-Showcase-Assets.zip'
with ZipFile(archive,'w',compression=ZIP_DEFLATED,compresslevel=3) as z:
    for name,data in files.items():z.writestr(name,data)
with ZipFile(archive) as z:
    assert z.namelist()==list(files) and z.testzip() is None
    for name,data in files.items():assert z.read(name)==data
template=Path('tools/collection/viewer.html').read_text()
html=dest/'Monolith.html'
html.write_text(template.replace('/*CAPTURES*/',json.dumps(browser,ensure_ascii=False)))
print(len(files),'entries verified,',archive.stat().st_size,'bytes. HTML',html.stat().st_size,'bytes')
