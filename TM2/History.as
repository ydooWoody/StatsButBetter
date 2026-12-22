namespace History {
    UI::Font@ bold;
    UI::Font@ banner;
    UI::Font@ body;
    bool opened, loading, reverse;
    string owner, active, query, stamp, env, pack;
    string[] packs;
    string[] environments = {"All environments","Canyon","Lagoon","Stadium","Valley"};
    string[] modes = {"Driven","All records","Editor only","No time"};
    string[] headings = {"Drive","Solo","Online","Edit","Total","Resets","Finishes"};
    uint mode, sortBy, page;
    uint64 driving, edited, resetCount, finishCount;
    uint uniqueMaps;
    string notice, copied;
    uint64 copiedAt;
    bool freshPage;
    const vec4 sky = vec4(.15f,.60f,.88f,1);
    const vec4 ink = vec4(.018f,.164f,.247f,1);
    const vec4 soft = vec4(.63f,.81f,.91f,1);

    class Row {
        string name, sortName, author, uid, title, environment, search;
        uint[] stats;
        int opCmp(const Row &in other) const {
            if (sortBy==7) return sortName<other.sortName?-1:sortName==other.sortName?0:1;
            if (stats[sortBy] == other.stats[sortBy]) return name < other.name ? -1 : name == other.name ? 0 : 1;
            return stats[sortBy] > other.stats[sortBy] ? -1 : 1;
        }
    }
    Row@[] rows, matches;

    void Filter() {
        page = 0; driving = 0; edited=0; resetCount=0; finishCount=0; matches.Resize(0);
        dictionary seen; uniqueMaps=0;
        string needle = query.ToLower();
        for (uint i=0; i<rows.Length; i++) {
            auto r = rows[i];
            if (env != environments[0] && r.environment != env) continue;
            if (pack == "Official titles") {
                if (!r.title.EndsWith("@nadeo")) continue;
            } else if (pack != "All packs" && r.title != pack) continue;
            if (mode == 0 && r.stats[0] == 0) continue;
            if (mode == 2 && (r.stats[0] != 0 || r.stats[3] == 0)) continue;
            if (mode == 3 && r.stats[4] != 0) continue;
            if (needle.Length > 0 && !r.search.Contains(needle)) continue;
            if (!seen.Exists(r.uid)) { seen.Set(r.uid,true); uniqueMaps++; }
            matches.InsertLast(r); driving += r.stats[0]; edited+=r.stats[3]; resetCount+=r.stats[5]; finishCount+=r.stats[6];
        }
        matches.SortAsc();
        if (reverse) matches.Reverse();
    }

    void Reset() {
        env=environments[0]; pack=packs.Find(active)>=0?active:"All packs";
        query=""; mode=1; sortBy=0; reverse=false; Filter();
    }

    bool SamePlayer() {
        auto profile=GetApp().CurrentProfile;
        return profile !is null && profile.ProfileName==owner;
    }

    void Load() {
        if (loading || GetApp().CurrentProfile is null) return;
        loading=true; notice="";
        string player=GetApp().CurrentProfile.ProfileName;
        string error="Unable to read saved map history. Try again after the game saves.";
        try {
            if(player.Length==0 || player.Contains("/") || player.Contains("\\") || player.Contains(":")) throw("Invalid profile name");
            string path=IO::FromUserGameFolder("Config/"+player+".Profile.Gbx");
            if(!IO::FileExists(path)) {
                error="No local profile found. Save in ManiaPlanet and try again.";
                throw("Missing profile");
            }
            // Parse into temporary arrays. Keep the current view usable during a reload.
            ProfileReader reader;
            reader.Read(path);
            if(GetApp().CurrentProfile is null || GetApp().CurrentProfile.ProfileName!=player) throw("Profile changed");
            if(reader.entries.Length==0 && SamePlayer() && rows.Length>0) throw("Empty profile");
            bool first=owner!=player || rows.Length==0;
            rows=reader.entries; owner=player;
            reader.titles.SortAsc();
            packs.Resize(0); packs.InsertLast("All packs"); packs.InsertLast("Official titles");
            for(uint i=0;i<reader.titles.Length;i++) packs.InsertLast(reader.titles[i]);
            stamp=Time::FormatString("%H:%M");
            print("Read "+rows.Length+" records from "+reader.titles.Length+" packs.");
            if(first) Reset();
            else {
                uint previous=page;
                if(packs.Find(pack)<0) pack="All packs";
                Filter(); page=previous;
            }
        } catch {
            print(getExceptionInfo());
            notice=SamePlayer() && rows.Length>0?"Reload failed. Showing previous data.":error;
        }
        loading=false;
    }

    string Clock(uint64 seconds) {
        uint m = uint(seconds/60%60), s = uint(seconds%60);
        return "" + (seconds/3600) + (m<10?":0":":") + m + (s<10?":0":":") + s;
    }

    string Pick(const string &in id, const string &in initial, string[] &in options, float width) {
        string selected=initial;
        UI::SetNextItemWidth(width);
        if (UI::BeginCombo(id, selected)) {
            for (uint i=0;i<options.Length;i++)
                if (UI::Selectable(options[i], selected==options[i])) selected=options[i];
            UI::EndCombo();
        }
        return selected;
    }

    void Sidebar(float width) {
        UI::PushFont(bold);
        if(UI::Button(opened ? Icons::ChevronLeft+"   STATISTICS" : Icons::List+"   MAP HISTORY",vec2(width,42))) {
            opened=!opened;
            if(opened && !loading && (freshPage || !SamePlayer() || rows.Length==0)) {
                freshPage=false; startnew(Load);
            }
        }
        UI::PopFont();
        if(!opened) return;
        if(SamePlayer() && rows.Length>0) {
            UI::Dummy(vec2(0,8));
            UI::Text("MAP, AUTHOR OR UID");
            UI::SetNextItemWidth(width);
            string q=UI::InputText("##search",query);
            UI::Dummy(vec2(0,4));
            UI::Text("TITLE PACK");
            string p=Pick("##pack",pack,packs,width);
            UI::Dummy(vec2(0,4));
            UI::Text("ENVIRONMENT");
            string e=Pick("##env",env,environments,width);
            UI::Dummy(vec2(0,4));
            UI::Text("ACTIVITY");
            string m=Pick("##mode",modes[mode],modes,width);
            if(q!=query || e!=env || p!=pack || m!=modes[mode]) {
                query=q;env=e;pack=p;mode=uint(modes.Find(m));Filter();
            }
            UI::Dummy(vec2(0,8));
            if(UI::Button("All titles",vec2(width*.47f,32))) {
                env=environments[0];pack="All packs";Filter();
            }
            UI::SameLine();
            if(UI::Button("Reset",vec2(width*.47f,32))) Reset();
        }
        if(!loading && UI::Button(Icons::Refresh+"   Reload profile",vec2(width,32))) startnew(Load);
        if(loading) UI::Text("Reading saved profile...");
        else if(notice.Length>0) UI::TextWrapped(notice);
        else if(SamePlayer()) UI::Text("Updated  "+stamp);
    }

    void Heading(uint k,const string &in text) {
        bool selected=k==sortBy;
        string suffix=selected?(reverse?"  "+Icons::CaretUp:"  "+Icons::CaretDown):"";
        if(selected) UI::PushStyleColor(UI::Col::Text,vec4(.32f,.82f,1,1));
        if(UI::Selectable(text+suffix,false)) {
            reverse=selected?!reverse:false;sortBy=k;Filter();
        }
        if(selected) UI::PopStyleColor();
        if(UI::IsItemHovered()) {
            if(k==0) UI::SetTooltip("Solo and online driving time");
            if(k==4) UI::SetTooltip("Driving and editing time");
        }
    }

    void Panel(float width,float height) {
        UI::PushFont(banner);
        UI::PushStyleColor(UI::Col::Button,sky);
        UI::PushStyleColor(UI::Col::ButtonHovered,sky);
        UI::PushStyleColor(UI::Col::ButtonActive,sky);
        UI::Button("MAP HISTORY",vec2(UI::GetContentRegionAvail().x,52));
        UI::PopStyleColor(3);
        UI::PopFont();
        UI::Dummy(vec2(0,5));
        if(!SamePlayer() || rows.Length==0) {
            UI::TextWrapped(loading?"Reading saved profile...":notice.Length>0?notice:"No saved map records. Reload after playing a map.");
            return;
        }
        uint count=matches.Length;
        float line=UI::GetTextLineHeightWithSpacing();
        uint per=uint(Math::Max(1,int((height-105-4*line)/(2*line+1))));
        uint pages=count==0?1:(count+per-1)/per;
        if(page>=pages) page=pages-1;
        UI::Text("  "+uniqueMaps+" maps"+(uniqueMaps==count?"":"   /   "+count+" records")+"     /     "+Clock(driving)+" driving     /     "+Clock(edited)+" editing     /     "+resetCount+" resets     /     "+finishCount+" finishes");
        UI::SameLine();
        UI::TextDisabled("     H:MM:SS");
        UI::Dummy(vec2(0,5));
        if(UI::BeginTable("history",9,UI::TableFlags::RowBg)) {
            UI::TableSetupColumn("Rank",UI::TableColumnFlags::WidthStretch,.47f);
            UI::TableSetupColumn("Map",UI::TableColumnFlags::WidthStretch,3.0f);
            for(uint k=0;k<7;k++) UI::TableSetupColumn(headings[k],UI::TableColumnFlags::WidthStretch,k<5?1.12f:.92f);
            UI::TableNextRow();UI::TableNextColumn();UI::TextDisabled("#");
            UI::TableNextColumn();Heading(7,"MAP");
            for(uint k=0;k<7;k++) {UI::TableNextColumn();Heading(k,headings[k].ToUpper());}
            for(uint i=page*per;i<count && i<(page+1)*per;i++) {
                auto r=matches[i];
                UI::TableNextRow(); UI::TableNextColumn();
                UI::TextDisabled(""+(i+1));
                UI::TableNextColumn();UI::PushID(int(i));
                if(UI::Selectable(r.name.Replace("##","# #")+"##map",false)) {
                    IO::SetClipboard(r.uid);copied=r.uid;copiedAt=Time::Now;
                }
                if(UI::IsItemHovered()) UI::SetTooltip(r.name+"\n"+r.author+"   /   "+r.environment+"\n"+r.title+"\n"+r.uid+"\nClick to copy UID");
                UI::PopID();
                UI::TextDisabled(r.author+"   /   "+r.environment+(r.title.EndsWith("@nadeo")?"":"   /   "+r.title.Split("@")[0]));
                for(uint k=0;k<7;k++) {
                    UI::TableNextColumn();
                    if(r.stats[k]==0) UI::TextDisabled("-");
                    else {
                        if(k==sortBy) UI::PushStyleColor(UI::Col::Text,vec4(.38f,.83f,1,1));
                        UI::Text(k<5?Clock(r.stats[k]):""+r.stats[k]);
                        if(k==sortBy) UI::PopStyleColor();
                    }
                }
            }
            UI::EndTable();
        }
        if(count==0) {UI::Text("No matching maps. Try All titles or Reset.");return;}
        vec2 cursor=UI::GetCursorPos();
        UI::SetCursorPos(vec2(cursor.x,Math::Max(cursor.y,height-52)));
        if(UI::Button(Icons::AngleDoubleLeft,vec2(40,30))) page=0;
        UI::SameLine();
        if(UI::Button(Icons::ChevronLeft,vec2(46,30)) && page>0) page--;
        UI::SameLine();UI::AlignTextToFramePadding();UI::Text("  "+(page+1)+"  /  "+pages+"  ");UI::SameLine();
        if(UI::Button(Icons::ChevronRight,vec2(46,30)) && page+1<pages) page++;
        UI::SameLine();
        if(UI::Button(Icons::AngleDoubleRight,vec2(40,30))) page=pages-1;
        if(pages>1) {
            UI::SameLine(); UI::SetNextItemWidth(width*.25f);
            page=uint(Math::Clamp(UI::SliderInt("##page",int(page+1),1,int(pages)),1,int(pages))-1);
        }
        UI::SameLine();UI::TextDisabled(copied.Length>0 && Time::Now-copiedAt<2000?"   Map UID copied":"   Click a map to copy its UID");
    }
}

