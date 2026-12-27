// Run with node tests/turbo.cjs from StatsButBetter. Exercises a subset of
// AngelScript as JS against synthetic Turbo calls. Does not check API bindings.
const scripts=require('./target.cjs').target('TURBO');
const assert = require('node:assert/strict');
const vm = require('node:vm');
const main = scripts['Turbo/Main.as'];
const ui = scripts['Turbo/Window.as'];
function translate(s) {
    return s.replace(/Track@\[\] board\(200\);/g,'let board=Array(200).fill(null);')
        .replace('Track@[] extras;', 'let extras=[];')
        .replace('uint[] counts(5);','let counts=Array(5).fill(0);')
        .replace(/(void|bool|uint|string) (\w+)\(([^)]*)\)\s*\{/g,
            (_,type,name,args)=>'function '+name+'('+args.replace(/const string &in |Track@ |CTrackMania@ |bool |uint64 |uint /g,'')+'){')
        .replace(/cast<CTrackMania>\(GetApp\(\)\)/g,'app')
        .replace(/(auto|Track@|uint64|uint|int|bool|string|float) (?=\w)/g,'let ')
        .replace(/@/g,'').replaceAll(' is user',' === user').replaceAll('!is null','!== null').replaceAll(' is null',' === null')
        .replaceAll('label[k]','label.charCodeAt(k)').replaceAll('.Length','.length')
        .replaceAll('.InsertLast(','.push(').replaceAll('.Resize(0)','.length=0')
        .replaceAll('.StartsWith(','.startsWith(').replaceAll('.ToLower()', '.toLowerCase()')
        .replaceAll('.Contains(','.includes(').replaceAll('filtered.SortAsc();','')
        .replaceAll('::','.').replace(/(\d)f\b/g,'$1').replace('while(true)', 'for(let step=0;step<1;step++)');
}
const maps = Array.from({length:200},(_,i)=>({
    NameForUi:String(i+1).padStart(3,'0'), MapUid:'map'+i, CollectionName:i%2?'Valley':'Canyon',
    TMObjective_AuthorTime:30000, TMObjective_GoldTime:32000,
    TMObjective_SilverTime:34000, TMObjective_BronzeTime:36000
}));
const pb = [30000,32000,34000,36000,37001,30123,0xffffffff,31000];
maps[7].TMObjective_GoldTime=0;
const menu = {DataMgr:{Maps:maps},ScoreMgr:{
    ScoreStatus_GetLocalStatus:()=>3, Campaign_GetMapRecord:(_,uid)=>pb[uid.slice(3)]??0
}};
const player = {Value:1};
const users = {MainUser:{Id:player},MainUserLogged:true,Users:[]};
const app = {UserManagerScript:users,CurrentPlayground:null,
    MenuManager:{MenuCustom_CurrentManiaApp:menu},
    AchievementsScriptManager:{Stats:[
        {UserId:player,StatDesc:{DisplayName:'AwesomeDriftCount'},Value:42},
        {UserId:player,StatDesc:{DisplayName:'Unknown'},get Value(){throw Error('unexpected read')}},
        {UserId:{Value:2},StatDesc:{DisplayName:'GoldMedalsCount'},Value:1}
    ]}};
const output=[];
const stats=new Map();
stats.Set=stats.set; stats.DeleteAll=stats.clear;
const installed=new Map();
const context=vm.createContext({app,stats,Meta:{GetPluginFromID:id=>installed.get(id)??null},CGameScoreAndLeaderBoardManagerScript:{ELocalScoreStatus:{Loaded:3}}, Track:()=>({}), sleep:()=>{},Time:{Now:1,Format:String},
    UI:{MenuItem:()=>true, Text:s=>output.push(s),TextDisabled:s=>output.push(s),
        TextWrapped:s=>output.push(s),PushStyleColor:()=>{},PopStyleColor:()=>{},Col:{}},
    Text:{Format:(_,n)=>n.toFixed(3)},vec4:()=>{},string:String,int:Number,uint:Math.trunc,float:Number,
    preferSTM:true,superTimes:[],visible:false,tracks:[],filtered:[],vr:false,page:0,query:'',environment:'All',envs:['All','Canyon','Valley'],
    series:['White'],tiers:['None','Bronze','Silver','Gold','Trackmaster']});
const source=main.slice(main.indexOf('bool UseSTM()'),main.indexOf('uint Goal('))+
    main.slice(main.indexOf('uint Goal('),main.indexOf('class Track')).replace('const Track@','Track@')+
    main.slice(main.indexOf('void Filter()'))+
    ui.slice(ui.indexOf('uint Objective'),ui.indexOf('void TargetControls()'))+
    ui.slice(ui.indexOf('void RenderMenu'),ui.indexOf('void Render()'));
