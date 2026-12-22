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
void Campaign(){
    if(tracks.Length==0) return;
    UI::SetNextItemWidth(170);
    if(UI::BeginCombo("##env",environment)){
        for(uint i=0;i<envs.Length;i++)if(UI::Selectable(envs[i],envs[i]==environment)){environment=envs[i];Filter();}
        UI::EndCombo();
    }
    UI::SameLine();UI::SetNextItemWidth(140);
    string q=UI::InputText("Track or UID",query);
    if(q!=query){query=q;Filter();}
    UI::SameLine();if(UI::Button("Reset filters")){query="";environment=envs[0];sortKey=0;descending=false;Filter();}
    UI::Text(""+records+" PBs   /   "+filtered.Length+" tracks      |      "+masters+" Trackmaster medals");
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
            UI::TableNextColumn();UI::Text(Time::Format(t.target));
            UI::TableNextColumn();
            if(t.hasPB){
                int delta=int(t.pb)-int(t.target);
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
    if(UI::MenuItem("StatsButBetter", "",visible)){visible=!visible;if(visible)Refresh();}
}
void Render(){
    if(!visible || headline is null)return;
    float w=Draw::GetWidth()/UI::GetScale(),h=Draw::GetHeight()/UI::GetScale();
    float width=Math::Min(1160.f,w*.92f),height=Math::Min(605.f,h*.82f);
    UI::SetNextWindowPos(int((w-width)*.5f),int((h-height)*.5f),UI::Cond::FirstUseEver);
    UI::SetNextWindowSize(int(width),int(height),UI::Cond::FirstUseEver);
    UI::PushStyleColor(UI::Col::WindowBg,vec4(.035,.048,.068,.99));
    UI::PushStyleColor(UI::Col::Button,vec4(.10,.22,.30,1));
    UI::PushStyleColor(UI::Col::ButtonHovered,vec4(.05,.44,.62,1));
    UI::PushStyleColor(UI::Col::TableRowBgAlt,vec4(.065,.11,.15,1));
    if(UI::Begin("StatsButBetter  /  TURBO",visible,UI::WindowFlags::NoCollapse)){
        UI::PushFont(headline);UI::PushStyleColor(UI::Col::Text,vec4(1,.84,.02,1));
        UI::Text("STATS BUT BETTER    /    TURBO");UI::PopStyleColor();UI::PopFont();
        for(uint i=0;i<3;i++){
            if(i>0)UI::SameLine();
            if(tab==i)UI::PushStyleColor(UI::Col::Button,vec4(.02,.45,.64,1));
            bool hit=UI::Button(i==0?"CAMPAIGN":i==1?"VR TRACKS":"CAREER",vec2(145,32));
            if(tab==i)UI::PopStyleColor();
            if(hit){tab=i;vr=i==1;Filter();}
        }
        UI::SameLine();if(UI::Button("Refresh",vec2(100,32)))Refresh();
        UI::Separator();
        if(message.Length>0 && tab!=2)UI::TextWrapped(message);
        if(tab==2)Summary();else Campaign();
    }
    UI::End();UI::PopStyleColor(4);
}
