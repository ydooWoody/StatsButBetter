#if TURBO
bool visible=false, vr=false, descending=false;
uint sortKey=5, page=0, tab=0;
string[] envs={"All environments","Canyon","Valley","Lagoon","Stadium"};
string environment="All environments", query="", message="";
string[] columns={"TRACK","ENVIRONMENT","PB","TRACKMASTER","PB - TARGET"};
string[] series={"White","Green","Blue","Red","Black"};
dictionary stats;
uint statCount;

uint64 lastScan;

// Trackmania Turbo Center, Medal Times, STM rows. Snapshot 2026-12-27 UTC.
// https://docs.google.com/spreadsheets/d/1NgkSbAMPm3VcLhXi1Z5oLPQQ8vCjcCSI2S_U_lTOkPA/edit#gid=193237318
// One target per numbered campaign track, in milliseconds. No console rounding.
// Track 086 uses the PC target of 43018 ms. See Turbo-Testing.md for provenance.
const uint[] superTimes={
    32256, 34943, 28387, 25152, 73910, 28535, 25184, 19885, 26316, 71968, // 001-010
    26473, 26966, 27208, 17897, 86125, 26818, 26832, 22765, 21062, 66764, // 011-020
    21531, 24546, 20681, 18171, 77028, 21268, 28558, 30960, 25843, 67205, // 021-030
    23653, 22968, 22956, 25461, 53548, 23217, 26778, 17025, 27616, 72578, // 031-040
    33051, 36048, 24993, 29108, 120998, 35495, 32415, 29898, 36885, 90314, // 041-050
    36556, 29835, 32994, 35205, 117235, 30623, 31206, 36267, 36985, 106515, // 051-060
    32918, 29622, 35104, 32790, 80172, 29068, 31418, 35377, 32702, 123653, // 061-070
    36177, 26722, 25726, 34448, 99589, 33411, 31181, 28205, 33905, 108008, // 071-080
    38893, 38935, 32018, 44005, 159170, 43018, 46947, 39408, 50568, 176840, // 081-090
    46835, 41401, 41475, 43251, 111587, 44776, 42972, 45231, 44838, 140555, // 091-100
    41622, 44015, 40278, 49972, 120671, 42324, 44638, 37683, 42772, 144614, // 101-110
    38052, 41982, 38335, 47033, 117402, 44893, 38321, 41623, 43591, 109967, // 111-120
    47733, 41406, 41237, 41732, 175337, 62093, 46802, 58673, 55450, 170474, // 121-130
    56763, 53963, 55965, 55638, 199010, 51172, 57908, 56108, 52851, 178056, // 131-140
    40934, 38125, 57123, 58265, 165998, 47186, 57283, 55961, 38975, 170115, // 141-150
    49993, 40648, 38020, 46956, 121901, 43024, 47192, 41696, 69210, 172656, // 151-160
    65130, 49308, 41487, 69908, 203013, 70504, 55993, 54428, 97178, 121195, // 161-170
    68698, 57940, 91104, 51804, 198681, 93753, 57396, 85248, 110975, 105608, // 171-180
    64440, 55444, 45348, 71743, 230435, 89358, 55472, 105350, 65156, 99291, // 181-190
    64588, 54842, 49046, 51141, 194061, 61857, 58548, 43971, 54698, 63776  // 191-200
};
bool preferSTM=true;

bool UseSTM() {
    return !vr && preferSTM && superTimes.Length==200;
}

string TargetName() {
    return UseSTM()?"STM":"RTM";
}

uint Goal(const Track@ t) {
    if(t.isVR || !UseSTM()) return t.target;
    return superTimes[t.number-1];
}

class Track {
    string name, env, uid;
    uint number, pb, target, bronze, silver, gold;
    bool hasPB, isVR;
    int Key() const {
        if(sortKey==2) return int(pb);
        if(sortKey==3) return int(Goal(this));
        if(sortKey==4 || sortKey==5) return int(pb)-int(Goal(this));
        return int(number);
    }
    bool Missing() const {
        if(sortKey==4 || sortKey==5) return !hasPB || !ValidTime(Goal(this));
        return (sortKey==2 && !hasPB) || (sortKey==3 && !ValidTime(Goal(this)));
    }
    int opCmp(const Track &in b) const {
        if(Missing()!=b.Missing()) return Missing()?1:-1;
        if(sortKey==5) {
            if(Missing()) return int(number)-int(b.number);
            int aGap=Key(), bGap=b.Key();
            if((aGap>0)!=(bGap>0)) return aGap>0?-1:1;
            if(aGap!=bGap) return (aGap>0 ? aGap<bGap : aGap>bGap)?-1:1;
        }
        int result=0;
        if(sortKey==1 && env!=b.env) result=env<b.env?-1:1;
        else if(Key()!=b.Key()) result=Key()<b.Key()?-1:1;
        if(result==0) return number==b.number?0:number<b.number?-1:1;
        return descending?-result:result;
    }
}
Track@[] tracks, filtered;
uint records;
void Filter() {
    filtered.Resize(0);page=0;records=0;
    string q=query.ToLower();
    for(uint i=0;i<tracks.Length;i++) {
        auto t=tracks[i];
        if(t.isVR!=vr || (environment!=envs[0] && t.env!=environment)) continue;
        if(q.Length>0 && !t.name.ToLower().Contains(q) && !t.uid.ToLower().Contains(q)) continue;
        filtered.InsertLast(t);
        if(t.hasPB) records++;
    }
    filtered.SortAsc();
}

bool ValidTime(uint value) {
    return value > 0 && value < 0x7fffffff;
}

