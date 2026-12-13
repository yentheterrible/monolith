// One capture list for the README, the docs site, and the native PNG checks.
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { copyFileSync, mkdirSync, readFileSync, writeFileSync, readdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { join, resolve } from 'node:path';

process.chdir(fileURLToPath(new URL('..', import.meta.url)));
const themes = ['Graphite', 'Midnight', 'Slate', 'OLED', 'HighContrastDark', 'Light'];
const identity = (name, caption, viewport, required, touch = false) =>
  [name, caption, 'ReleaseGallery', viewport, { Identity: name, NativeClient: touch }, required, touch];
const hub = { Application: 'Hub' };
const shots = [
  ['Monolith-Hub', 'Monolith · Session and display settings', 'Applications', '1080x730', hub, 'Game settings'],
  identity('Encore', 'Encore · Audio, camera and profile actions', '960x752', 'Party voice'),
  identity('Axiom', 'Axiom · Party loadout and keybinds', '970x646', 'Party message'),
  identity('Obsidian', 'Obsidian · Loadouts, gear tree and inventory', '948x770', 'Trail boots'),
  identity('Nexus', 'Nexus · Matchmaking and player colors', '964x690', 'Party access'),
  identity('Solstice', 'Solstice · Session profiles', '970x700', 'Save current settings'),
  ['Drift', 'Drift · Lap times and top speed', 'ChartDetails', '970x630', {}, 'Harbor circuit'],
  ['Vanta', 'Vanta · Search, grouped settings and tabs', 'WindowManagement', '1022x630', {}, 'Display modes'],
  ['Compact-Hub', 'Compact Hub · Horizontal navigation', 'Applications', '704x420', {Application:'Compact'}, 'Display defaults'],
  identity('Summit', 'Summit · Region selection', '974x680', 'Americas'),
  ['Color-Editor', 'Color editor · Channels, transparency and presets', 'Applications', '986x782', {Application:'Components',Page:'Selection',Overlay:'Color'}, 'Presets'],
  ['Command-Palette', 'Command palette · Commands and settings', 'CommandPalette', '970x630', {}, 'Reset preferences'],
  ['Notifications', 'Notifications · Session update', 'Applications', '1090x740', {...hub,Overlay:'Notification'}, 'Display settings updated'],
  ['Dialog', 'Dialog · Server details', 'Applications', '1080x730', {...hub,Overlay:'Dialog'}, 'Server details'],
  identity('Horizon', 'Horizon · Touch controls and launcher', '956x440', 'Camera', true),
  ['Landscape-Color', 'Landscape · Two-column color editor', 'Applications', '844x390', {Application:'Mobile',Overlay:'Color',NativeClient:true}, 'Presets', true],
  ['Mobile-Horizontal', 'Landscape · Compact tabs', 'Applications', '667x375', {Application:'Compact',NativeClient:true}, 'Display defaults', true],
  ...themes.map(Preset => ['Theme-'+Preset, Preset, 'NativeFoundation', '970x630', {Preset}, Preset]),
];
const renderer = process.platform === 'linux'
  ? '.dev-tools/rur/rur-native'
  : 'tools/roblox-ui-renderer/rur-native.exe';
const output = '.dev-tools/gallery';
const publicDir = 'docs/previews';
const read = file => readFileSync(file, 'utf8');
const hash = file => createHash('sha256').update(readFileSync(file)).digest('hex');
const command = process.argv[2];
const source = () => createHash('sha256').update(['dist/Monolith.luau', 'showcase.project.json', 'tools/gallery.mjs',
  ...readdirSync('examples').filter(f => f.endsWith('.luau')).sort().map(f=>'examples/'+f)]
  .map(f=>read(f).replaceAll('\r\n','\n')).join('\0')).digest('hex');

function inspect(name, scene, expected, touch) {
  const nodes = scene.nodes.filter(node => node.visible);
  const has = value => nodes.some(n => n.props?.text === value || n.name === value);
  if (!has(expected)) throw Error(name+' missing '+expected);
  if (name === 'Monolith-Hub') {
    const icons = nodes.filter(n => n.path.includes('.NavigationIcon.') && n.class === 'ImageLabel');
    if (icons.length !== 8 || icons.some(n => !n.image?.uri || n.rect[2] !== 16 || n.rect[3] !== 16)) {
      throw Error('Unexpected Hub icon count, size or texture');
    }
  }
  const problems = [];
  for (const n of nodes) {
    const [x,y,w,h] = n.rect;
    if (['MonolithWindow','ColorEditor','CommandPalette','Dialog','MonolithNotification'].includes(n.name) &&
      (x < -1 || y < (touch ? 57 : -1) || x+w > scene.viewport.width+1 || y+h > scene.viewport.height+1)) {
      problems.push(n.name+' outside usable viewport');
    }
    const t = n.text;
    if (!t || !n.props?.text || t.transparency >= 1 || !w || !h) continue;
    const [cx,cy,cw,ch] = n.clip ?? [0,0,scene.viewport.width,scene.viewport.height];
    // Scene rectangles are logical pixels. Renderer glyph metrics are output pixels.
    const scale = scene.viewport.scale;
    for (const raw of t.lines ?? []) {
      const line = {top:raw.top/scale, height:raw.height/scale, x:raw.x/scale, width:raw.width/scale};
      if (line.top+line.height <= cy || line.top >= cy+ch || line.x+line.width <= cx || line.x >= cx+cw) continue;
      if (line.width > w+3 || line.top < cy-3 || line.top+line.height > cy+ch+3 ||
          line.x < cx-3 || line.x+line.width > cx+cw+3 || t.height/scale > h+4) problems.push(n.props.text+' '+[x,y,w,h]);
    }
  }
  if (problems.length) throw Error(name+' overflow: '+problems.join(' / '));
}

function render(shot) {
  const [name,,story,viewport,controls,expected,touch] = shot;
  const dir = join(output,name);
  mkdirSync(dir,{recursive:true});
  writeFileSync(join(dir,'controls.json'), JSON.stringify(controls));
  const args = ['render','--offline','--rojo','showcase.project.json','--story',`examples/${story}.story.luau`,
    '--dir',dir,'--viewport',viewport,'--scale','2','--controls',join(dir,'controls.json')];
  if (touch) args.push('--device','touch','--mode','play','--topbar-inset','58','--all-layers','1');
  const report = JSON.parse(execFileSync(renderer,args,{encoding:'utf8',stdio:['ignore','pipe','pipe']}));
  if (report.status !== 'ok' || report.renderErrors.length) throw Error(name+' failed to render');
  inspect(name, JSON.parse(read(join(dir,'scene.json'))),expected,touch);
  return [name, hash(join(dir,'render.png'))];
}

if (command === 'inspect') {
  for (const [name,,,,,expected,touch] of shots) {
    try { inspect(name,JSON.parse(read(join(output,name,'scene.json'))),expected,touch); }
    catch (error) { console.error(error.message); process.exitCode = 1; }
  }
} else if (command === 'render' || command === 'check') {
  execFileSync('node',['tools/bundle.mjs','--check'],{stdio:'inherit'});
  const fingerprint = source();
  const entries = [];
  for (const shot of shots) {
    try { entries.push(render(shot)); console.log('Rendered',shot[0]); }
    catch (e) { console.error(e.message, e.stderr?.slice(-400) ?? ''); process.exitCode = 1; }
  }
  if (process.exitCode || fingerprint !== source()) throw Error('Incomplete or inconsistent render set');
  writeFileSync(join(output,'review.json'),JSON.stringify({source:fingerprint,files:Object.fromEntries(entries)},null,2));
  if (command === 'check') execFileSync('pwsh',['-NoProfile','-File','tools/compare-gallery.ps1'],{stdio:'inherit'});
} else if (command === 'publish-reviewed') {
  const manifest = JSON.parse(read(join(output,'review.json')));
  if (manifest.source !== source()) throw Error('Render the current revision first');
  for (const [id] of shots) {
    if (manifest.files[id] !== hash(join(output,id,'render.png'))) throw Error('Changed capture '+id);
  }
  for (const [id] of shots) copyFileSync(join(output,id,'render.png'),join(publicDir,id+'.png'));
  writeFileSync(join(publicDir,'manifest.json'),JSON.stringify(manifest,null,2)+'\n');
} else if (command === 'sync-docs' && process.argv[3]) {
  const dest = resolve(process.argv[3],'public/assets');
  const manifest = JSON.parse(read(join(publicDir,'manifest.json')));
  if (manifest.source !== source()) throw Error('Public images are stale');
  for (const [id] of shots) {
    const path = join(publicDir,id+'.png');
    if (manifest.files[id] !== hash(path)) throw Error('Stale image '+id);
    copyFileSync(path,join(dest,id+'.png'));
  }
  copyFileSync(join(publicDir,'manifest.json'),join(dest,'manifest.json'));
} else {
  throw Error('Use render, check, publish-reviewed, or sync-docs <monolith-docs>');
}
