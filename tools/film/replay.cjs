// RUR benchmark consumes pointer events in logical pixels. Sample eased motion at the scene tick.
const fs=require('node:fs');
const fps=60;
const demo=process.argv[2];
const path=process.argv[3] ? JSON.parse(process.argv[3]) : require('./'+demo+'.json');
const events=[];
let prev;
for (const [time,x,y,verb] of path) {
    const frame = Math.round(time*fps);
    if(typeof x === "string"){events.push({t:frame/fps,type:"key",key:x},{t:(frame+3)/fps,type:"key",key:x,down:false}); continue;}
    if(prev) {
        for(let i=prev.frame+1;i<=frame;i++) {
            const u=(i-prev.frame)/(frame-prev.frame), ease=u*u*(3-2*u);
            events.push({t:i/fps,type:'move',x:prev.x+(x-prev.x)*ease,y:prev.y+(y-prev.y)*ease});
        }
    } else events.push({t:time,type:'move',x,y});
    if (verb==='click'||verb==='down') events.push({t:frame/fps,type:'down',x,y});
    if (verb==='click'||verb==='up') events.push({t:(frame+(verb==='click'?4:0))/fps,type:'up',x,y});
    prev={x,y,frame:frame+(verb==='click'?5:0)};
}
fs.writeFileSync('.dev-tools/film/'+demo+'.json',JSON.stringify(events));
