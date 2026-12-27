#if MP4
// The profile stores seconds. Multiplying by 1000 overflows after 596 hours.
string HoursMinutes(uint seconds) {
    uint minutes = (seconds / 60) % 60;
    return "" + (seconds / 3600) + ":" + (minutes < 10 ? "0" : "") + minutes;
}

bool restoring = false;

// Native entries continuously reformat their bound seconds. Use a sibling
// label with the same transform and style only beyond the signed ms limit.
void FixColumn(CControlContainer@ column, const string &in prefix,
               uint edit, uint solo, uint online, uint play) {
    auto frame = cast<CControlFrame>(column);
    if (frame is null) return;
    for (uint row = 1; row <= 4; row++) {
        string id = prefix + row;
        string replacement = "StatsButBetter" + id.SubStr(5);
        CControlEntry@ entry;
        CControlLabel@ label;
        uint index = 0;
        for (uint i = 0; i < frame.Childs.Length; i++) {
            auto c = frame.Childs[i];
            if (c is null) continue;
            if (c.IdName == id) {
                @entry = cast<CControlEntry>(c);
                index = i;
            } else if (c.IdName == replacement) {
                @label = cast<CControlLabel>(c);
            }
        }
        if (entry is null) continue;
        uint seconds = row == 1 ? edit : row == 2 ? solo : row == 3 ? online : play;
        if (restoring || seconds <= 2147483) {
            if (label !is null) {
                entry.IsHiddenExternal = false;
                frame.RemoveControl(label);
            }
            continue;
        }
        string value = HoursMinutes(seconds);
        if (label is null) {
            if (index >= frame.ChildsRelativeLocations.Length || entry.IsHiddenExternal) continue;
            auto pos = frame.ChildsRelativeLocations[index];
            @label = frame.AddLabel(replacement, vec3(pos.tx,pos.ty,pos.tz), value, entry.Style);
            if (label is null) continue;
            label.AlignHorizontal = entry.AlignHorizontal;
            label.AlignVertical = entry.AlignVertical;
        }
        if (string(label.Label) != value) label.Label = value;
        entry.IsHiddenExternal = true;
    }
}

void FixPage(CControlContainer@ frame, CGamePlayerProfileChunk_GameStats@ s) {
    for (uint i = 0; i < frame.Childs.Length; i++) {
        auto child = cast<CControlContainer>(frame.Childs[i]);
        if (child is null) continue;
        if (child.IdName == "FrameRowTotal")
            FixColumn(child, "Entry1", s.TotalTimeInEditChallenge, s.TotalTimeInSolo, s.TotalTimeInNetwork, s.TotalTimePlay);
        else if (child.IdName == "FrameRowMax")
            FixColumn(child, "Entry2", s.MaxTimeInEditChallenge, s.MaxTimeInSolo, s.MaxTimeInNetwork, s.MaxTimePlay);
        else if (child.IdName == "FrameRowMin")
            FixColumn(child, "Entry3", s.AverageTimeInEditChallenge, s.AverageTimeInSolo, s.AverageTimeInNetwork, s.AverageTimePlay);
        else FixPage(child, s);
    }
}


void Refresh() {
    auto app = cast<CGameManiaPlanet>(GetApp());
    if (app is null || app.LoadedManiaTitle is null || app.MenuManager is null) return;
    if (!app.LoadedManiaTitle.TitleId.StartsWith("TM")) return;
    auto menus = app.MenuManager.Menus;
    if (menus is null || menus.CurrentFrame is null || menus.CurrentFrame.IdName != "FrameStatistics") return;
    auto profile = app.CurrentProfile;
    if (profile !is null && profile.GameStats !is null)
        FixPage(menus.CurrentFrame, profile.GameStats);
}

void Main() {
    @History::banner=UI::LoadFont("DroidSans-Bold.ttf",24);
    @History::bold=UI::LoadFont("DroidSans-Bold.ttf",20);
    @History::body=UI::LoadFont("DroidSans.ttf",18);
    while (true) {
        Refresh();
        sleep(200);
    }
}

void OnDestroyed() {
    restoring = true;
    Refresh();
}
#endif
