-- Detection/model audit regressions. Lua 5.1 API simulation, not a WoW client.
local base=arg and arg[1] or "."
local checks=0
local function check(value,description) assert(value,description);checks=checks+1 end
local S={}
local now,combat=100,false
local entities,hooks={},{}
local secret=setmetatable({}, {__index=function() error("indexed secret") end,__tostring=function() error("formatted secret") end,__lt=function() error("compared secret") end})
issecretvalue=function(value) return rawequal(value,secret) end
GetTime=function() return now end
InCombatLockdown=function() return combat end
local function entity(unit,api)
    if hooks[api] then local callback=hooks[api];hooks[api]=nil;callback(unit) end
    return entities[unit]
end
UnitExists=function(unit) return entity(unit,"exists")~=nil end
UnitGUID=function(unit) local e=entity(unit,"guid");return e and e.guid end
UnitName=function(unit) local e=entity(unit,"name");if e then return e.first,e.last end end
UnitIsPlayer=function(unit) local e=entity(unit,"player");return e and e.player end
UnitIsVisible=function(unit) local e=entity(unit,"visible");return e and e.visible end
UnitIsDeadOrGhost=function(unit) local e=entity(unit,"dead");return e and e.dead or false end
UnitFactionGroup=function(unit) local e=entity(unit,"faction");return e and e.faction end
UnitCanAttack=function(_,unit) local e=entity(unit,"attackable");return e and e.hostile or false end
UnitIsEnemy=UnitCanAttack
UnitIsUnit=function(unit,other)
    if unit~="target" and unit:match("target$") and other=="player" then local e=entities[unit:sub(1,-7)];return e and e.targetsMe or false end
    return entities[unit] and entities[other] and entities[unit]==entities[other] or false
end
UnitClass=function(unit) local e=entity(unit,"class");if e then return e.className,e.class end end
UnitLevel=function(unit) local e=entity(unit,"level");return e and e.level end
GetGuildInfo=function(unit) local e=entity(unit,"guild");return e and e.guild end
UnitHealth=function(unit) local e=entity(unit,"health");return e and e.hp end
UnitHealthMax=function(unit) local e=entity(unit,"maximum");return e and e.maxHP end
UnitHealthPercent=function(unit) local e=entity(unit,"percent");return e and e.percent end
CurveConstants={ScaleTo100={}}
UnitDistanceSquared=function(unit) local e=entity(unit,"distance");if e and e.exact then return e.exact*e.exact,true end end
local rangeCalls=0
C_Item={IsItemInRange=function() rangeCalls=rangeCalls+1 end}
C_Spell={IsSpellInRange=function() rangeCalls=rangeCalls+1 end}
IsInRaid=function() return false end
GetNumSubgroupMembers=function() return 0 end
for _,name in ipairs({"Compat.lua","Health.lua","Range.lua","Detection.lua","Model.lua"}) do assert(loadfile(base.."/"..name))("Gankmark",S) end
S.db={plateBackup={},rangeMode="custom",range=60,retention=60}
local function enemy(name,guid,distance)
    return {first=name,last="Player",guid=guid,player=true,visible=true,dead=false,faction="Horde",hostile=true,
        className="Маг",class="MAGE",level=60,hp=2500,maxHP=5000,exact=distance}
end
local function reset()
    entities={player={first="Own",last="Player",guid="ME",player=true,visible=true,faction="Alliance"}}
    hooks={};rangeCalls=0;S.Range.disabled=false;S.Range.spells={}
end
reset();entities.nameplate1=enemy("Original","A",15)
local row=S.Model.ReadUnit("nameplate1")
check(row and row.name=="Original Player" and row.guid=="A" and row.hp==2500 and row.rangeLo==15,"stable public record retains exact identity health and distance")
local stages={"player","faction","class","health","maximum","percent","distance"}
for _,stage in ipairs(stages) do
    reset();entities.nameplate1=enemy("Original","A",15)
    hooks[stage]=function() entities.nameplate1=enemy("Replacement","B",3);entities.nameplate1.targetsMe=true end
    check(S.Model.ReadUnit("nameplate1")==nil,"token replacement during "..stage.." cannot mix player identities")
