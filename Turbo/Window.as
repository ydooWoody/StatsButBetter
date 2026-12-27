#if TURBO
string Counter(const string &in name){
    uint n;
    if(!stats.Get(name,n))return "-";
    return ""+n;
}
void Summary(){
    UI::Text("TURBO    /    ACHIEVEMENT COUNTERS");
    UI::Separator();
    UI::Text("Trackmaster     "+Counter("TrackmasterMedalsCount")+"       Gold     "+Counter("GoldMedalsCount")+"       Try Harder     "+Counter("TryHarderCount"));
    UI::Text("Awesome drifts     "+Counter("AwesomeDriftCount")+"       Jumps     "+Counter("AwesomeJumpCount")+"       Speed     "+Counter("AwesomeSpeedCount"));
    UI::Dummy(vec2(0,10));
    UI::Text("DISTANCE    /    RAW GAME COUNTERS");
    if(UI::BeginTable("distance",4,UI::TableFlags::RowBg)){
        for(uint i=1;i<envs.Length;i++){
            UI::TableNextColumn();UI::Text(envs[i]);
            UI::Text(Counter("DistanceIn"+envs[i]));
        }
        UI::EndTable();
    }
    UI::Dummy(vec2(0,12));
    UI::Text("CAMPAIGN    /    BRONZE BY ENVIRONMENT AND SILVER BY SERIES");
    if(UI::BeginTable("series",6,UI::TableFlags::RowBg)){
        UI::TableNextColumn();UI::TextDisabled("SERIES");
        for(uint i=1;i<envs.Length;i++){UI::TableNextColumn();UI::TextDisabled(envs[i]);}
        UI::TableNextColumn();UI::TextDisabled("SILVER");
        for(uint j=0;j<series.Length;j++){
            UI::TableNextRow();UI::TableNextColumn();UI::Text(series[j]);
            for(uint i=1;i<envs.Length;i++){UI::TableNextColumn();UI::Text(Counter(series[j]+envs[i]+"BronzeCount"));}
            UI::TableNextColumn();UI::Text(Counter(series[j]+"SilverCount"));
        }
        UI::EndTable();
    }
    UI::Dummy(vec2(0,10));
    UI::Text("Double Driver medals   "+Counter("DDriverNewMedals")+"      Arcade   "+Counter("ArcadeModePlayed")+"      Customizations   "+Counter("CarCustomCount"));
    UI::Text("Rooms created   "+Counter("RoomsCreatedCount")+"      Random tracks   "+Counter("RandomGenTracksCount")+"      Online races   "+Counter("OnlineRacesCompleteCount"));
    UI::TextDisabled("A dash means Turbo did not return a counter.");
}


uint Objective(Track@ t, uint level) {
    if(level==1) return t.bronze;
    if(level==2) return t.silver;
    if(level==3) return t.gold;
    return t.target;
}

