// Run node tests/packages.cjs [output directory] after build.ps1.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const {execFileSync}=require('node:child_process');
const {target,entries,read}=require('./target.cjs');
const dir=process.argv[2]||'releases/unified',zip=path.resolve(dir,'StatsButBetter.op');
assert.deepEqual(fs.readdirSync(dir).filter(f=>/\.op$/i.test(f)),['StatsButBetter.op']);
const list=execFileSync('tar',['-tf',zip],{encoding:'utf8'}).trim().split(/\r?\n/);
assert.deepEqual(list.sort(),Object.values(entries).sort());
for(const file of Object.keys(entries))assert.equal(read(file,zip),read(file),file);
for(const game of ['Turbo','TM2'])assert.equal(fs.existsSync(game+'/info.toml'),false);
const manifest=read('info.toml',zip);
assert.match(manifest,/^name = "StatsButBetter"$/m);
assert.match(manifest,/^module = "StatsButBetter"$/m);
assert.match(manifest,/^version = "1\.5\.0"$/m);
assert.doesNotMatch(manifest,/controls_other_plugins|dependencies/);
for(const game of ['MP4','TURBO','UNKNOWN']){
    const code=Object.values(target(game,zip)).join('\n');
    const count=name=>(code.match(new RegExp('void '+name+'\\(\\)','g'))||[]).length;
    for(const name of ['Main','Render']) assert.equal(count(name),game==='UNKNOWN'?0:1);
    assert.equal(count('OnDestroyed'),game==='MP4'?1:0);
    assert.equal(count('RenderMenu'),game==='TURBO'?1:0);
    assert.doesNotMatch(code,/\b(print|warn|error|trace)\(|Net::|Dev::|IO::FileMode::Write|Meta::(?:Un)?LoadPlugin/);
    assert.match(code,/Display::GetWidth\(\)/);
    assert.match(code,/Display::GetHeight\(\)/);
    if(game==='MP4'){
        assert.match(code,/CGameManiaPlanet/);assert.match(code,/FrameStatistics/);
        assert.match(code,/class ProfileReader/);assert.match(code,/IO::FileMode::Read/);
        assert.doesNotMatch(code,/superTimes|Campaign_GetMapRecord|StatsButBetterTurbo|AchievementsScriptManager/);
    }else{
        assert.doesNotMatch(code,/ProfileReader|CurrentProfile|IO::File|Profile\.Gbx|CGameManiaPlanet|FrameStatistics/);
        if(game==='TURBO'){
            assert.match(code,/Campaign_GetMapRecord/);assert.match(code,/superTimes/);
            assert.match(code,/LegacyTurboEnabled\(\)/);
        }
    }
}
console.log('PASS single ZIP, manifest, per-game entry points, privacy and unsupported-target isolation');
for(const suite of ['tm2','turbo','super-targets']){
    execFileSync(process.execPath,['tests/'+suite+'.cjs'],{
        stdio:'inherit',env:{...process.env,STATS_TEST_PACKAGE:zip}
    });
}
console.log('PASS both game mocks exercised the packaged scripts');