end
reset();entities.nameplate1=enemy("Original","A",15)
hooks.health=function() entities.nameplate1=nil end
check(S.Model.ReadUnit("nameplate1")==nil,"unit disappearance during health sampling discards the observation")
reset();entities.nameplate1=enemy("Original","A",15)
hooks.health=function() entities.nameplate1.dead=true end
check(S.Model.ReadUnit("nameplate1")==nil,"newly dead unit is not emitted as an active threat")
reset();entities.nameplate1=enemy("Original","A",15)
hooks.health=function() entities.nameplate1.visible=false end
check(S.Model.ReadUnit("nameplate1")==nil,"loss of visibility during sampling discards current observation")
reset();entities.nameplate1=enemy("Public",secret,15)
row=S.Model.ReadUnit("nameplate1")
check(row and row.name=="Public Player" and row.guid==nil,"consistently unavailable GUID does not suppress a stable public full name")
entities.nameplate1.first=secret;entities.nameplate1.guid="PublicGUID"
row=S.Model.ReadUnit("nameplate1")
check(row and not row.name and row.id=="PublicGUID","public GUID-only identity remains displayable without invented name")
entities.nameplate1.guid=secret
check(S.Model.ReadUnit("nameplate1")==nil,"fully unavailable identity is excluded")
reset();entities.nameplate1=enemy("Original","A",15)
hooks.health=function() entities.nameplate1.guid=secret end
check(S.Model.ReadUnit("nameplate1")==nil,"identity visibility changes during the sample are retried on a later scan")
reset();entities.nameplate1=enemy("Original","A",15)
local state=S.Model.New();S.Model.Refresh(state,{"nameplate1"},100)
hooks.health=function() entities.nameplate1=enemy("Replacement","B",3);entities.nameplate1.targetsMe=true end
local list,alerts,events=S.Model.Refresh(state,{"nameplate1"},101)
check(#list==1 and not list[1].active and list[1].name=="Original Player" and list[1].unit==nil,"failed identity sample demotes the old record to an untargetable snapshot")
local targeting=false;for _,e in ipairs(events) do if e.kind=="target" then targeting=true end end
check(not targeting and #alerts==0,"mixed sample creates no targeting event or alert under either name")
list,alerts,events=S.Model.Refresh(state,{"nameplate1"},102)
check(state.activeCount==1 and state.staleCount==1 and list[1].name=="Replacement Player" and list[1].targetsMe,"next stable scan observes the replacement under its own exact name")
S.Model.Refresh(state,{},160.9)
check(state.byId["name:Original Player"]~=nil,"snapshot remains until full sixty-second retention expires")
S.Model.Refresh(state,{},161)
check(state.byId["name:Original Player"]==nil,"snapshot expires exactly after sixty seconds from loss")
reset();entities.nameplate1=enemy("Original","A",15);entities.target=entities.nameplate1
state=S.Model.New();list,alerts,events=S.Model.Refresh(state,{"target","nameplate1"},200)
check(state.activeCount==1 and #list==1 and #list[1].tokens==2 and list[1].sources.target and list[1].sources.plate,"multiple stable tokens are deduplicated without losing evidence sources")
for _,tokens in ipairs({{"target","nameplate1"},{"nameplate1","target"}}) do
    reset();entities.target=enemy("Original","A",15);entities.target.first=secret
    entities.nameplate1=enemy("Original","A",15)
    state=S.Model.New();list,alerts,events=S.Model.Refresh(state,tokens,200)
    check(#list==1 and state.activeCount==1 and list[1].name=="Original Player" and list[1].id=="name:Original Player"
        and list[1].guid=="A" and list[1].sources.target and list[1].sources.plate,"same public GUID deduplicates anonymous and named tokens in either order")
end
reset();entities.nameplate1=enemy("Original","A",15);entities.nameplate1.first=secret
state=S.Model.New();S.Model.Refresh(state,{"nameplate1"},200)
entities.nameplate1.first="Original";list=S.Model.Refresh(state,{"nameplate1"},201)
check(#list==1 and state.activeCount==1 and state.staleCount==0 and not state.byId.A and list[1].name=="Original Player","GUID-only to named transition does not leave a duplicate stale alias")
entities.nameplate1.first=secret;list=S.Model.Refresh(state,{"nameplate1"},202)
check(#list==1 and state.activeCount==1 and state.staleCount==0 and not list[1].name and list[1].id=="A","name becoming unavailable stays anonymous without inheriting a cached public name")
entities.nameplate1.first="Original";S.Model.Refresh(state,{"nameplate1"},203)
entities.nameplate2=enemy("Near","B",3);entities.nameplate3=enemy("Unknown","C",nil)
list=S.Model.Refresh(state,{"nameplate1","nameplate2","nameplate3"},204)
check(list[1].name=="Near Player" and list[2].name=="Original Player" and list[3].name=="Unknown Player","range sort keeps known nearest first and unknown distance last")
reset();entities.nameplate1=enemy("Original","A",15)
hooks.distance=function() S.Range.disabled=true end
local lo,hi,exact,evidence=S.Range.Get("nameplate1")
check(lo==nil and hi==nil and evidence.status=="disabled" and rangeCalls==0,"synchronous exact-range refusal discards numbers and stops fallback probes")
S.Range.Get("nameplate1")
check(rangeCalls==0,"disabled range capability remains passive on later calls")
S.Range.disabled=false;entities.nameplate1.exact=nil;entities.nameplate1.hostile=false
lo,hi,exact,evidence=S.Range.Get("nameplate1")
check(lo==nil and evidence.status=="unattackable" and rangeCalls==0,"nonattackable opposite-faction players do not receive harmful range probes")
local record={};entities.nameplate1.hp=secret;entities.nameplate1.maxHP=secret;entities.nameplate1.percent=secret
S.Health.Sample(record,"nameplate1")
check(record.hp==nil and record.maxHP==nil and record.hasHP and record.hasMax and record.hasPercent,"secret health remains display-only without numeric derivation")
local function widget() return {SetText=function(self,value) self.text=value end,SetMinMaxValues=function() end,SetValue=function(self,value)self.value=value end,SetFormattedText=function(self,format,...)self.format=format;self.args={...}end} end
local widgets={hpText=widget(),percent=widget(),bar=widget()};S.Health.Draw(widgets,record)
check(rawequal(widgets.bar.value,secret) and rawequal(widgets.hpText.args[1],secret),"secret display data goes straight to native display setters")
entities.nameplate1.hp=1250;entities.nameplate1.maxHP=5000;entities.nameplate1.percent=nil
S.Health.Sample(record,"nameplate1")
check(record.displayPercent==25 and record.hp==1250 and record.maxHP==5000,"public health fallback computes an honest percentage")
entities.nameplate1.maxHP=0;S.Health.Sample(record,"nameplate1")
check(not record.hasPercent,"zero maximum does not cause division by zero or fake percent")
entities.nameplate1.maxHP=1150;S.Health.Sample(record,"nameplate1")
check(not record.hasPercent and not record.hasMax and not record.maxHP and record.hp==1250,"out-of-sync health values do not produce 109% health")
entities.nameplate1.percent=-1;entities.nameplate1.maxHP=5000
S.Health.Sample(record,"nameplate1")
check(record.hasPercent and record.displayPercent==25,"out-of-range public percent falls back to one complete sample")
entities.nameplate1.hp=-1;entities.nameplate1.percent=104
S.Health.Sample(record,"nameplate1")
check(not record.hasPercent and not record.hasHP and not record.hp,"negative public HP and invalid percentages stay unknown")
-- Applying our CVars again must preserve the latest external preference.
local cvars={nameplateMaxDistance="45"};local refuse=false;local writes=0
C_CVar={GetCVar=function(name)return cvars[name]end,SetCVar=function(name,value)writes=writes+1;if refuse then return false end;cvars[name]=value end}
S.db.plateBackup={};S.Detection.Configure()
check(cvars.nameplateMaxDistance=="60" and S.db.plateBackup.nameplateMaxDistance.original=="45","initial CVar apply stores the original preference")
local initialWrites=writes
S.Detection.Configure(false,true)
check(writes==initialWrites,"login does not repeat unchanged plate requests")
cvars.nameplateMaxDistance="75"
combat=true;S.Detection.Configure(false,true)
check(S.Detection.pending=="login","login stays distinct from a manual plate action while in combat")
combat=false;S.Detection.Configure(false,true)
check(writes==initialWrites and cvars.nameplateMaxDistance=="75" and S.Detection.status.nameplateMaxDistance.external,
    "login preserves manual changes and identifies the external owner")
S.db.range=100;S.Detection.Configure()
check(cvars.nameplateMaxDistance=="100" and S.db.plateBackup.nameplateMaxDistance.original=="75","reapply adopts an intervening user setting as the restore value")
S.Detection.Configure(true)
check(cvars.nameplateMaxDistance=="75" and S.db.plateBackup.nameplateMaxDistance==nil,"restore returns to the latest external preference")
S.Detection.Configure();cvars.nameplateMaxDistance="90";local before=writes;S.Detection.Configure(true)
check(cvars.nameplateMaxDistance=="90" and writes==before and next(S.db.plateBackup)==nil,"restore does not overwrite a later external change")
S.Detection.Configure();refuse=true;local done,reason=S.Detection.Configure(true)
check(cvars.nameplateMaxDistance=="100" and S.db.plateBackup.nameplateMaxDistance.original=="90","failed restore retains its backup for retry")
check(done and reason=="partial","unfinished restoration exposes a distinct status instead of a false success message")
refuse=false;S.Detection.Configure(true)
check(cvars.nameplateMaxDistance=="90" and next(S.db.plateBackup)==nil,"retry can restore the preserved original after a refusal")
S.Detection.Configure()
local get=C_CVar.GetCVar
C_CVar.GetCVar=function()return nil end
done,reason=S.Detection.Configure(true)
check(done and reason=="partial" and S.db.plateBackup.nameplateMaxDistance.original=="90","inaccessible current setting is not reported as successfully restored")
C_CVar.GetCVar=get
S.Detection.Configure(true)
check(cvars.nameplateMaxDistance=="90" and next(S.db.plateBackup)==nil,"restoration can resume after the setting becomes accessible")
combat=true;before=writes;check(not S.Detection.Configure() and writes==before and S.Detection.pending=="apply","combat defers CVar writes")
combat=false;S.Detection.Configure();check(not S.Detection.pending,"out-of-combat apply clears pending state")
local originalSetter=C_CVar.SetCVar
C_CVar.SetCVar=nil;done,reason=S.Detection.Configure()
check(not done and reason=="unavailable" and not S.Detection.pending,"missing CVar setter is not confused with combat deferral")
C_CVar.SetCVar=function()writes=writes+1;S.Detection.disabled=true end
S.db.rangeMode="max";cvars.nameplateShowEnemies="0";before=writes
done,reason=S.Detection.Configure()
check(not done and reason=="restricted" and writes==before+1,"synchronous CVar capability refusal stops the entire batch before retries or later writes")
before=writes;done,reason=S.Detection.Configure(true)
check(not done and reason=="restricted" and writes==before and not S.Detection.pending,"later configuration requests remain passive until the disabled capability is reset")
S.Detection.disabled=nil;C_CVar.SetCVar=originalSetter
-- A public list can contain inaccessible frames; never index a secret member.
reset();entities.nameplate150=enemy("Public","P",10);entities.nameplate151=enemy("Wrapped","W",10)
C_NamePlate={GetNamePlates=function()return {secret,"bad entry",{namePlateUnitToken=secret,UnitFrame=secret},{namePlateUnitToken="nameplate150"},{UnitFrame={unit="nameplate151"}}}end}
local ok=pcall(S.Detection.Discover)
check(ok and S.Detection.plates.nameplate150 and S.Detection.plates.nameplate151,"discovery skips inaccessible plate entries but retains public replacement-UI tokens")
reset()
entities.nameplate1=enemy("Fallback","D",20);entities.nameplate156=enemy("Later","L",20)
S.Detection.plates={}
local protected=setmetatable({},{__index=function() error("forbidden frame") end})
C_NamePlate.GetNamePlates=function()
    return {protected,{namePlateUnitToken="nameplate155",UnitFrame=protected},{UnitFrame=protected},{namePlateUnitToken="nameplate156"}}
end
ok=pcall(S.Detection.Discover)
check(ok and S.Detection.plates.nameplate1 and S.Detection.plates.nameplate156,"one unreadable plate cannot block later entries or fallback discovery")
entities.nameplate150=enemy("Public","P",10);entities.nameplate151=enemy("Wrapped","W",10)
UnitTokenFromGUID=function(guid) if guid=="P" then return "nameplate150" end end
S.Detection.Recover({old={guid="P"},wrong={guid="W"}})
check(S.Detection.recovered.nameplate150=="P","GUID recovery requires the resolved token to keep the same public identity")
entities.nameplate150.guid="REUSED";S.Detection.Recover({old={guid="P"}})
check(next(S.Detection.recovered)==nil,"reused recovery token cannot adopt its former player's record")
print("Detection: "..checks.." checks passed")
