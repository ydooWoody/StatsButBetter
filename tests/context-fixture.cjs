// Synthetic demonstration ONLY. No file, network, profile or arbitrary input API.
// Assumes a trusted, already isolated binary chunk stream, never a GBX container.
// See Turbo-Testing.md. Labels are invented for this test, not verified Turbo names.
const assert=require('node:assert/strict');
const TIME=0x031cc004, PB=0x031cc006, SKIP=0x534b4950, END=0xfacade01;
const join=(...parts)=>Buffer.concat(parts);
function u(n){const b=Buffer.alloc(4); b.writeUInt32LE(n); return b;}
const word=s=>join(u(s.length),Buffer.from(s));
const frame=(id,body)=>join(u(id),u(SKIP),u(body.length),body);
const a=word('TestMode'), title=word('TestTitle'), map=word('TestMap');
const inline=0x40000000;
const time=join(u(1),u(1),a,u(93),u(120));
const pb=join(u(1),u(1),u(3),u(inline),title,u(inline),map,u(34567));
const guard=frame(0x031cc002,Buffer.alloc(32));
let touched=false;
function demo(stream,compressed=false){
    let p=0,end=stream.length,seen=new Set(),result={};
    function requireSafe(ok){if(!ok) throw Error('Unsupported synthetic layout');}
    function take(n){
        requireSafe(n>=0 && p+n<=end);
        if(p<guard.length && p+n>12){ touched=true;requireSafe(false); }
        const slice=stream.subarray(p,p+n);p+=n;return slice;
    }
    const num=()=>take(4).readUInt32LE();
    function exact(w){requireSafe(take(w.length).equals(w));}
    requireSafe(!compressed && end<=4096);
    while(true){
        const id=num();
        if(id===END) break;
        requireSafe(!seen.has(id) && num()===SKIP);
        seen.add(id);
        const size=num();
        requireSafe(size<=1024 && size<=end-p);
        if(id!==TIME && id!==PB){p+=size;continue;}
        end=p+size;
        requireSafe(num()===1 && num()===1); // only a single v1 row in each test
        if(id===TIME){
            exact(a);
            result.modeSeconds=num();
            result.playSeconds=num();
        }else{
            requireSafe(num()===3 && num()===inline);
            exact(title);
            requireSafe(num()===inline);
            exact(map);
            const t=num();
            requireSafe(t>0 && t<0x7fffffff);
            result.bestMs=t;
        }
        requireSafe(p===end);
        end=stream.length;
    }
    requireSafe(p===end && seen.has(TIME) && seen.has(PB));
    return result;
}
const fixture=(t,b)=>join(guard,frame(TIME,t),frame(PB,b),u(END));
const good=fixture(time,pb);
const ok=demo(good);
assert.ok(ok.modeSeconds===93 && ok.playSeconds===120 && ok.bestMs===34567);
function reject(b,compressed=false){
    assert.throws(()=>demo(b,compressed),/Unsupported synthetic layout/);
}
reject(good,true);
reject(fixture(join(u(2),time.subarray(4)),pb));
reject(fixture(time,join(u(2),pb.subarray(4))));
reject(fixture(join(u(1),u(10000)),pb));
reject(fixture(join(u(1),u(1),word('OtherMode'),u(1),u(1)),pb));
reject(fixture(time,join(pb.subarray(0,12),u(inline+1),pb.subarray(16))));
reject(fixture(time,join(pb,u(1))));
reject(join(guard,frame(TIME,time),frame(TIME,time),frame(PB,pb),u(END)));
reject(join(guard,u(TIME),u(0),u(4)));
reject(join(guard,u(PB),u(SKIP),u(0xffffffff)));
reject(join(good,u(0)));
for(let n=0;n<good.length;n++) reject(good.subarray(0,n));
assert.ok(!touched);
console.log('PASS synthetic v1 fields, guarded skip, malformed and unsupported cases');
