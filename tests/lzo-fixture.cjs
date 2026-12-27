// Bounded GBX v6 / LZO1X index. Keep source offsets, never an expanded body.
// The input callback reads one byte at a time. Literal payloads are skipped by
// offset unless the typed reader asks for a specific byte of a permitted field.
function guard(ok){if(!ok)throw Error('unsupported');}
function indexLzo(byte,size,limit){
    guard(size>0&&size<65536&&limit>0&&limit<65536);
    let p=0,n=0,refs=new Uint32Array(limit);
    function take(){guard(p<size);return byte(p++);}
    function literals(len){
        guard(p+len<=size&&n+len<=limit);
        while(len-->0) refs[n++]=p++;
    }
    function copy(distance,len){
        guard(distance>0&&distance<=n&&n+len<=limit);
        while(len-->0){refs[n]=refs[n-distance];n++;}
    }
    function ext(base){let t;while((t=take())===0){base+=255;guard(base<=limit);}return base+t;}
    function more(){
        const a=take(),b=take();
        return [(a>>2)+(b<<6),a&3];
    }
    function* blocks(){
        let state=0,t=take();
        if(t>17){state=t-17;literals(state);yield n;t=take();}
        for(;;){
            let d=0,len=0,trail=0;
            if(t<16 && state===0){
                state=(t||ext(15))+3;literals(state);yield n;t=take();continue;
            }
            if(t<16){
                d=1+(t>>2)+(take()<<2)+(state>=4?2048:0);
                len=state>=4?3:2;trail=t&3;
            }else if(t>=64){
                d=1+((t>>2)&7)+(take()<<3);len=(t>>5)+1;trail=t&3;
            }else if(t>=32){
                len=((t&31)||ext(31))+2;[d,trail]=more();d++;
            }else{
                len=((t&7)||ext(7))+2;[d,trail]=more();d+=(t&8)<<11;
                if(d===0){guard(len===3&&p===size&&n===limit);return;}
                d+=16384;
            }
            copy(d,len);literals(trail);state=trail;yield n;t=take();
        }
    }
    const iter=blocks();
    return i=>{guard(i>=0&&i<limit);while(i>=n)guard(!iter.next().done);return byte(refs[i]);};
}
function statsOnly(byte,limit){
    let pos=0,end=limit;
    function u(){guard(pos+4<=end);let x=0;for(let i=0;i<4;i++)x+=byte(pos++)*(256**i);return x;}
    const seen=new Set(),out={};
    for(let j=0;j<10;j++){
        const id=u();
        if(id===0xfacade01){guard(pos===limit);return out;}
        guard(id>=0x031cc000&&id<=0x031cc008&&!seen.has(id)&&u()===0x534b4950);
        seen.add(id);
        const length=u();guard(length<=limit-pos);end=pos+length;
        if(id===0x031cc004){
            guard(u()===1);const count=u();guard(count<=256);
            let modes=0,play=0;
            for(let i=0;i<count;i++){
                const length=u();guard(length<=256&&length<=end-pos);pos+=length;
                const modeSeconds=u(),playSeconds=u();
                if(modeSeconds>0)modes++;if(playSeconds>0)play++;
            }
            guard(pos===end);out.contexts=count;out.activeModeRows=modes;out.activePlayRows=play;
        }else if(id===0x031cc006){
            guard(u()===1);const count=u();guard(count<=2000&&count*12<=end-pos);out.pbRows=count;
        }
        pos=end;end=limit;
        if(out.contexts!==undefined&&out.pbRows!==undefined)return out;
    }
    throw Error('unsupported');
}
const assert=require('node:assert/strict');
const u=x=>{const b=Buffer.alloc(4);b.writeUInt32LE(x);return b};
const join=(...b)=>Buffer.concat(b);
const chunk=(id,...parts)=>join(u(0x031cc000+id),u(0x534b4950),u(join(...parts).length),...parts);
const body=join(chunk(0,Buffer.alloc(32)),chunk(4,u(1),u(1),u(5),Buffer.alloc(5),u(4),u(10)),chunk(6,u(1),u(1),Buffer.alloc(12)),u(0xfacade01));
const stream=join(Buffer.from([17+body.length]),body,Buffer.from([17,0,0]));
let forbidden=false;
function testByte(i){
    if((i>=13&&i<45)||(i>=69&&i<74)||i>=102)forbidden=true;
    return stream[i];
}
assert.deepEqual(statsOnly(indexLzo(testByte,stream.length,body.length),body.length),{contexts:1,activeModeRows:1,activePlayRows:1,pbRows:1});
assert.equal(forbidden,false);
const m=Buffer.from([21,1,2,3,4,108,0,17,0,0]);
const read=indexLzo(i=>m[i],m.length,8);
assert.deepEqual(Array.from({length:8},(_,i)=>read(i)),[1,2,3,4,1,2,3,4]);
assert.throws(()=>statsOnly(i=>i===56?2:body[i],body.length));
assert.throws(()=>statsOnly(i=>body[i],20));
assert.throws(()=>indexLzo(i=>m[i],3,8)(0));
console.log('PASS bounded LZO literal skip, offset references, field isolation and malformed input');
