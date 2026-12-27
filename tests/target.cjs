// Test the two Openplanet preprocessor configurations from source or a built ZIP.
// These fixtures intentionally understand only a single whole-file game guard.
const assert=require('node:assert/strict'),fs=require('node:fs');
const {execFileSync}=require('node:child_process');
const entries={
    'info.toml':'info.toml','Main.as':'Main.as',
    'TM2/Main.as':'TM2Main.as','TM2/History.as':'TM2History.as','TM2/Profile.as':'TM2Profile.as',
    'Turbo/Main.as':'TurboMain.as','Turbo/Window.as':'TurboWindow.as'
};
function read(file,zip) {
    assert.ok(Object.hasOwn(entries,file),file);
    return zip ? execFileSync('tar',['-xOf',zip,entries[file]],{encoding:'utf8'}) :
        fs.readFileSync(file,'utf8').replaceAll('\r\n','\n');
}
function target(game,zip=process.env.STATS_TEST_PACKAGE){
    const scripts={};
    for(const file of Object.keys(entries).filter(f=>f.endsWith('.as'))){
        const source=read(file,zip);
        if(file==='Main.as') {
            assert.doesNotMatch(source,/^\s*#/m);
            scripts[file]=source;
            continue;
        }
        const flag=file.startsWith('TM2/')?'MP4':'TURBO';
        const match=source.match(/^#if (MP4|TURBO)\n([\s\S]*?)\n#endif\n$/);
        assert.ok(match,'missing whole-file guard in '+file);
        assert.equal(match[1],flag,file);
        assert.doesNotMatch(match[2],/^\s*#/m,file);
        if(game===flag) scripts[file]=match[2]+'\n';
    }
    return scripts;
}
module.exports={target,entries,read};
