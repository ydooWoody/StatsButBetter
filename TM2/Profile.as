// Read only the current user's saved ManiaPlanet profile. No files are written.
namespace History {
    class ProfileReader {
        Row@[] entries;
        string[] titles;
        MemoryBuffer@ input;
        uint8[] body;
        uint pos, limit, written;
        string[] ids;

        void Require(bool ok) {
            if (!ok) { print("Unexpected data at "+pos+" out "+written+" limit "+limit+" rows "+entries.Length); throw("Invalid profile data"); }
        }
        uint Byte() {
            Require(pos<limit);
            pos++;
            return input.ReadUInt8();
        }
        uint Length(uint base) {
            uint n=Byte();
            while(n==0) { base+=255; Require(base<=body.Length); n=Byte(); }
            return base+n;
        }
        void Literal(uint count) {
            Require(count<=limit-pos && count<=body.Length-written);
            for(uint i=0;i<count;i++) {
                body[written++]=input.ReadUInt8();
                if((i&32767)==32767) yield();
            }
            pos+=count;
        }
        // LZO1X token stream. Matches may overlap their own output.
        void Unpack() {
            uint token=Byte(), state=0, nextYield=32768;
            if(token>17) {
                uint initial=token-17;
                Literal(initial); state=initial<4?initial:4;
                token=Byte();
            }
            while(true) {
                if(written>=nextYield) { yield(); nextYield=written+32768; }
                uint distance=0,count=0,tail=token&3;
                if(token<16 && state==0) {
                    Literal((token==0?Length(15):token)+3);
                    state=4;token=Byte();continue;
                }
                if(token>=64) {
                    count=(token>>5)+1;
                    distance=1+((token>>2)&7)+(Byte()<<3);
                } else if(token>=16) {
                    bool far=token<32;
                    count=token&(far?7:31);
                    if(count==0) count=Length(far?7:31);
                    count+=2;
                    uint low=Byte(), high=Byte();
                    tail=low&3;
                    distance=(low>>2)+(high<<6);
                    if(far) {
                        distance+=(token&8)<<11;
                        if(distance==0) { Require(count==3 && written==body.Length && pos==limit); return; }
                        distance+=16384;
                    } else distance++;
                } else {
                    count=state==4?3:2;
                    distance=(state==4?2049:1)+(token>>2)+(Byte()<<2);
                }
                Require(distance<=written && count<=body.Length-written);
                for(uint i=0;i<count;i++) {
                    body[written]=body[written-distance]; written++;
                    if((i&32767)==32767) yield();
                }
                Literal(tail);state=tail;token=Byte();
            }
        }
        uint Word(uint at) {
            Require(at<=limit && limit-at>=4);
            return uint(body[at]) | (uint(body[at+1])<<8) | (uint(body[at+2])<<16) | (uint(body[at+3])<<24);
        }
        uint Next() { uint n=Word(pos);pos+=4;return n; }
        string TextField() {
            uint len=Next(); Require(len<65536 && len<=limit-pos);
            string result=" ";
            while(uint(result.Length)<len) result+=result;
            for(uint i=0;i<len;i++) result[i]=body[pos++];
            return result.SubStr(0,len);
        }
        string Ident() {
            uint tag=Next();
            if(tag==0xffffffff) return "";
            if(tag<0x40000000) return ""+tag;
            uint refIndex=tag&0x3fffffff;
            if(refIndex==0) {string value=TextField(); ids.InsertLast(value);return value;}
            Require(refIndex<=ids.Length);
            return ids[refIndex-1];
        }
        void Chunk(uint header,uint start) {
            limit=body.Length;
            pos=start+4;
            uint skip=Next(); Require(skip<=16); pos+=skip;
            string title=TextField();
            pos=header+8;
            uint size=Next(); Require(size<=limit-pos);
            limit=pos+size;
            Require(Next()==2);
            uint count=Next(); Require(count<=10000);
            if(count>0 || pos<limit) Require(Next()==3);
            ids.Resize(0);
            for(uint j=0;j<count;j++) {
                Row@ r=Row();
                r.title=title; r.uid=Ident();
                string envCode=Ident();
                r.author=Ident();
                string display=TextField();
                // Some map names start with a UTF-8 BOM that renders as a question mark.
                if(display.Length>=3 && display[0]==239 && display[1]==187 && display[2]==191)
                    display=display.SubStr(3);
                auto parts=display.Split(" / $<");
                string mapName=parts[0];
                for(uint k=1;k+2<parts.Length;k++) mapName+=" / $<"+parts[k];
                r.name=Text::StripFormatCodes(mapName);
                r.environment=parts.Length>=3?Text::StripFormatCodes(parts[parts.Length-1]):envCode;
                r.environment=r.environment.Replace("$>","");
                r.name=r.name.Replace("$<","").Replace("$>","");
                if (r.name.Length==0) r.name="Unnamed map";
                r.sortName=r.name.ToLower();
                r.search=(r.name+" "+r.author+" "+r.uid).ToLower();
                r.stats.Resize(7);
                r.stats[1]=Word(pos+8); r.stats[2]=Word(pos+20);
                r.stats[0]=r.stats[1]+r.stats[2];
                r.stats[3]=Word(pos+44);r.stats[4]=Word(pos+4);
                r.stats[5]=Word(pos+48);r.stats[6]=Word(pos+52);
                uint extra=Word(pos+60);pos+=64;
                Require(extra<=(limit-pos)/52);pos+=52*extra;
                entries.InsertLast(r);
            }
            Require(pos==limit);
            if(titles.Find(title)<0) titles.InsertLast(title);
            limit=body.Length;
        }
        void Read(const string &in path) {
            IO::File f(path,IO::FileMode::Read);
            Require(f.Size()>30 && f.Size()<67108864);
            @input=f.Read(f.Size()); f.Close();
            Require(input.ReadString(3)=="GBX");
            input.Seek(7); uint compression=input.ReadUInt8();
            input.Seek(13); uint header=input.ReadUInt32();
            limit=input.GetSize();Require(header<=limit-25);
            input.Seek(21+header); Require(input.ReadUInt32()==0);
            pos=25+header;
            if(compression==67) {
                Require(limit-pos>=8);
                uint size=input.ReadUInt32(), compressed=input.ReadUInt32(); pos+=8;
                Require(size>0 && size<=67108864 && compressed==limit-pos);
                body.Resize(size);Unpack();
            } else {Require(compression==85);body.Resize(limit-pos);Literal(limit-pos);}
            @input=null;

            limit=body.Length;uint start=0;
            for(uint i=0;i+12<=body.Length;i++) {
                if((i&32767)==0) yield();
                if(body[i]>1 || body[i+1]!=128 || body[i+2]!=20 || body[i+3]!=3) continue;
                if(body[i]==0 && Word(i+4)!=0x534b4950) start=i;
                if(body[i]==1 && Word(i+4)==0x534b4950 && start>0) {
                    Chunk(i,start);i=pos-1;start=0;yield();
                }
            }
        }
    }
}
