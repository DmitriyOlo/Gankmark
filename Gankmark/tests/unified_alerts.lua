-- Real alert policy with lightweight widgets. Live rendering never creates
-- audio or history entries, even if targeting changes during a cooldown.
local base=arg and arg[1] or "."
local S,checks,now,wall,played={},0,100,1800000000,{}
local function check(ok,label) assert(ok,label);checks=checks+1 end
local me="Player-1-ME"
GetTime=function() return now end
GetServerTime=function() return wall end
UnitGUID=function(unit) if unit=="player" then return me end end
IsInInstance=function() return false,"none" end
date=os.date
PlaySound=function(id) played[#played+1]=id;return true end
for _,file in ipairs({"Compat","Locale","LocaleCore","LocaleStats","LocaleRoster","LocaleAlerts",
    "Range","Features","Context","Alerts","AlertCard","AlertHistory","LiveWatch"}) do
    assert(loadfile(base.."/"..file..".lua"))("Gankmark",S)
end
S.db=S.Settings({language="enUS",banners=false,soundGap=3})
S.Locale:Initialize(S.db)
S.Memory={WallNow=function() return wall end}
local A,H=S.Alerts,S.AlertHistory
local name,guid="Yellow Raven","Player-1-ONE"
local function send(kind,priority,who,force)
    return A:Deliver(force,"Notice",name,priority,nil,{name=name,kind=kind,leadGUID=who or guid})
end
check(send("new",1) and #played==1,"first sound")
now=103.2
check(send("return",3) and #played==1 and H.serial==2,"return is visible and recorded without a second sound")
now=103.3
check(send("target",5) and #played==2 and played[2]==8960,"real escalation can interrupt lower cue")
now=106.5
check(send("target",5) and #played==2 and H.serial==4,"accepted target update stays quiet")
check(not send("target",5) and H.serial==4,"immediate duplicate still rejected")
now=109.6
check(send("target",5) and #played==3,"quiet updates never extend audio suppression")
now=112.7
check(send("target",5,"Player-1-TWO") and #played==4,"different public GUID does not inherit suppression")
now=116
check(send("new",1) and #played==5,"original identity can alert again")
now=119.2
check(send("stealth",4) and #played==6,"stealth cast has a distinct warning")
now=123
check(send("return",4) and #played==7,"dangerous return is audible")
now=126.2
check(send("near",4) and #played==7 and H.entries[1].important,"nearby fact updates history silently")
local before=H.serial
S.db.soundTarget="off"
check(send("target",5) and #played==7 and H.serial==before+1,"channel mute still delivers a card")
S.db.soundTarget="alarm";S.db.sound=false
now=130
check(send("target",5) and #played==7,"master sound mute")
S.db.sound=true;S.Context.snoozeUntil=135
check(not send("target",5) and H.serial==before+2 and #played==7,"snooze blocks all delivery")
now=136
local soundAt=S.lastSound
check(send("target",5,nil,true) and #played==8 and H.serial==before+2 and S.lastSound==soundAt,"preview stays independent")
check(send("target",5) and #played==9,"preview cannot block a new cue")

local methods={}
local function widget() return setmetatable({},{__index=methods}) end
methods.CreateTexture=widget
function methods:SetText(text) self.text=text end
function methods:SetWidth(value) self.width=value end
function methods:SetHeight(value) self.height=value end
function methods:IsShown() return true end
for _,method in ipairs({"SetPoint","SetSize","SetColorTexture","SetJustifyH","ClearAllPoints",
    "SetTextColor","SetWordWrap","Show","Hide"}) do methods[method]=function() end end
local p={banner=widget()}
local C=S.AlertCard
C.Build(p,p.banner,widget)
p.bannerDetail.IsTruncated=function() return true end
local row={name=name,id="name:"..name,active=true,class="ROGUE",guid=guid,
    level=57,rangeLo=23,rangeHi=23,rangeExact=true,lastSeen=now}
local death={source="death_recap",count=2,lastAt=wall-86400*3,lastZone="Stranglethorn Vale",lastSubZone="Booty Bay"}
S.db.relations={people={[name]={victims={[me]=death}}}}
local function paint()
    local detail,ctx=S.Features.AlertContext(row,"return",false)
    p.bannerPriority=4
    p.bannerContext={name=name,leadGUID=guid,tracking=true,classFile=ctx.classFile,level=ctx.level,lastRange=ctx.rangeText}
    C.Paint(p,"Recognized",name,4,detail,ctx)
end
paint()
check(p.bannerDetail.text:find("Killed you 2 times",1,true) and p.bannerDetail.text:find("3 days ago",1,true),"count and age")
check(p.bannerPrevious.text:find(death.lastZone,1,true) and p.bannerPrevious.text:find(death.lastSubZone,1,true),"long place uses second line")
check(p.bannerMeta.text:find("23 yd",1,true) and p.bannerName.text==name,"name and current distance")
before=H.serial
row.targetsMe=true;row.motion="in";row.motionUntil=now+0.5
C.UpdateLive(p,{row})
check(p.bannerPriority==5 and p.bannerTitle.text=="TARGETING YOU" and p.bannerMotion.text=="CLOSER","target and movement share a card")
check(p.bannerMeta.text:find("23 yd",1,true) and p.bannerPrevious.text:find(death.lastZone,1,true),"range and verified death retained")
check(H.serial==before and #played==9,"live-only changes stay silent")
S.Panels=p;S.db.banners=true;S.db.liveWatch="risks"
S.LiveWatch:Update({row})
check(not S.LiveWatch.frame,"one target with movement on the card needs no extra strip")
now=now+0.6
C.UpdateLive(p,{row})
check(p.bannerMotion.text=="" and p.bannerMeta.width==245,"motion expires without a range change")
row.rangeConflict=true;row.motionUntil=now+2
C.UpdateLive(p,{row})
check(p.bannerMotion.text=="" and not p.bannerMeta.text:find("23",1,true),"conflicting distance clears both fields")
row.rangeConflict=nil;row.guid=nil
C.UpdateLive(p,{row})
check(not p.bannerContext.tracking and p.bannerTitle.text=="LAST SEEN" and p.bannerPriority==1,"missing bound identity clears live state")
row.guid=guid;row.targetsMe=false;row.motion="out"
S.Locale:Initialize({language="ruRU"})
paint()
check(p.bannerMotion.text=="ДАЛЬШЕ" and p.bannerContext.lastMotion=="out","movement on first paint")
C.UpdateLive(p,{row})
check(p.bannerMotion.text=="ДАЛЬШЕ" and p.bannerDetail.text:find("Убивал тебя 2 раза",1,true),"Russian motion and death inflection")
row.lastSeen=now-2
C.UpdateLive(p,{row})
check(p.bannerMotion.text=="" and not p.bannerContext.tracking and not p.bannerMeta.text:find("23",1,true),"expired observation cannot retain a range")
local _,stale=S.Features.AlertContext(row,"return")
check(not stale.rangeText and not stale.motion,"expired snapshot does not seed live movement")
me="Player-1-ALT";row.lastSeen=now
paint()
check(p.bannerDetail.text=="" and p.bannerPrevious.text=="","another character never inherits this death")
local tags={{key="targeted",label="Выбирал тебя целью",source="observation"}}
S.Relations={Tags=function() return tags end}
row.targetsMe=true
local detail,ctx=S.Features.AlertContext(row,"target")
check(not detail and ctx.relationText:find(tags[1].label,1,true),"first targeting event does not imply a previous encounter")
tags[2]={key="friend",label="Приятель",source="manual"}
detail=S.Features.AlertContext(row,"new")
check(detail=="Твоя отметка: Приятель","use a distinct detail instead of a duplicate")
row.targetsMe=false
detail=S.Features.AlertContext(row,"return")
check(detail=="В истории: Выбирал тебя целью","historical targeting remains useful on a later sighting")
print("unified alerts: "..checks.." checks passed")