void Progress() {
    uint[] counts(5);
    uint unknown=0, close=0, half=0, tenth=0, gap=0, earned=0;
    Track@ tight=null;
    Track@ wide=null;
    uint narrow=0, largest=0, underTenth=0;
    Track@ best=null;
    for(uint i=0;i<filtered.Length;i++) {
        auto t=filtered[i];
        if(!t.hasPB) continue;
        // Regular medal tiers are separate from the Super Solo comparison.
        if(ValidTime(t.target) && ValidTime(t.bronze) &&
           t.target<=t.gold && t.gold<=t.silver && t.silver<=t.bronze) {
            uint level=0;
            while(level<4 && t.pb<=Objective(t,level+1)) level++;
            counts[level]++;
        } else unknown++;
        uint goal=Goal(t);
        if(!ValidTime(goal)) continue;
        if(t.pb<=goal) {
            earned++;
            uint margin=goal-t.pb;
            if(margin<100) underTenth++;
            if(tight is null || margin<narrow || (margin==narrow && t.number<tight.number)) {
                @tight=t; narrow=margin;
            }
            if(wide is null || margin>largest || (margin==largest && t.number<wide.number)) {
                @wide=t; largest=margin;
            }
            continue;
        }
        uint delta=t.pb-goal;
        if(delta<=1000) close++;
        if(delta<=500) half++;
        if(delta<=100) tenth++;
        if(best is null || delta<gap || (delta==gap && t.number<best.number)) {
            @best=t;
            gap=delta;
        }
    }
    string kind=TargetName();
    UI::Text("PBs  "+records+" / "+filtered.Length+"     No PB  "+(filtered.Length-records)
        +"     "+kind+" met  "+earned+"     Still to beat within 0.1s  "+tenth+"    0.5s  "+half+"    1s  "+close);
    if(best !is null) {
        UI::PushStyleColor(UI::Col::Text,vec4(1,.84,.24,1));
        UI::TextWrapped("Closest "+kind+"    #"+best.name+"  /  "+best.env+"     PB  "+Time::Format(best.pb)
            +"     Target  "+Time::Format(Goal(best))+"     Save "+Text::Format("%.3f",float(gap)*.001f)+" s");
        UI::PopStyleColor();
    }
    if(tight !is null) {
        UI::TextWrapped(kind+" margins    |    Smallest  "+tight.name+"  "+narrow+" ms"
            +"    Largest  "+wide.name+"  "+largest+" ms    Under 100 ms  "+underTenth);
    }
    UI::TextDisabled("Regular tiers    |    None  "+counts[0]+"    Bronze  "+counts[1]
        +"    Silver  "+counts[2]+"    Gold  "+counts[3]+"    RTM  "+counts[4]);
    if(unknown>0) UI::TextDisabled("Incomplete regular medal times on "+unknown+" PBs. Excluded from tiers.");
}

string CombinedTime(uint64 ms) {
    uint minutes=uint((ms/60000)%60);
    uint seconds=uint((ms/1000)%60);
    uint fraction=uint(ms%1000);
    return ""+uint(ms/3600000)+(minutes<10?":0":":")+minutes
        +(seconds<10?":0":":")+seconds+(fraction<10?".00":fraction<100?".0":".")+fraction;
}

// Whole-board results, independent of the search and environment filters.
void BreakdownRow(const string &in label, const string &in env, uint first, uint last, bool onlyVR) {
    uint total=0, played=0, matched=0, golds=0, goldTimes=0, masters=0, gap=0;
    uint64 sum=0;
    Track@ tightest=null;
    uint margin=0;
    Track@ nearest=null;
    for(uint i=0;i<tracks.Length;i++) {
        auto t=tracks[i];
        if(t.isVR!=onlyVR || t.number<first || t.number>last || (env!="" && t.env!=env)) continue;
        total++;
        if(!t.hasPB) continue;
        played++;
        sum+=t.pb;
        if(ValidTime(t.gold) && ValidTime(t.target) && t.target<=t.gold) {
            goldTimes++;
            if(t.pb<=t.gold) golds++;
        }
        if(onlyVR && UseSTM()) continue;
        uint goal=Goal(t);
        if(!ValidTime(goal)) continue;
        matched++;
        if(t.pb<=goal) {
            masters++;
            if(tightest is null || goal-t.pb<margin) {
                @tightest=t;
                margin=goal-t.pb;
            }
            continue;
        }
        uint delta=t.pb-goal;
        if(nearest is null || delta<gap) { @nearest=t;gap=delta; }
    }
    UI::TableNextRow();
    UI::TableNextColumn();UI::Text(label);
    UI::TableNextColumn();UI::Text(""+played+" / "+total);
    UI::TableNextColumn();UI::Text(played==0?"-":CombinedTime(sum));
    UI::TableNextColumn();UI::Text(goldTimes==0?"-":""+golds);
    UI::TableNextColumn();UI::Text(matched==0?"-":""+masters);
    UI::TableNextColumn();
    if(nearest is null && tightest !is null) UI::Text(tightest.name+"   "+(margin==0?"Tied":""+margin+" ms ahead"));
    else if(nearest is null) UI::TextDisabled("-");
    else UI::Text(nearest.name+"   +"+Text::Format("%.3f",float(gap)*.001f)+" s");
}

