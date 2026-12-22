bool visible=false, vr=false, descending=false;
uint sortKey=0, page=0, tab=0;
string[] envs={"All environments","Canyon","Valley","Lagoon","Stadium"};
string environment="All environments", query="", message="";
string[] columns={"TRACK","ENVIRONMENT","PB","TRACKMASTER","PB - TARGET"};
string[] series={"White","Green","Blue","Red","Black"};
dictionary stats;
uint account, statCount;
bool ready=false;
uint64 lastScan;
UI::Font@ headline;
class Track {
    string name, env, uid;
    uint number, pb, target;
    bool hasPB, isVR;
    int Key() const {
        if(sortKey==2) return int(pb);
        if(sortKey==3) return int(target);
        if(sortKey==4) return int(pb)-int(target);
        return int(number);
    }
    bool Missing() const {
        return ((sortKey==2 || sortKey==4) && !hasPB);
    }
    int opCmp(const Track &in b) const {
        if(Missing()!=b.Missing()) return Missing()?1:-1;
        int result=0;
        if(sortKey==1 && env!=b.env) result=env<b.env?-1:1;
        else if(Key()!=b.Key()) result=Key()<b.Key()?-1:1;
        if(result==0) return number==b.number?0:number<b.number?-1:1;
        return descending?-result:result;
    }
}
Track@[] tracks, filtered;
uint records, masters;
void Filter() {
    filtered.Resize(0);page=0;masters=0;records=0;
    string q=query.ToLower();
    for(uint i=0;i<tracks.Length;i++) {
        auto t=tracks[i];
        if(t.isVR!=vr || (environment!=envs[0] && t.env!=environment)) continue;
        if(q.Length>0 && !t.name.ToLower().Contains(q) && !t.uid.ToLower().Contains(q)) continue;
        filtered.InsertLast(t);
        if(t.hasPB){records++;if(t.pb<=t.target)masters++;}
    }
    filtered.SortAsc();
}

void Scan(){
    auto a=cast<CTrackMania>(GetApp());
    if(a is null || a.UserManagerScript is null) return;
    auto users=a.UserManagerScript;
    auto user=users.MainUser;
    if(user is null && users.Users.Length==1) @user=users.Users[0];
    if(user is null || !users.MainUserLogged) {
        ready=false;stats.DeleteAll();tracks.Resize(0);Filter();statCount=0;
        message="Waiting for a single signed-in Turbo player.";return;
    }
    auto id=user.Id;
    if(!ready || account!=id.Value) {
        account=id.Value;ready=true;tracks.Resize(0);Filter();stats.DeleteAll();statCount=0;
    }
    auto ac=a.AchievementsScriptManager;
    if(ac !is null) {
        stats.DeleteAll(); statCount=0;
        for(uint i=0;i<ac.Stats.Length;i++) {
            auto s=ac.Stats[i];
            if(s is null || s.StatDesc is null || s.UserId.Value!=account) continue;
            stats.Set(string(s.StatDesc.DisplayName),uint(s.Value));statCount++;
        }
    }
    message="Open the solo campaign board to load personal bests.";
    if(a.MenuManager is null || a.CurrentPlayground !is null) return;
    auto c=a.MenuManager.MenuCustom_CurrentManiaApp;
    if(c is null || c.DataMgr is null || c.ScoreMgr is null || c.DataMgr.Maps.Length<200) return;
    if(int(c.ScoreMgr.ScoreStatus_GetLocalStatus(id))!=3) { message="Waiting for Turbo to load local scores.";return; }
    auto maps=c.DataMgr.Maps;
    if(maps[0] is null || maps[199] is null || maps[0].NameForUi!="001" || maps[199].NameForUi!="200") return;
    Track@[] next;
    uint valid=0;
    for(uint i=0;i<maps.Length && i<240;i++){
        auto m=maps[i];if(m is null || m.MapUid=="") continue;
        Track t;t.number=i+1;t.uid=m.MapUid;t.name=m.NameForUi;t.env=m.CollectionName;
        t.isVR=t.name.StartsWith("VR_");
        if(i>=200 && !t.isVR) continue;
        t.target=m.TMObjective_AuthorTime;
        t.pb=c.ScoreMgr.Campaign_GetMapRecord(id,t.uid);
        t.hasPB=t.pb>0 && t.pb<0x7fffffff;
        if(t.hasPB) valid++;
        next.InsertLast(t);
    }
    if(next.Length<200) return;
    tracks=next;
    uint saved=page;Filter(); page=saved;message="";
    print("Campaign: "+tracks.Length+" maps, "+valid+" PBs, "+statCount+" Turbo counters.");
}

void Refresh(){
    lastScan=Time::Now;
    try{Scan();}catch{message="Could not read campaign data. Open the campaign board and refresh.";print(getExceptionInfo());}
}

void Main(){
    @headline=UI::LoadFont("DroidSans-Bold.ttf",24);
    sleep(500);
    Refresh();
    while(true) {
        sleep(1250);
        auto a=cast<CTrackMania>(GetApp());
        if(a is null)continue;
        if(a.CurrentPlayground !is null) {
            if(visible) visible=false;
            continue;
        }
        if((tracks.Length==0 || visible) && Time::Now-lastScan>5000 && a.MenuManager !is null) {
            auto c=a.MenuManager.MenuCustom_CurrentManiaApp;
            if(c !is null && c.DataMgr !is null && c.DataMgr.Maps.Length>=200 && tracks.Length==0) Refresh();
        }
    }
}