vm.runInContext(translate(source),context);
maps.reverse();
maps.splice(2,0,{NameForUi:'Other',MapUid:'extra'},null,{...maps[0],NameForUi:'VR_01',MapUid:'vr'});
users.Users=[users.MainUser];
context.RenderMenu();
assert.doesNotMatch(main,/CurrentProfile|GameStats/);
assert.equal(context.visible,true);
assert.equal(context.tracks.length,201);
assert.equal(context.filtered.length,200);
assert.deepEqual([...stats],[['AwesomeDriftCount',42]]);
context.Progress();
assert.match(output.join('\n'),/PBs  7 \/ 200.*No PB  193.*RTM met  1.*1s  2/);
assert.match(output.join('\n'),/None  1.*Bronze  1.*Silver  1.*Gold  2.*RTM  1/);
assert.match(output.join('\n'),/Closest RTM    #006.*Save 0.123 s/);
assert.match(output.join('\n'),/Incomplete regular medal times on 1/);
assert.equal(context.CombinedTime(3600007),"1:00:00.007");
context.UI.TableNextRow=()=>{};
context.UI.TableNextColumn=()=>{};
function row(...args) {
    output.length=0;
    context.BreakdownRow(...args);
    return [...output];
}
assert.deepEqual(row('Campaign','',1,200,false),['Campaign','7 / 200','0:03:50.124','3','1','006   +0.123 s']);
assert.deepEqual(row('Canyon','Canyon',1,200,false),['Canyon','3 / 100','0:01:41.001','1','1','003   +4.000 s']);
assert.deepEqual(row('VR','',201,240,true),['VR','0 / 1','-','-','-','-']);
// Test every map lookup against a shuffled native board, without a real profile.
const snapshot=main.match(/const uint\[\] superTimes=\{([^}]+)\}/)[1]
    .replace(/\/\/[^\n]*/g,'').split(',').map(Number);
