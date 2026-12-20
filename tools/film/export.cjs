// Run from the repo root after plates.sh and record.sh. No image resizing or frame synthesis.
const fs = require('node:fs');
const {execFileSync} = require('node:child_process');
const {createHash} = require('node:crypto');
const {resolve, dirname} = require('node:path');
const assert = require('node:assert/strict');
const sharp = require('sharp');
const root = resolve('.dev-tools/film');
const out = root + '/delivery';
const archive = root + '/Monolith-Showcase-Assets.zip';
const apps = {
    Spectre: ['crosshair', 'color-picker', 'reticle-settings', 'Open preset, lime color, thickness drag and mint color'],
    Ascend: ['inventory', 'quests', 'item-comparison', 'Armor selection, Sunward Plate comparison and equip confirmation'],
    Velocity: ['telemetry', 'lap-analysis', 'sector-times', 'Acceleration, gear shift, lap history and lap 8 split comparison'],
    Universal: ['roster', 'command-palette', 'player-list', 'Open Commands, navigate down and apply Focus with Return']
};
const files = [];
const lines = [
    '# Monolith • Motion assets', '',
    'Four simulated Luau applications using Monolith source, the Roblox Engine Emulator and Roblox UI Renderer 0.21.0 offline. No Studio, device or live game footage.',
    '',
    'PNG files are 3× native renders. Straight alpha comes from paired black and white matte passes. Window shadows are disabled for compositing. The palette dims only the window. Isolates use the same GUI instances with transparent padding. The Monolith stone uses Runtime/Branding directly.',
    '',
    'The silent H.264 recordings have opaque neutral backgrounds. The renderer steps the emulator at 1/60 second and exports one native frame per step. Static holds and unchanged states can repeat. The counts below use distinct source PNG hashes. There is no interpolation or real-time performance claim.',
    '',
    '| File | Purpose | Pixels | Alpha | Timing |',
    '| --- | --- | --- | --- | --- |'
];
function add(file, purpose, w, h, timing) {
    files.push(file);
    lines.push(['', file, purpose, w+' × '+h, timing?'No':'Yes', timing || 'Still',''].join(' | ').trim());
    fs.mkdirSync(dirname(out+'/'+file),{recursive:true});
    return out+'/'+file;
}
async function plate(name, state, matte) {
    const dir = root+'/'+name+'-'+state+'-'+matte;
    const report = JSON.parse(fs.readFileSync(dir+'/report.json'));
    assert.equal(report.status,'ok');
    assert.equal(report.renderErrors.length,0);
    const d = JSON.parse(fs.readFileSync(dir+'/scene.json')).diagnostics;
    for (const entry of ['missingFontAssets','unavailableFonts','unemulated']) {
        assert.equal(Object.keys(d[entry] || {}).length,0,dir+' '+entry);
    }
    return sharp(dir+'/render.png').ensureAlpha().raw().toBuffer({resolveWithObject:true});
}
async function still(name,state,file,description) {
    const {data: b,info} = await plate(name,state,'000000');
    const {data: w,info: other} = await plate(name,state,'FFFFFF');
    assert.deepEqual(info,other);
    const {width,height,channels} = info;
    let top=height, bottom=-1, left=width, right=-1;
    for(let i=0; i<b.length; i+=4) {
        const r=w[i]-b[i], g=w[i+1]-b[i+1], blue=w[i+2]-b[i+2];
        if(Math.max(r,g,blue)-Math.min(r,g,blue)>3 || Math.min(r,g,blue)<-2) {
            throw Error(file+' mismatched matte pixels at '+i/4);
        }
        const a=255-Math.max(0,Math.round((r+g+blue)/3));
        b[i+3]=a;
        if (!a) continue;
        if(a<255) for(let j=i;j<i+3;j++) b[j]=Math.min(255,Math.round(255*b[j]/a));
        const x=i/4%width, y=Math.floor(i/4/width);
        left=Math.min(left,x); right=Math.max(right,x);
        top=Math.min(top,y); bottom=Math.max(bottom,y);
    }
    assert(left>0 && top>0 && right<width-1 && bottom<height-1 && right>left, file+' needs padding');
    const image=sharp(b,{raw:{width,height,channels}});
    const rect=state==='component'
        ? {left:left-12,top:top-12,width:right-left+25,height:bottom-top+25}
        : {left:0,top:0,width,height};
    const dst=add(file,description,rect.width,rect.height);
    await image.extract(rect).png().toFile(dst);
    const check = await sharp(dst).raw().toBuffer({resolveWithObject:true});
    assert.equal(check.info.channels,4);
    assert.equal(check.info.width,rect.width);
    assert.equal(check.info.height,rect.height);
    assert.equal(check.data[3],0);
    console.log(file,rect.width,rect.height);
}
// Check the scenes that actually fed the encoder, including the intermediate selection.
const checkpoints = {
    Spectre: {0:['#76B8FF'],80:['#D2F568','Thickness 3','Spacing 8'],188:['#5EE6C8','Thickness 5']},
    Ascend: {0:['Dawnbringer'],120:['Sunward Plate','Replaces Frostweave'],195:['Sunward Plate equipped']},
    Velocity: {0:['km/h 4 GEAR'],52:['km/h 5 GEAR'],120:['LAP 07'],200:['LAP 08','Total delta +0.42 s']},
    Universal: {0:['@mirage','Studio'],90:['Apply Focus profile'],180:['Activity alerts Off','Focus profile applied']}
};
function video(name,purpose) {
    const dir=root+'/'+name+'-motion', source=dir+'/'+name+'.mp4';
    const {streams}=JSON.parse(execFileSync('ffprobe',['-v','error','-count_frames','-show_streams','-of','json',source]));
    assert.equal(streams.length,1);
    const v=streams[0], n=Number(v.nb_read_frames);
    assert.equal(v.codec_name,'h264');
    assert.equal(v.avg_frame_rate,'60/1');
    assert(n>=180 && n<=300 && v.height>=1080 && v.width>=1920);
    assert.equal(n,Number(v.duration)*60);
    const seen=new Set();
    for(let i=0;i<n;i++) {
        const frame=dir+'/frames/'+String(i).padStart(5,'0');
        const scene=JSON.parse(fs.readFileSync(frame+'.json'));
        assert.equal(scene.status,'ok');
        if (checkpoints[name][i]) {
            const words=scene.nodes.map(n=>n.props?.text).filter(Boolean).join(' ').replace(/\s+/g,' ');
            for(const expected of checkpoints[name][i]) assert(words.includes(expected),frame+' missing '+expected);
        }
        const data=fs.readFileSync(frame+'.png');
        assert.equal(data.readUInt32BE(16),v.width);
        assert.equal(data.readUInt32BE(20),v.height);
        seen.add(createHash('sha256').update(data).digest('hex'));
    }
    const l=name.toLowerCase();
    const timing=Number(v.duration)+' s, 60 fps, '+n+' steps, '+seen.size+' distinct images';
    fs.copyFileSync(source,add(l+'/recordings/'+l+'.mp4',purpose,v.width,v.height,timing));
    console.log(name,timing);
}
(async()=>{
    for(const name of ['Monolith',...Object.keys(apps)]) {
        await still(name,'mark','branding/'+name.toLowerCase()+'.png',name+(name==='Monolith'?' official stone':' emblem'));
    }
    for(const [name,[main,detail,component,purpose]] of Object.entries(apps)) {
        const folder=name.toLowerCase()+'/screenshots/';
        await still(name,'main',folder+main+'.png',name+' • '+main.replaceAll('-',' '));
        await still(name,'detail',folder+detail+'.png',name+' • '+detail.replaceAll('-',' '));
        await still(name,'component','isolated-components/'+component+'.png',name+' • '+component.replaceAll('-',' '));
        video(name,purpose);
    }
    files.push('manifest.md');
    fs.writeFileSync(out+'/manifest.md',lines.join('\n')+'\n');
    assert.equal(files.length,22);
    fs.rmSync(archive,{force:true});
    execFileSync('zip',['-q',archive,...files],{cwd:out});
    execFileSync('unzip',['-tq',archive]);
    const entries=execFileSync('unzip',['-Z1',archive],{encoding:'utf8'}).trim().split('\n');
    assert.deepEqual(entries.sort(),files.sort());
    console.log(archive,fs.statSync(archive).size,'bytes, verified',files.length,'entries');
})();
