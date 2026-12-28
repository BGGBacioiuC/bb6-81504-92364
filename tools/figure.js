// Static scientific figure. Run with Node.js from anywhere in the checkout.
const fs = require('node:fs');
const {execFileSync} = require('node:child_process');
const check = require('node:assert/strict');
process.chdir(__dirname);
const csv = execFileSync('python3',['return.py','--csv'],{encoding:'utf8'});
const entries = csv.trimEnd().split('\n').slice(1).map(s => {
  const [v,n,w,t] = s.split(',');
  return {visit:+v, n:+n, w, elapsed:+t};
});
const before=entries[0], after=entries[50];
check.equal(entries.length,51);
check.equal(before.w.length,122);
check.equal(after.w.slice(0,122),before.w);
check.equal(after.w.length,147);
check.equal(after.n-before.n,25);
for (const [j,r] of entries.entries()) {
  check.equal(r.visit,j);
  check.equal(r.w.length + r.n,123+j);
}
const width=1760,height=1000;
const paper='#111c29', ivory='#f9f4e9', mint='#5de8c3', dim='#284658', extra='#ffb65c', pale='#bfd1da';
const s=['<svg xmlns="http://www.w3.org/2000/svg" width="'+width+'" height="'+height+'" viewBox="0 0 '+width+' '+height+'" role="img" aria-labelledby="title description">',
  '<title id="title">One return of the shared word for BB(6) #231 and #254</title>',
  '<desc id="description">51 rows show the tape at consecutive visits from the minimum entry reserve. The first 122 bits at visit zero match the first 122 at visit fifty. Twenty-five additional bits follow. Reserve grows from one to twenty-six ones.</desc>'];
function text(x,y,t,z,c=ivory,b=600,a='start',font='Helvetica Neue,Arial,sans-serif'){
  s.push('<text x="'+x+'" y="'+y+'" font-size="'+z+'" font-weight="'+b+'" text-anchor="'+a+'" fill="'+c+'" font-family="'+font+'">'+t+'</text>');
}
function box(x,y,w,h,fill) {
  s.push('<rect x="'+x+'" y="'+y+'" width="'+w+'" height="'+h+'" fill="'+fill+'"/>');
}
function line(x1,y1,x2,y2,c,weight=1){
  s.push('<path d="M'+x1+' '+y1+'L'+x2+' '+y2+'" stroke="'+c+'" stroke-width="'+weight+'"/>');
}
box(0,0,width,height,paper);
text(72,73,'The same 122 bits return after 50 visits',53,ivory,700);
text(74,120,'Each row starts at the head. The example uses one reserve cell at entry.',29,pale,400);
const left=154, top=218, dy=12, dx=8;
text(74,181,'Visit',24,pale,600);
text(left,181,'Word at the reserve boundary',25,ivory,600);
text(1398,181,'Reserve (ones)',25,ivory,600);
box(682,163,18,18,mint); text(710,181,'1',24);
box(773,163,18,18,dim); text(801,181,'0',24);
box(862,163,18,18,extra); text(891,181,'Added word',24);
for (const [j,r] of entries.entries()) {
  const y=top+j*dy, h=(j===0||j===50)?25:dy-1, y0=j===0?y-14:y;
  if (j%10===0) {
    text(115,y+13+((j===0)?-6:j===50?6:0),String(j),24,j===0||j===50?mint:pale,600,'end');
    text(1690,y+13+((j===0)?-6:j===50?6:0),String(r.n),24,j===0||j===50?extra:pale,600,'end');
  }
  // Each rectangle is one actual bit. The empty area is an unknown continuation.
  for (let x=0;x<r.w.length;x++) {
    const isAdded = j===50 && x>=122;
    const c=r.w[x]==='1' ? (isAdded?extra:j===0||j===50?mint:'#4bb6a5') : (isAdded?'#875e31':dim);
    box(left+x*dx,y0,dx-1,h,c);
  }
  box(1398,y0,7*r.n,h,j===0||j===50?extra:'#c68f52');
}
const end=left+122*dx;
line(left,855,left,864,mint,2);
line(left,864,end-3,864,mint,2);
line(end-3,855,end-3,864,mint,2);
text((left+end)/2,902,'122 matching bits',26,mint,600,'middle');
line(end+2,855,end+2,864,extra,2);
line(end+2,864,end+199,864,extra,2);
line(end+199,855,end+199,864,extra,2);
text(end+100,902,'25 new bits',25,extra,600,'middle');
text(1398,902,'+25 ones',26,extra,600);
text(74,963,'BB(6)   /   #231 and #254     •     A visit can contain many raw machine steps. Empty space marks unknown tape.',24,pale,400);
s.push('</svg>');
fs.writeFileSync('../verification/return.svg',s.join('\n')+'\n');
