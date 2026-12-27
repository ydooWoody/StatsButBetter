// Run node tests/packages.cjs <directory> with tar available on PATH.
const fs=require('node:fs'), path=require('node:path'), assert=require('node:assert/strict');
const {execFileSync}=require('node:child_process');
const dir=process.argv[2]||'releases/local-check';
const targets=[
    ['TM2','StatsButBetter',['info.toml','Main.as','History.as','Profile.as']],
    ['Turbo','StatsButBetterTurbo',['info.toml','Main.as','Window.as']]
];
for(const [folder,moduleName,files] of targets) {
    const archive=path.join(dir,folder==='TM2'?'StatsButBetter.op':'StatsButBetter-Turbo.op');
    const list=execFileSync('tar',['-tf',archive],{encoding:'utf8'}).trim().split(/\r?\n/);
    assert.deepEqual(list.sort(),[...files].sort(),archive);
    const sources=files.map(file=>{
        const bytes=execFileSync('tar',['-xOf',archive,file]);
        const expected=fs.readFileSync(path.join(folder,file),'utf8').replaceAll('\r\n','\n');
        assert.ok(bytes.equals(Buffer.from(expected)),file+' differs from normalized checkout');
        return bytes.toString('utf8');
    });
    assert.equal(sources[0].match(/^module\s*=\s*"([^"]+)"/m)[1],moduleName);
    const version=sources[0].match(/^version\s*=\s*"([^"]+)"/m)[1];
    assert.equal(version,folder==='TM2'?'1.4.0':'1.1.0');
    const code=sources.slice(1).join('\n');
    for(const entry of ['Main','Render'])
        assert.equal(code.match(new RegExp('void '+entry+'\\(\\)','g'))?.length,1);
    if(folder==='TM2'){
        assert.match(code,/CGameManiaPlanet/);assert.match(code,/FrameStatistics/);
        assert.match(code,/class ProfileReader/);assert.match(code,/void OnDestroyed/);
        assert.doesNotMatch(code,/superTimes|Campaign_GetMapRecord|StatsButBetterTurbo/);
    } else {
        assert.match(code,/Campaign_GetMapRecord/);assert.match(code,/superTimes/);
        assert.doesNotMatch(code,/ProfileReader|CurrentProfile|IO::File|Net::|Profile\.Gbx/);
    }
    console.log('PASS',archive,'manifest, entry points, isolated file list and byte match');
}
