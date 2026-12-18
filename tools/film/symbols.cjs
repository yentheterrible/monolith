// Use Monolith's offline mask format and actual catalog vector paths. See docs/icons.md.
const sharp = require('sharp');
const fs = require('node:fs');
const catalog = require('../../preview/data/lucide.json');
const names = new Set();
for (const file of fs.readdirSync('examples/film')) {
    const source = fs.readFileSync('examples/film/'+file,'utf8');
    for (const match of source.matchAll(/"([a-z][a-z0-9-]*)"/g)) names.add(match[1]);
}
(async () => {
    const rows = [];
    for (const {n,v} of catalog) {
        if (!names.has(n) || !v) continue;
        const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 ${v.w} ${v.h}">${v.b}</svg>`;
        const pixels = await sharp(Buffer.from(svg)).resize(64).extractChannel(3).raw().toBuffer();
        const values = Array.from(pixels, n => Math.round(n/17));
        let mask = 'L';
        for (let i=0;i<values.length;) {
            const a = values[i];
            let len = 1;
            if (a===0 || a===15) while (len<31 && values[i+len]===a) ++len;
            mask += String.fromCharCode(len===1 ? 65+a : len+(a ? 91 : 33));
            i += len;
        }
        rows.push(`    ["lucide:${n}"] = "${mask}",`);
    }
    fs.mkdirSync('.dev-tools/film',{recursive:true});
    fs.writeFileSync('.dev-tools/film/Masks.luau', 'return {\n'+rows.join('\n')+'\n}\n');
})();