bool AllowedCounter(const string &in key) {
    if(key=="TrackmasterMedalsCount" || key=="GoldMedalsCount" || key=="TryHarderCount"
        || key=="AwesomeDriftCount" || key=="AwesomeJumpCount" || key=="AwesomeSpeedCount"
        || key=="DDriverNewMedals" || key=="ArcadeModePlayed" || key=="CarCustomCount"
        || key=="RoomsCreatedCount" || key=="RandomGenTracksCount" || key=="OnlineRacesCompleteCount") return true;
    for(uint i=1;i<envs.Length;i++) {
        if(key=="DistanceIn"+envs[i]) return true;
        for(uint j=0;j<series.Length;j++)
            if(key==series[j]+envs[i]+"BronzeCount") return true;
    }
    for(uint j=0;j<series.Length;j++)
        if(key==series[j]+"SilverCount") return true;
    return false;
}

void ClearSnapshot() {
    stats.DeleteAll();
    statCount=0;
    tracks.Resize(0);
    Filter();
}

void Scan(){
    auto a=cast<CTrackMania>(GetApp());
    message="Waiting for a signed-in Turbo player.";
    if(a is null || a.UserManagerScript is null) return;
    auto users=a.UserManagerScript;
    auto user=users.MainUser;
    if(user is null && users.Users.Length==1) @user=users.Users[0];
    if(user is null || !users.MainUserLogged) return;
    // Use Turbo's transient handle only within this scan.
    auto id=user.Id;
    auto ac=a.AchievementsScriptManager;
    if(ac !is null) {
        for(uint i=0;i<ac.Stats.Length;i++) {
            auto s=ac.Stats[i];
            if(s is null || s.StatDesc is null || s.UserId.Value!=id.Value) continue;
            string key=string(s.StatDesc.DisplayName);
            if(!AllowedCounter(key)) continue;
            stats.Set(key,uint(s.Value));
            statCount++;
        }
    }
    message="Open the solo campaign board to load personal bests.";
    if(a.MenuManager is null || a.CurrentPlayground !is null) return;
    auto c=a.MenuManager.MenuCustom_CurrentManiaApp;
    if(c is null || c.DataMgr is null || c.ScoreMgr is null || c.DataMgr.Maps.Length<200) return;
    if(c.ScoreMgr.ScoreStatus_GetLocalStatus(id)!=CGameScoreAndLeaderBoardManagerScript::ELocalScoreStatus::Loaded) {
        message="Waiting for Turbo to load local scores.";
        return;
    }
    auto maps=c.DataMgr.Maps;
    // Accept shuffled board entries and ignore unrelated maps. Fail closed on duplicates.
    Track@[] board(200);
    Track@[] extras;
    uint found=0;
    message="Waiting for all 200 numbered tracks on the solo board.";
    for(uint i=0;i<maps.Length;i++) {
        auto m=maps[i];
        if(m is null || m.MapUid=="") continue;
        string label=string(m.NameForUi);
        bool isVR=label.StartsWith("VR_");
        uint number=0;
        if(!isVR) {
            if(label.Length!=3) continue;
            for(uint k=0;k<3;k++) {
                if(label[k]<48 || label[k]>57) {number=0;break;}
                number=number*10+uint(label[k]-48);
            }
            if(number==0 || number>200) continue;
            if(board[number-1] !is null) {
                message="Multiple maps share a campaign number. Reopen the solo board.";
                return;
            }
        } else if(extras.Length>=40) continue;
        Track@ t=Track();
        t.number=isVR?201+extras.Length:number;
        t.uid=m.MapUid;t.name=label;t.env=m.CollectionName;t.isVR=isVR;
        t.target=m.TMObjective_AuthorTime;
        t.gold=m.TMObjective_GoldTime;
        t.silver=m.TMObjective_SilverTime;
        t.bronze=m.TMObjective_BronzeTime;
        if(isVR) extras.InsertLast(t);
        else { @board[number-1]=t; found++; }
    }
    if(found!=200) return;
    for(uint i=0;i<extras.Length;i++) board.InsertLast(extras[i]);
    for(uint i=0;i<board.Length;i++) {
        auto t=board[i];
        t.pb=c.ScoreMgr.Campaign_GetMapRecord(id,t.uid);
        t.hasPB=ValidTime(t.pb);
    }
    tracks=board;
    Filter();
    message="";
}

void Refresh(){
    lastScan=Time::Now;
    uint saved=page;
    ClearSnapshot();
    try { Scan(); page=saved; }
    catch {
        ClearSnapshot();
        message="Could not read campaign data. Reopen the solo board and refresh.";
    }
}

// An older Turbo install can load under its own file or folder ID.
// Yield the menu to that copy without unloading plugins or touching files.
bool LegacyTurboEnabled() {
    auto zip=Meta::GetPluginFromID("StatsButBetter-Turbo");
    if(zip !is null && zip.Enabled) return true;
    auto folder=Meta::GetPluginFromID("StatsButBetterTurbo");
    if(folder !is null && folder.Enabled) return true;
    auto local=Meta::GetPluginFromID("StatsButBetter-Turbo-local");
    return local !is null && local.Enabled;
}

void Main(){
    while(true) {
        sleep(1250);
        if(!visible) continue;
        auto a=cast<CTrackMania>(GetApp());
        if(a is null || a.CurrentPlayground !is null || LegacyTurboEnabled()) {
            visible=false;
            ClearSnapshot();
            continue;
        }
        if(Time::Now-lastScan>=5000) Refresh();
    }
}
#endif
