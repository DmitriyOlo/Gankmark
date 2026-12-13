-- Two simultaneous public targets, one exact dossier and one accepted
-- warning path. Exercise the real alert card with the package simulator.
local base=arg and arg[1] or "."
local checks=0
local function check(ok,why) assert(ok,why);checks=checks+1 end
local function exercise(locale)
    local args=arg
    arg={base,"package"}
    local c=assert(loadfile(base.."/tests/run.lua"))()
    arg=args
    IsInInstance=function() return false,"none" end
    c.entities.player={guid="Player-1-Me",first="Local",last="Player",visible=true,player=true}
    local S={}
    for line in io.lines(base.."/Gankmark.toc") do
        local file=line:match("^([%w_]+%.lua)%s*$")
        if file then assert(loadfile(base.."/"..file))("Gankmark",S) end
    end
    local F,A,H,P,W=S.Features,S.Alerts,S.AlertHistory,S.Panels,S.LiveWatch
    local plays={}
    PlaySound=function(id) plays[#plays+1]=id;return true end
    S.db=S.Settings({language=locale,profile="danger",background=true,soundTarget="warning",soundWatch="off"})
    S.Locale:Initialize(S.db)
    S.Relations.Initialize();F.Initialize();S.Memory.Initialize()
    local function row(name,lo,hi)
        return {id="name:"..name,name=name,guid="Player-1-"..name,class="MAGE",level=45,
            targetsMe=true,active=true,rangeExact=not hi,rangeLo=lo,rangeHi=hi or lo}
    end
    local function scan(list,current,dt)
        c.advance(dt or 0.2)
        S.AlertCard.UpdateLive(P,list)
        local crossings=S.Perimeter:Scan(list)
        local events=current and {{kind="target",record=current}} or {}
        F.Consume(events,{},true,crossings,list)
        W:Update(list)
    end
    local a,b,other=row("Alpha",34),row("Beta",36),row("Other",12)
    other.targetsMe=false
    S.Memory.Update({a,b,other})
    c.drive(true)
    scan({a,other},a)
    check(P.bannerPriority==5 and not P.bannerFocus:IsVisible() and #plays==1,"one target with no death history")
    scan({a,b,other},b)
    check(P.bannerFocus:IsVisible() and P.bannerFocus:GetText()=="2" and P.bannerContext.cohortCount==1,
        "an earlier target counts immediately, a bystander does not")
    check(P.bannerName:GetText()==b.name and P:BannerActionName()==b.name,"unchanged dossier binding")
    check(P.bannerTitle:GetText()==(locale=="ruRU" and "ЦЕЛЯТСЯ В ТЕБЯ" or "TARGETING YOU"),"localized group heading")
    check(W.frame:IsVisible() and not W.frame.summary:IsVisible() and W.frame:GetHeight()==56,"no double count above two Guard rows")
    local stale,demo,hidden,alias=row("Stale",5),row("Demo",5),row("Hidden",5),row("Alias",5)
    stale.lastSeen=GetTime()-2;demo.demo=true;hidden.targetsMe=c.secret;alias.guid=b.guid
    S.AlertCard.UpdateLive(P,{a,a,b,other,stale,demo,hidden,alias})
    check(P.bannerFocus:GetText()=="2","aliases, stale, secret, duplicate and demo rows cannot inflate focus")
    for i=1,16 do scan({a,b}) end
    a=row("Alpha",10,20)
    scan({a,b})
    check(H.serial==2 and #plays==1,"no crossing after just one reading")
    scan({a,b})
    check(P.bannerContext.closing and P.bannerContext.radius==20 and P.bannerPriority==5,"unmarked targeter crosses")
    check(P.bannerName:GetText()=="Alpha" and P.bannerFocus:GetText()=="2" and
        P.bannerCount:GetText()==(locale=="ruRU" and "СБЛИЖЕНИЕ" or "RANGE CLOSED"),"combined focus and lead range")
    check(#plays==2 and plays[2]==8959 and H.serial==3 and H.entries[1].reason=="Ты в цели, дистанция сократилась"
        and H.entries[1].important,"one new target-channel cue and one history entry")
    check(#F.journal==2 and not S.db.watchlist.Alpha,"crossing adds no encounter or manual tag")
    b.targetsMe=false
    scan({a,b})
    check(not P.bannerFocus:IsVisible() and P.bannerCount:GetText()=="" and
        P.bannerTitle:GetText()==(locale=="ruRU" and "ТЫ В ЦЕЛИ  /  ДО 20 ЯРДОВ" or "TARGETING YOU  /  WITHIN 20 YD"),
        "dropping to one target retains a verified crossing")
    a.rangeConflict=true;scan({a,b})
    check(P.bannerPriority==5 and P.bannerTitle:GetText()==S.L("ЦЕЛЯТСЯ В ТЕБЯ") and not P.bannerContext.radius,
        "conflict removes range only")
    a.rangeConflict=nil
    b.targetsMe=true
    scan({a,b});check(P.bannerFocus:IsVisible() and #plays==2,"cooldown cannot hide a new simultaneous focus")
    local d=row("Delta",15)
    scan({b,d})
    check(not P.bannerFocus:IsVisible() and P.bannerPriority==1 and P.bannerName:GetText()=="Alpha"
        and W.frame.summary:IsVisible(),"lost lead cannot borrow another threat or suppress Guard")
    check(#plays==2 and H.serial==3,"live changes do not emit audio or history")
    local function cross(name)
        scan({row(name,21)});scan({row(name,20)});scan({row(name,20)})
    end
    cross("Alpha")
    check(H.serial==3,"named flapping suppressed")
    c.advance(31);scan({a});check(H.serial==3,"no timer replay")
    cross("Alpha")
    check(H.serial==4 and #plays==3,"fresh crossing after 30 seconds")
    S.db.soundTarget="off";c.advance(8);cross("Silent")
    check(H.serial==5 and #plays==3,"explicit target sound mute")
    S.db.soundTarget="alarm";S.db.sound=false;c.advance(8);cross("Global")
    check(H.serial==6 and #plays==3,"global sound mute")
    S.db.sound=true;c.advance(8)
    local quick=row("Quick",32)
    scan({quick},quick);scan({row("Quick",11)});scan({row("Quick",10)})
    check(H.serial==8 and #plays==4 and P.bannerContext.closing,"rapid escalation respects sound gap")
    for _,why in ipairs({"mute","quiet","silent","off","boundary","conflict","replaced","gap","lost","uncertain","target","secret","dead"}) do
        local n="Test"..why
        scan({row(n,33)})
        local r=row(n,11)
        if why=="mute" then S.Context.snoozeUntil=GetTime()+4
        elseif why=="quiet" then S.Context.quiet=true
        elseif why=="silent" then S.db.profile="silent"
        elseif why=="off" then S.db.watchRadius=0
        elseif why=="boundary" then S.db.watchRadius=30
        elseif why=="conflict" then r.rangeConflict=true
        elseif why=="replaced" then r.guid="Player-1-Changed"
        elseif why=="gap" then c.advance(2)
        elseif why=="lost" then r=nil
        elseif why=="uncertain" then r=row(n,10,30)
        elseif why=="target" then r.targetsMe=false;S.db.watchlist[n]=true
        elseif why=="secret" then r.rangeLo=c.secret
        elseif why=="dead" then c.entities.player.dead=true end
        scan({r})
        S.Context.snoozeUntil=nil;S.Context.quiet=false;S.db.profile="danger";S.db.watchRadius=20;c.entities.player.dead=false
        scan({row(n,11)});scan({row(n,10)})
        check(H.serial==8 and not F.cooldown["closing:"..n],"no fabricated crossing after "..why)
    end
    c.drive(false)
end
exercise("ruRU")
exercise("enUS")
print("Focus and closing range: "..checks.." checks passed")