void Render() {
    if(History::banner is null || History::bold is null || History::body is null) return;
    auto a=cast<CGameManiaPlanet>(GetApp());
    if(a is null || a.LoadedManiaTitle is null || a.MenuManager is null ||
       a.MenuManager.Menus is null || a.MenuManager.Menus.CurrentFrame is null ||
       a.MenuManager.Menus.CurrentFrame.IdName!="FrameStatistics" ||
       !a.LoadedManiaTitle.TitleId.StartsWith("TM")) {
        History::opened=false; History::active=""; return;
    }
    string title=a.LoadedManiaTitle.TitleId;
    if(History::active!=title) {
        History::opened=false;
        History::active=title; History::freshPage=true; History::Reset();
    }
    float w=Display::GetWidth()/UI::GetScale(), h=Display::GetHeight()/UI::GetScale();
    int flags=UI::WindowFlags::NoTitleBar|UI::WindowFlags::NoMove|UI::WindowFlags::NoResize|UI::WindowFlags::NoSavedSettings;
    UI::PushStyleColor(UI::Col::WindowBg,History::ink);
    UI::PushStyleColor(UI::Col::Button,vec4(.045f,.40f,.64f,1));
    UI::PushStyleColor(UI::Col::ButtonHovered,History::sky);
    UI::PushStyleColor(UI::Col::FrameBg,vec4(.035f,.22f,.32f,1));
    UI::PushStyleColor(UI::Col::TableRowBgAlt,vec4(.03f,.21f,.31f,1));
    UI::PushStyleColor(UI::Col::TableRowBg,History::ink);
    UI::PushStyleColor(UI::Col::TextDisabled,History::soft);
    UI::PushStyleColor(UI::Col::Text,vec4(1,1,1,1));
    UI::PushStyleColor(UI::Col::HeaderHovered,vec4(.08f,.43f,.64f,1));
    UI::PushStyleColor(UI::Col::SliderGrab,History::sky);
    UI::PushStyleColor(UI::Col::SliderGrabActive,History::soft);
    UI::PushFont(History::body);
    UI::SetNextWindowPos(int(w*.042f),int(h*.32f),UI::Cond::Always);
    UI::SetNextWindowSize(int(w*.20f),History::opened?int(Math::Min(h*.56f,475.f)):0,UI::Cond::Always);
    UI::PushStyleColor(UI::Col::WindowBg,vec4(.012f,.134f,.20f,.985f));
    if(UI::Begin("##StatsButBetterMapButton",flags)) History::Sidebar(UI::GetContentRegionAvail().x);
    UI::End();UI::PopStyleColor();
    if(History::opened) {
        float width=w*.704f,height=h*.78f;
        UI::SetNextWindowPos(int(w*.263f),int(h*.11f),UI::Cond::Always);
        UI::SetNextWindowSize(int(width),int(height),UI::Cond::Always);
        if(UI::Begin("##StatsButBetterMapHistory",flags)) History::Panel(width,height);
        UI::End();
    }
    UI::PopFont();
    UI::PopStyleColor(11);
}
