-- Simulate both shipped locales. The alert example must never go through
-- live delivery, even with a matching name in the real journal.
local base=arg and arg[1] or "."
local checks=0
local function check(value,msg) assert(value,msg);checks=checks+1 end
local function click(control)
    assert(control:IsVisible(),"hidden action")
    assert(control:GetScript("OnClick"))(control,"LeftButton")
end
local function copy(t)
    if type(t)~="table" then return t end
    local out={}
    for k,v in pairs(t) do out[k]=copy(v) end
    return out
end
local function equal(a,b)
    if type(a)~=type(b) then return false end
    if type(a)~="table" then return a==b end
    for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
local function run(locale)
    local args=arg;arg={base,"package"}
    local c=assert(loadfile(base.."/tests/run.lua"))()
    arg=args
    for _,method in ipairs({"SetJustifyV","SetVerticalScroll","SetRotation","SetPushedTexture","SetNormalTexture",
        "SetBlendMode","SetVertexColor","SetDrawLayer","SetHitRectInsets"}) do c.methods[method]=function() end end
    GetLocale=function() return locale end
    IsInInstance=function() return false,"none" end
    Minimap=CreateFrame("Frame","Minimap",UIParent)
    Minimap:SetSize(150,150)
    c.entities.player={guid="Player-1-ME",first="Local",last="Player",visible=true,player=true}
    local name=locale=="enUS" and "Raven Quietstep" or "Ворон Тихий"
    GankmarkDB={language=locale,enabled=false,sound=false,watchlist={[name]=true},
        notes={[name]="PRIVATE"},filter="my filter",managePlates=false}
    local S={}
    for line in io.lines(base.."/Gankmark.toc") do
        local file=line:match("^([%w_]+%.lua)%s*$")
        if file then assert(loadfile(base.."/"..file))("Gankmark",S) end
    end
    local f=S.TestHooks.eventFrame
    f.scripts.OnEvent(f,"ADDON_LOADED","Gankmark")
    f.scripts.OnEvent(f,"PLAYER_LOGIN")
    check(S.db and not S.db.enabled and not S.db.background,"paused start")
    local writes,sounds=0,0
    C_CVar.SetCVar=function() writes=writes+1 end
    PlaySound=function() sounds=sounds+1 end
    local p=S.Panels
    local initial=copy(S.db)
    c.drive(true)
    S.Command("test")
    local d=p.demoView
    check(d and d.alert:IsVisible() and not d.dossier:IsVisible(),"disabled test must preview safely")
    check(d.banner~=p.banner and not p.bannerContext and not p.banner,"real banner unchanged")
    check(d.bannerName:GetText()==name and d.bannerMotion:GetText()~="","example identity and approach")
    local history=d.bannerDetail:GetText()..d.bannerPrevious:GetText()
    check(history:find(locale=="enUS" and "8 days ago" or "8 дней назад",1,true),"example date")
    check(history:find(locale=="enUS" and "Stranglethorn Vale" or "Тернистая долина",1,true),"example place")
    check(not history:find("PRIVATE",1,true) and not d.banner.protected,"no actual writing or targeting")
    click(d.open)
    check(d.dossier:IsVisible() and not d.alert:IsVisible() and d.dossierName:GetText()==name,"same fictional dossier")
    check(not S.Book.root or not S.Book.root:IsVisible(),"real dossier is closed")
    click(d.back)
    check(d.open:IsVisible() and not d.back:IsVisible(),"back to exact example")
    click(d.open)
    S.Command("demo")
    check(d==p.demoView and d.open:IsVisible(),"reopen starts at first step without rebuilding")
    check(equal(initial,S.db) and not S.UI.preview,"demo changed saved settings or preview roster")
    check(S.AlertHistory.serial==0 and S.Session.revision==0 and not S.alertUntil and not S.lastSound,"demo delivery side effect")
    c.drive(false)
    click(d.home)
    check(not p.demoWindow:IsShown() and p.settings:IsVisible() and p.activeTab=="home","settings return path")
    check(p.homeDemo.caption==(locale=="enUS" and "Try an alert >" or "Пример тревоги >"),"localized preview action")
    check(p.homeQuesting.caption==(locale=="enUS" and "Quiet questing" or "Спокойная прокачка"),"localized questing action")
    p:SelectTab("observe")
    check(p.plateMode:GetText()==(locale=="enUS" and "You manage nameplates" or "Пластины настраиваешь ты"),"manual nameplates")
    S.db.managePlates=true
    p:Sync()
    check(p.plateMode:GetText():find("Gankmark.-MAX"),"managed nameplates")
    S.db.managePlates=false
    S.Detection.pending="restore"
    p:Sync()
    check(p.plateMode:GetText():find(locale=="enUS" and "after combat" or "После боя",1,true),"deferred restore")
    S.Detection.pending=false
    p:SelectTab("home");p:Sync()
    local buttons={p.homeReplay,p.homeQuesting,p.homeFull,p.homeDemo,p.homeSession,p.homeGuard,p.homeRecent,p.homeRivals,
        p.homeProfiles.all,p.homeProfiles.danger,p.homeProfiles.silent,p.homeBackground,p.homeObservation,p.homeAlertSettings}
    for i,b in ipairs(buttons) do
        local x,y=b.points.TOPLEFT.x,-b.points.TOPLEFT.y
        check(x>=0 and y>=0 and x+b.w<=p.tabs.home.w and y+b.h<=p.tabs.home.h,"home control outside panel")
        for j=1,i-1 do
            local a=buttons[j]
            local ax,ay=a.points.TOPLEFT.x,-a.points.TOPLEFT.y
            assert(x>=ax+a.w or y>=ay+a.h or ax>=x+b.w or ay>=y+b.h,"overlapping home controls")
        end
    end
    S.Command("snooze 5")
    local paused=S.Context.snoozeUntil
    click(p.homeQuesting)
    check(S.db.background and S.db.profile=="danger" and p.homeQuesting.selected and not p.homeFull.selected,"combined questing")
    click(p.homeQuesting)
    check(S.db.background and S.db.profile=="danger","reselect is idempotent")
    click(p.homeFull)
    check(not S.db.background and S.db.profile=="all" and p.homeFull.selected,"restore full roster")
    click(p.homeProfiles.silent)
    click(p.homeQuesting)
    check(S.db.profile=="silent" and S.db.background,"silent journal preserved")
    click(p.homeFull)
    check(S.db.profile=="silent" and not S.db.background and paused==S.Context.snoozeUntil,"explicit mute retained")
    initial.profile="silent"
    check(equal(initial,S.db) and writes==0 and sounds==0,"preferences, plates, notes or sound changed")
    click(p.homeSession)
    check(S.Session.frame:IsVisible() and not p.settings:IsVisible(),"session opened")
    S.Command("demo")
    check(not S.Session.frame:IsVisible() and p.demoWindow:IsVisible(),"example replaces session")
    S.Command("session")
    check(S.Session.frame:IsVisible() and not p.demoWindow:IsVisible(),"session replaces example")
    click(S.Session.settings)
    click(p.homeDemo)
    check(d.open:IsVisible() and not p.settings:IsVisible(),"home preview shortcut")
    click(p.demoWindow.panelClose)
    S.Command("on")
    local live="Real Enemy"
    p:Banner("Live",live,5,nil,{kind="target",name=live,targetsMe=true})
    local prior=p.bannerContext
    S.Command("demo");click(d.open);click(d.back)
    check(prior and p.bannerContext==prior and p.bannerName:GetText()==live and p.banner:IsShown(),
        "example overwrote a real warning")
    for stage,err in pairs(S.Runtime.failures) do error(stage.." "..err.message) end
end
run("enUS");run("ruRU")
print("PASS welcome: "..checks.." assertions (simulated Lua 5.1)")
