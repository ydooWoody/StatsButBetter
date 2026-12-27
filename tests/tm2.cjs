// Run node tests/tm2.cjs from the checkout. No game, real profile or network access.
// Like turbo.cjs, translate only the tested AngelScript routines into a mock VM.
const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const read = name => fs.readFileSync('TM2/'+name+'.as','utf8').replaceAll('\r','');
const main=read('Main'), history=read('History'), reader=read('Profile');
function section(src,first,after) {
    const start=src.indexOf(first),end=src.indexOf(after,start);
    assert.ok(start>=0 && end>start,first);
    return src.slice(start,end);
}
const code=(
    section(main,'string HoursMinutes','void Main()') + main.slice(main.indexOf('void OnDestroyed()')) +
    section(history,'void Filter()', 'void Load()') +
    section(history,'string Clock(', 'string Pick(') +
    section(reader,'void Require(', 'uint Byte()') +
    section(reader,'uint Word(', 'string TextField()') +
    section(reader,'void Chunk(', 'void Read(')
).replaceAll('seconds/3600','Math.floor(seconds/3600)').replaceAll('seconds / 3600','Math.floor(seconds / 3600)')
 .replace('(seconds / 60)','Math.floor(seconds / 60)')
 .replace(/(string|void|bool|uint) (\w+)\(([^)]*)\)/g,(_,type,name,args)=>
    'function '+name+'('+args.replace(/const string &in |C\w+@ |bool |uint64 |uint /g,'')+')')
 .replace(/cast<C\w+>\(([^;]*)\)/g,'$1')
 .replace('dictionary seen;', 'const seen=new Map();seen.Exists=seen.has;seen.Set=seen.set;')
 .replace(/\b(auto|bool|string|uint|Row@|CControlEntry@|CControlLabel@) (?=\w)/g,'let ')
 .replaceAll('!is null','!= null').replaceAll('is null','== null')
 .replaceAll('@entry','entry').replaceAll('@label','label')
 .replaceAll('::','.').replaceAll('.Length','.length').replaceAll('.SubStr(','.slice(')
 .replaceAll('.ToLower()', '.toLowerCase()').replaceAll('.Contains(','.includes(')
 .replaceAll('.EndsWith(','.endsWith(').replaceAll('.StartsWith(','.startsWith(')
 .replaceAll('.Find(','.indexOf(').replaceAll('.InsertLast(','.push(')
 .replaceAll('.Split(','.split(').replaceAll('.Replace(','.replaceAll(')
 .replaceAll('.Resize(0)', '.length=0').replaceAll('.Resize(7)', '.length=7')
 .replaceAll('matches.SortAsc()', 'matches.sort((a,b)=>b.stats[0]-a.stats[0])')
 .replaceAll('.Reverse()', '.reverse()');
assert.doesNotMatch(code,/IO\.|ProfileReader|\.Gbx/);
const entry={IdName:'Entry11',Style:5,IsHiddenExternal:false};
const col={IdName:'FrameRowTotal', Childs:[entry], ChildsRelativeLocations:[{tx:1,ty:2,tz:3}],
    AddLabel(IdName,pos,Label,Style){const c={IdName,pos,Label,Style};this.Childs.push(c);return c},
    RemoveControl(c){this.Childs.splice(this.Childs.indexOf(c),1)}};
const stats={TotalTimeInEditChallenge:2147483};
const app={LoadedManiaTitle:{TitleId:'TMTest'},CurrentProfile:{ProfileName:'synthetic',GameStats:stats},
    MenuManager:{Menus:{CurrentFrame:{IdName:'FrameStatistics',Childs:[col]}}}};
const ctx=vm.createContext({GetApp:()=>app,vec3:(...v)=>v,string:String,uint:Math.trunc,owner:'synthetic',
    environments:['All','Valley','Canyon'],active:'TMTest@nadeo',packs:['TMTest@nadeo'],rows:[],matches:[],
    Text:{StripFormatCodes:s=>s},Row:()=>({stats:[]}),print:()=>{},titles:[],entries:[],ids:[],written:0});
vm.runInContext(code,ctx);
assert.equal(ctx.HoursMinutes(3600),'1:00');
assert.equal(ctx.HoursMinutes(4294967295),'1193046:28');
assert.equal(ctx.Clock(360001),'100:00:01');
ctx.Refresh();assert.equal(col.Childs.length,1);
stats.TotalTimeInEditChallenge++;
app.LoadedManiaTitle.TitleId='SMTest';ctx.Refresh();assert.equal(col.Childs.length,1);
app.LoadedManiaTitle.TitleId='TMTest';ctx.Refresh();ctx.Refresh();
assert.equal(col.Childs.length,2);assert.equal(entry.IsHiddenExternal,true);
assert.equal(col.Childs[1].Label,'596:31');assert.equal(col.Childs[1].Style,5);
stats.TotalTimeInEditChallenge=3600000;ctx.Refresh();assert.equal(col.Childs[1].Label,'1000:00');
ctx.OnDestroyed();assert.equal(col.Childs.length,1);assert.equal(entry.IsHiddenExternal,false);
assert.ok(ctx.SamePlayer());app.CurrentProfile=null;assert.equal(ctx.SamePlayer(),false);

// Exercise the actual chunk offsets. Synthetic text and ID fields are stubbed.
// No disk profile parsing. Data starts at byte 40 after 3 header words.
ctx.body=Buffer.alloc(104);
ctx.TextField=()=>ctx.pos===8?'TMTest@nadeo':'Hill';
const fields=['synthetic-map','Valley','Builder'];ctx.Ident=()=>fields.shift();
for(const [offset,value] of [[24,76],[28,2],[32,1],[36,3],[44,90],[48,55],[60,30],[84,5],[88,7],[92,4]])
    ctx.body.writeUInt32LE(value,offset);
ctx.Chunk(16,0);
assert.deepEqual(ctx.entries[0].stats,[85,55,30,5,90,7,4]);
ctx.body.writeUInt32LE(10001,32);assert.throws(()=>ctx.Chunk(16,0),/Invalid profile data/);
ctx.rows=[ctx.entries[0],{uid:'synthetic-map',title:'Other',environment:'Valley',search:'hill',stats:[0,0,0,6,6,1,0]},
    {uid:'empty',title:'Other',environment:'Canyon',search:'empty',stats:[0,0,0,0,0,0,0]}];
ctx.Reset();assert.equal(ctx.matches.length,1);
ctx.pack='All packs';ctx.Filter();
assert.deepEqual([ctx.matches.length,ctx.uniqueMaps,ctx.driving,ctx.edited,ctx.resetCount,ctx.finishCount],[3,2,85,11,8,4]);
for(const [mode,count] of [[0,1],[1,3],[2,1],[3,1]]){ctx.mode=mode;ctx.Filter();assert.equal(ctx.matches.length,count)}
ctx.mode=1;ctx.env='Valley';ctx.Filter();assert.equal(ctx.matches.length,2);
ctx.query='BUILDER';ctx.Filter();assert.equal(ctx.matches.length,1);
ctx.query='';ctx.pack='Official titles';ctx.Filter();assert.equal(ctx.matches.length,1);
console.log('PASS TM2 mock statistics, overflow, refresh, unload, player switch, map counters, filters and totals');
