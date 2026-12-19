// Re-encode opaque RUR output losslessly, checking every decoded color byte.
const fs = require('node:fs');
const assert = require('node:assert/strict');
const sharp = require('sharp');
const {join} = require('node:path');
const base = '.dev-tools/prism';
const small = join(base,'review');
fs.mkdirSync(small,{recursive:true});
async function processFrame(key) {
    const dir = join(base,'final',key);
    const input = join(dir,'render.png');
    const dest = join(dir,'plate.png');
    const read = name => JSON.parse(fs.readFileSync(join(dir,name+'.json')));
    const scene = read('scene');
    const report = read('report');
    assert.equal(report.status,'ok');
    assert.deepEqual(report.renderErrors,[]);
    assert(!scene.nodes.some(n => n.visible && n.name === 'Pointer'));
    const {width, height, scale} = scene.viewport;
    const {data,info} = await sharp(input).ensureAlpha().raw().toBuffer({resolveWithObject:true});
    assert.equal(width*scale,info.width);
    assert.equal(height*scale,info.height);
    assert(scale >= 2);
    for (let i=3; i<data.length; i+=4) if (data[i] !== 255) throw Error('Unexpected transparency in '+key);
    await sharp(input).removeAlpha().png({adaptiveFiltering:true,compressionLevel:7}).toFile(dest);
    const result = await sharp(dest).ensureAlpha().raw().toBuffer();
    assert(data.equals(result),key);
    await sharp(dest).resize(550).png().toFile(join(small,key+'.png'));
    console.log(key,info.width,info.height,fs.statSync(dest).size);
}
(async () => {
    const keys=process.argv.slice(2);
    for (const key of keys.length?keys:fs.readdirSync(join(base,'final'))) await processFrame(key);
})().catch(e=>{console.error(e);process.exitCode=1;});
