// Run node tests/super-targets.cjs. The snapshot digest is over 200 comma-separated
// decimal milliseconds in #001..#200 order, checked against the sheet with the PC correction for 086.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const main = fs.readFileSync('Turbo/Main.as','utf8').replaceAll('\r','');
const ui = fs.readFileSync('Turbo/Window.as','utf8').replaceAll('\r','');
const times = main.match(/const uint\[\] superTimes=\{([^}]+)\}/)[1]
    .replace(/\/\/[^\n]*/g,'').split(',').map(Number);
assert.equal(times.length,200);
assert.ok(times.every(t=>Number.isInteger(t)&&t>0&&t<0x7fffffff));
assert.equal(require('node:crypto').createHash('sha256').update(times.join(',')).digest('hex'),
    'cd13f9c54483716d4a9e0688673b601410f407d1ed611e5b7d5f4afa88180aa3');
assert.doesNotMatch(main,/Fids::|XML::|Net::|IO::File/);
const script = main.slice(main.indexOf('bool UseSTM()'),main.indexOf('class Track'))+
    main.slice(main.indexOf('bool ValidTime('),main.indexOf('bool AllowedCounter'))+
    ui.slice(ui.indexOf('void TargetControls()'),ui.indexOf('void Campaign()'));
const compare = main.slice(main.indexOf('    int Key()'),main.indexOf('Track@[] tracks'))
    .replace(/(int|bool) (Key|Missing|opCmp)\(([^)]*)\) const/g,
        (_,type,name,args)=>name+'('+(args?'b':'')+')')
    .replace(/(?<!\.)\b(number|pb|hasPB|env|Key|Missing)\b(?!\(.*\) \{)/g,'this.$1')
    .replace(/this\.(Key|Missing)\(\) \{/g,'$1() {');
const code=(script+'\nclass Track {\n'+compare)
    .replace(/(bool|void|uint|string) (\w+)\(([^)]*)\)/g,(_,type,name,args)=>
        'function '+name+'('+args.replace(/const Track@ |const string &in |uint /g,'')+')')
    .replace(/\b(auto|uint|int|bool|string) (?=\w)/g,'let ')
    .replaceAll('::','.').replaceAll('.Length','.length');
let click='',filtered=0;
const ctx=vm.createContext({
    preferSTM:true,vr:false,superTimes:[],sortKey:0,descending:false,tab:0,
    UI:{Button:s=>s===click,SameLine(){},Text(){},TextDisabled(){},IsItemHovered:()=>false,PushStyleColor(){},PopStyleColor(){},Col:{}},
    Filter(){filtered++;},vec2:()=>{},vec4:()=>{},int:Math.trunc
});
vm.runInContext(code+'\nthis.make=()=>new Track();',ctx);
for(const table of [[],times.slice(0,199),[...times,1]]) {
    ctx.superTimes=table;
    assert.equal(ctx.TargetName(),'RTM');
}
click='Closest first';ctx.TargetControls();
assert.equal(ctx.sortKey,5);assert.equal(filtered,1);filtered=0;
ctx.superTimes=times;
assert.equal(ctx.TargetName(),'STM');
function track(number,gap,hasPB=true){
    return Object.assign(ctx.make(),{number,target:22000,isVR:false,pb:times[number-1]+gap,hasPB});
}
for(let i=1;i<=200;i++)assert.equal(ctx.Goal(track(i,0)),times[i-1]);
for(const [id,target] of [[1,32256],[2,34943],[26,21268],[58,36267],[163,41487],
    [86,43018],[127,46802],[200,63776]]) {
    assert.equal(ctx.Goal(track(id,0)),target);
    for(const gap of [-1,0,1])assert.equal(track(id,gap).Key(),gap);
}
const rows=[track(4,-500),track(3,2),track(7,0,false),track(6,0),track(5,100),track(2,2),track(1,-1)];
const sorted=()=>rows.slice().sort((a,b)=>a.opCmp(b)).map(t=>t.number);
assert.deepEqual(sorted(),[2,3,5,6,1,4,7]);
ctx.sortKey=4;assert.deepEqual(sorted(),[4,1,6,2,3,5,7]);
ctx.descending=true;assert.deepEqual(sorted(),[5,2,3,6,1,4,7]);
click='RTM';ctx.TargetControls();
assert.equal(ctx.Goal(rows[0]),22000);assert.equal(ctx.sortKey,5);assert.equal(ctx.descending,false);
assert.equal(filtered,1);
click='STM';ctx.TargetControls();assert.equal(ctx.TargetName(),'STM');
ctx.vr=true;assert.equal(ctx.TargetName(),'RTM');
ctx.vr=false;assert.equal(ctx.TargetName(),'STM');
assert.equal(ctx.Goal({number:201,target:32000,isVR:true}),32000);
console.log('PASS 200 Turbo Center STM targets, exact millisecond boundaries, fallback, toggle, VR and sorting');