void Breakdown() {
    if(tracks.Length==0) return;
    UI::Text("FULL BOARD    /    PERSONAL BESTS");
    if(UI::BeginTable("pbGroups",6,UI::TableFlags::RowBg)) {
        UI::TableNextColumn();UI::TextDisabled("GROUP");
        UI::TableNextColumn();UI::TextDisabled("PBs");
        UI::TableNextColumn();UI::TextDisabled("SUM OF PBs");
        UI::TableNextColumn();UI::TextDisabled("GOLD OR BETTER");
        UI::TableNextColumn();UI::TextDisabled(TargetName()+" MET");
        UI::TableNextColumn();UI::TextDisabled("CLOSEST "+TargetName());
        BreakdownRow("Campaign","",1,200,false);
        for(uint i=1;i<envs.Length;i++) BreakdownRow(envs[i],envs[i],1,200,false);
        for(uint j=0;j<series.Length;j++) BreakdownRow(series[j],"",1+j*40,40+j*40,false);
        if(tracks.Length>200) BreakdownRow("VR","",201,240,true);
        UI::EndTable();
    }
    UI::TextWrapped("Sum of PBs adds one fastest recorded run per track. It excludes attempts and time in menus.");
    UI::TextWrapped("Closest "+TargetName()+" shows the smallest gap to beat, or the narrowest margin when all valid PBs qualify.");
    UI::TextWrapped("Gold uses regular medal times. VR has no STM targets. Counts compare PBs to targets, independent of unlocks.");
}

void TargetControls() {
    if(vr) {
        UI::TextDisabled("VR uses regular Trackmaster times.");
        return;
    }
    if(superTimes.Length!=200)
        UI::TextDisabled("STM table unavailable. Showing regular Trackmaster times.");
    else for(uint i=0;i<2;i++) {
        bool active=preferSTM==(i==1);
        if(active) UI::PushStyleColor(UI::Col::Button,vec4(.02,.45,.64,1));
        bool hit=UI::Button(i==0?"RTM":"STM",vec2(80,28));
        if(active) UI::PopStyleColor();
        if(hit && !active) {
            preferSTM=i==1;
            sortKey=5;
            descending=false;
            Filter();
        }
        UI::SameLine();
    }
    if(superTimes.Length==200) UI::Text(UseSTM()?"Super Trackmaster  /  Turbo Center":"Regular Trackmaster");
    if(UseSTM() && UI::IsItemHovered())
        UI::SetTooltip("Turbo Center / Medal Times (2026-12-27)\nTrack 086 uses the PC target of 43.018.\nCounts compare PBs with targets.");
    if(tab==0) {
        UI::SameLine();
        if(sortKey==5) UI::PushStyleColor(UI::Col::Button,vec4(.02,.45,.64,1));
        bool nearest=UI::Button("Closest first",vec2(145,28));
        if(sortKey==5) UI::PopStyleColor();
        if(nearest) { sortKey=5; descending=false; Filter(); }
        UI::SameLine();
        UI::TextDisabled("Positive = time to save     Negative = ahead");
    }
}

