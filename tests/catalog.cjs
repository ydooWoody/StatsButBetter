// Optional offline integration check. Point only at your trusted slopMarket source checkout.
// Run its own catalog tests against in-memory copies. No real installer or network.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm');
const assert=require('node:assert/strict');
const root=path.resolve(process.argv[2]||'../slopMarket');
const load=f=>fs.readFileSync(path.join(root,f),'utf8');
const row=JSON.parse(fs.readFileSync('tests/catalog-row.json','utf8'));
const manifest=fs.readFileSync('info.toml','utf8');
const id=manifest.match(/^module = "(.+)"$/m)[1];
assert.equal(row.repo,id);
assert.equal(row.title,manifest.match(/^name = "(.+)"$/m)[1]);
assert.equal(row.game,'both');
assert.equal(row.versionAfter,undefined);
assert.equal(row.id,undefined);
assert.deepEqual(row.conflicts,['StatsButBetter-Turbo','StatsButBetterTurbo','StatsButBetter-Turbo-local']);
const fixture={};
for(const f of ['Catalog.json','CatalogV2.json']){
    const registry=JSON.parse(load('plugin/'+f));
    const others=registry.packages.filter(r=>r.repo!==id);
    assert.ok(others.length<registry.packages.length);
    registry.packages=[...others,row];
    for(const game of ['tm2','turbo']){
        const rows=registry.packages.filter(r=>r.game==='both'||r.game===game);
        assert.equal(rows.filter(r=>(r.id||r.repo)===id).length,1);
        assert.equal(rows.filter(r=>row.conflicts.includes(r.id||r.repo)).length,0);
    }
    fixture[f]=JSON.stringify(registry);
}
const pages=JSON.parse(load('plugin/Pages.json'));
pages[id]=fs.readFileSync('SLOPMARKET.md','utf8');
fixture['Pages.json']=JSON.stringify(pages);
for(const f of ['Registry.as','Main.as'])fixture[f]=load('plugin/'+f);
const fakeFS={readFileSync(file){
    const name=path.basename(file);
    assert.ok(Object.hasOwn(fixture,name),name);
    return fixture[name];
}};
vm.runInNewContext(load('TestCatalog.cjs'),{
    Buffer, __dirname:root, require(mod){
        if(mod==='node:fs')return fakeFS;
        if(mod==='node:assert/strict')return assert;
        throw Error('Unknown test dependency '+mod);
    }
},{timeout:5000});
console.log('PASS proposed unified row, conflicts and slopMarket catalog tests with in-memory fixtures');