context.superTimes=snapshot;
const originalPB=pb.slice();
for(let i=0;i<200;i++)pb[i]=snapshot[i]-1;
context.Refresh();
assert.equal(row('Campaign','',1,200,false)[4],'200');
for(let i=0;i<200;i++)assert.equal(context.Goal(context.tracks[i]),snapshot[i]);
for(const n of [2,26,58,86,127,163]){
    pb[n-1]=snapshot[n-1]+1;
    context.Refresh();
    const result=row('Campaign','',1,200,false);
    assert.equal(result[4],'199');
    assert.equal(result[5],String(n).padStart(3,'0')+'   +0.001 s');
    pb[n-1]=snapshot[n-1];
}
context.Refresh();
assert.equal(row('Campaign','',1,200,false)[4],'200');
pb.splice(0,pb.length,...originalPB);
context.superTimes=[];
context.Refresh();
// Distinct Super targets, exact tie, missing PBs, inclusive 100/500/1000 ms boundaries.
context.superTimes=Array(200).fill(28000);
context.superTimes[0]=30000;
context.tracks[1].pb=28100;
context.tracks[2].pb=28500;
context.tracks[3].pb=29000;
output.length=0;context.Progress();
assert.match(output.join(' '),/STM met  1.*0.1s  1.*0.5s  2.*1s  3/);
assert.match(output.join(' '),/Closest STM    #002.*Save 0.100 s/);
assert.equal(row('Campaign','',1,200,false)[5],'002   +0.100 s');
context.vr=true;
assert.equal(context.TargetName(),'RTM');
assert.equal(context.Goal(context.tracks[200]),30000);
context.vr=false;context.preferSTM=false;
assert.equal(context.Goal(context.tracks[1]),30000);
context.preferSTM=true;context.superTimes=[];
assert.equal(context.TargetName(),'RTM');
context.Refresh();
context.tracks[1].pb=29901;
context.tracks[2].pb=29900;
output.length=0;
context.Progress();
assert.match(output.join(' '),/Smallest  001  0 ms.*Largest  003  100 ms.*Under 100 ms  2/);
assert.equal(row('Completed','',1,3,false)[5],'001   Tied');
context.tracks[39].pb=30000;context.tracks[39].hasPB=true;
assert.equal(row('White','',1,40,false)[1],'8 / 40');
assert.equal(row('Green','',41,80,false)[1],'0 / 40');
context.Refresh();
context.vr=true;context.Filter();assert.equal(context.filtered.length,1);
context.vr=false;context.environment='Canyon';context.Filter();assert.equal(context.filtered.length,100);
context.page=2;
pb[5]=29999;context.Time.Now+=5000;context.Main();
assert.equal(context.tracks[5].pb,29999);assert.equal(context.page,2);
maps.push(maps[0]);context.Refresh();assert.equal(context.tracks.length,0);maps.pop();
menu.ScoreMgr.ScoreStatus_GetLocalStatus=()=>1;
context.Refresh();assert.equal(context.tracks.length,0);assert.match(context.message,/local scores/);
menu.ScoreMgr.ScoreStatus_GetLocalStatus=()=>3;context.Refresh();assert.equal(context.tracks.length,201);
users.MainUserLogged=false;context.Refresh();assert.equal(stats.size,0);assert.equal(context.tracks.length,0);
users.MainUserLogged=true;context.Refresh();app.CurrentPlayground={};context.Main();
assert.equal(context.visible,false);assert.equal(context.tracks.length,0);assert.equal(stats.size,0);
assert.doesNotMatch(main+ui,/\b(print|warn|error|trace)\(|Net::|IO::File|Dev::/);
console.log('PASS synthetic menu, board, filters, tiers, gaps, breakdown, refresh, isolation and cleanup');

assert.doesNotMatch(ui,/Draw::Get(?:Width|Height)/);
assert.match(scripts['Main.as'],/Display::GetWidth\(\)/);
assert.match(scripts['Main.as'],/Display::GetHeight\(\)/);

// Exercise the real summary table and dictionary lookups with every allowed key.
const environments=['Canyon','Valley','Lagoon','Stadium'];
const colors=['White','Green','Blue','Red','Black'];
const expected=[
    'TrackmasterMedalsCount','GoldMedalsCount','TryHarderCount',
    'AwesomeDriftCount','AwesomeJumpCount','AwesomeSpeedCount',
    ...environments.map(e=>'DistanceIn'+e),
    ...colors.flatMap(c=>[...environments.map(e=>c+e+'BronzeCount'),c+'SilverCount']),
    'DDriverNewMedals','ArcadeModePlayed','CarCustomCount','RoomsCreatedCount',
    'RandomGenTracksCount','OnlineRacesCompleteCount'
];
assert.equal(new Set(expected).size,41);
const names=key=>JSON.parse('['+main.match(new RegExp('string\\[\\] '+key+'=\\{([^}]+)\\}'))[1]+']');
context.envs=names('envs');context.series=names('series');
assert.deepEqual(context.envs.slice(1),environments);assert.deepEqual(context.series,colors);
context.environment=context.envs[0];
const calls=[];
context.vec2=()=>{};
Object.assign(context.UI,{Dummy(){},Separator(){},TableFlags:{RowBg:1},BeginTable:()=>true,EndTable(){}});
context.lookup=name=>{calls.push(name);return stats.get(name)};
const summary=ui.slice(0,ui.indexOf('uint Objective')).replace(
    'if(!stats.Get(name,n))','n=lookup(name); if(n===undefined)');
vm.runInContext(translate(summary),context);
app.CurrentPlayground=null;
app.AchievementsScriptManager.Stats=[
    ...expected.map((key,i)=>({UserId:player,StatDesc:{DisplayName:key},Value:i})),
    ...['DistanceInUnknown','BlackGoldCount','Unknown'].map(key=>({
        UserId:player,StatDesc:{DisplayName:key},get Value(){throw Error('unexpected read')}
    })),
    {UserId:{Value:2},StatDesc:{DisplayName:expected[0]},get Value(){throw Error('other player')}}
];
context.Refresh();assert.deepEqual([...stats.keys()],expected);
output.length=0;context.Summary();
assert.deepEqual(calls,expected);
assert.deepEqual(output.join(' ').match(/\d+/g).map(Number),expected.map((_,i)=>i));
app.AchievementsScriptManager.Stats.splice(7,1);
context.Refresh();output.length=0;context.Summary();
assert.match(output.join(' '),/Trackmaster\s+0 .*Canyon 6 Valley - Lagoon 8 Stadium 9/);
app.AchievementsScriptManager=null;
context.Refresh();assert.equal(stats.size,0);
for(const name of expected)assert.equal(context.Counter(name),'-');
console.log('PASS 41 Career counters, raw distances, zero vs unavailable, unknown and other-player exclusion');

// A loaded, enabled legacy ID owns its menu until the user migrates.
for(const id of ['StatsButBetter-Turbo','StatsButBetterTurbo','StatsButBetter-Turbo-local']){
    installed.set(id,{Enabled:true});
    context.RenderMenu();assert.equal(context.visible,false);
    installed.get(id).Enabled=false;
    context.RenderMenu();assert.equal(context.visible,true);
    assert.equal(context.tracks.length,201);
    installed.get(id).Enabled=true;
    context.Main();assert.equal(context.visible,false);assert.equal(context.tracks.length,0);
    installed.delete(id);
}
console.log('PASS enabled and disabled legacy ZIP, folder and local build handling');
