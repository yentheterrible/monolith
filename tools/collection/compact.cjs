// Smaller offline contact browser. All shots use the original renderer output.
const sharp = require("sharp");
const fs = require("node:fs");
const base = ".dev-tools/prism";
const mini = base + "/mini";
fs.mkdirSync(mini, {recursive:true});
(async()=>{
    for (const k of fs.readdirSync(base+"/final")) {
        const f = base+"/final/"+k+"/plate.png";
        if(!fs.existsSync(f)) continue;
        const dest = mini+"/"+k+".png";
        if (fs.existsSync(dest) && fs.statSync(dest).mtimeMs >= fs.statSync(f).mtimeMs) continue;
        await sharp(f).resize(1320).png({adaptiveFiltering:true,compressionLevel:8}).toFile(dest);
    }
})().catch(e=>{console.error(e);process.exitCode=1;});