void Campaign(){
    if(tracks.Length==0) return;
    if(vr && tracks.Length==200){UI::TextDisabled("No VR tracks loaded by Turbo.");return;}
    UI::SetNextItemWidth(170);
    if(UI::BeginCombo("##env",environment)){
        for(uint i=0;i<envs.Length;i++)if(UI::Selectable(envs[i],envs[i]==environment)){environment=envs[i];Filter();}
        UI::EndCombo();
    }
    UI::SameLine();UI::SetNextItemWidth(140);
    string q=UI::InputText("Track or UID",query);
    if(q!=query){query=q;Filter();}
    UI::SameLine();if(UI::Button("Reset filters")){query="";environment=envs[0];sortKey=5;descending=false;Filter();}
    columns[3]=TargetName();
    columns[4]="PB - "+TargetName();
    Progress();
    uint per=12;
    uint pages=filtered.Length==0?1:(filtered.Length+per-1)/per;
    if(page>=pages)page=pages-1;
    if(UI::BeginTable("campaign",5,UI::TableFlags::RowBg)){
        for(uint i=0;i<5;i++) UI::TableSetupColumn(columns[i],UI::TableColumnFlags::WidthStretch,i==0 && vr?1.75f:i==3||i==1?1.35f:1.f);
        UI::TableNextRow();
        for(uint i=0;i<5;i++){
            UI::TableNextColumn();
            if(UI::Selectable(columns[i]+(sortKey==i?(descending?"  v":"  ^"):""),false)){
                descending=sortKey==i?!descending:false;sortKey=i;Filter();
            }
        }
        for(uint i=page*per;i<filtered.Length && i<(page+1)*per;i++){
            auto t=filtered[i];
            UI::TableNextRow();UI::TableNextColumn();
            if(UI::Selectable(t.name,false))IO::SetClipboard(t.uid);
            if(UI::IsItemHovered()) UI::SetTooltip(t.uid+"\nClick to copy UID");
            UI::TableNextColumn();UI::Text(t.env);
            UI::TableNextColumn();UI::Text(t.hasPB?Time::Format(t.pb):"-");
            UI::TableNextColumn();UI::Text(ValidTime(Goal(t))?Time::Format(Goal(t)):"-");
            UI::TableNextColumn();
            if(t.hasPB && ValidTime(Goal(t))){
                int delta=int(t.pb)-int(Goal(t));
                UI::PushStyleColor(UI::Col::Text,delta<=0?vec4(.33,1,.65,1):vec4(1,.62,.29,1));
                UI::Text((delta>0?"+":"")+Text::Format("%.3f",float(delta)*.001f));UI::PopStyleColor();
            }else UI::TextDisabled("-");
        }
        UI::EndTable();
    }
    if(filtered.Length==0) UI::Text("No matching tracks.");
    if(UI::Button("First"))page=0;
    UI::SameLine();if(UI::Button("< Previous") && page>0)page--;
    UI::SameLine();UI::Text("  "+(page+1)+" / "+pages+"  ");
    UI::SameLine();if(UI::Button("Next >") && page+1<pages)page++;
    UI::SameLine();if(UI::Button("Last"))page=pages-1;
}
void RenderMenu(){
    if(LegacyTurboEnabled()) return;
    if(UI::MenuItem("StatsButBetter", "",visible)){visible=!visible;if(visible)Refresh();else ClearSnapshot();}
}
void Render(){
    if(!visible || LegacyTurboEnabled())return;
    float w=StatsWidth(),h=StatsHeight();
    float width=Math::Min(1160.f,w*.92f),height=Math::Min(680.f,h*.82f);
    UI::SetNextWindowPos(int((w-width)*.5f),int((h-height)*.5f),UI::Cond::FirstUseEver);
    UI::SetNextWindowSize(int(width),int(height),UI::Cond::FirstUseEver);
    UI::PushStyleColor(UI::Col::WindowBg,vec4(.035,.048,.068,.99));
    UI::PushStyleColor(UI::Col::Button,vec4(.10,.22,.30,1));
    UI::PushStyleColor(UI::Col::ButtonHovered,vec4(.05,.44,.62,1));
    UI::PushStyleColor(UI::Col::TableRowBgAlt,vec4(.065,.11,.15,1));
    if(UI::Begin("StatsButBetter  /  TURBO",visible,UI::WindowFlags::NoCollapse)){
        UI::PushStyleColor(UI::Col::Text,vec4(1,.84,.02,1));
        UI::Text("STATS BUT BETTER    /    TURBO");UI::PopStyleColor();
        for(uint i=0;i<4;i++){
            if(i>0)UI::SameLine();
            if(tab==i)UI::PushStyleColor(UI::Col::Button,vec4(.02,.45,.64,1));
            bool hit=UI::Button(i==0?"CAMPAIGN":i==1?"VR TRACKS":i==2?"CAREER":"BREAKDOWN",vec2(145,32));
            if(tab==i)UI::PopStyleColor();
            if(hit){tab=i;vr=i==1;Filter();}
        }
        UI::SameLine();if(UI::Button("Refresh",vec2(100,32)))Refresh();
        UI::Separator();
        if(message.Length>0 && (tab!=2 || statCount==0))UI::TextWrapped(message);
        if(tab!=2 && tracks.Length>0) TargetControls();
        if(tab==2)Summary();else if(tab==3)Breakdown();else Campaign();
    }
    UI::End();UI::PopStyleColor(4);
    if(!visible) ClearSnapshot();
}
#endif
