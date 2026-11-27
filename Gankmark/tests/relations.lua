-- Lua 5.1: social choices and confirmed, victim-scoped history.
local base=arg and arg[1] or "."
local checks=0
local function check(ok,why) assert(ok,why);checks=checks+1 end
local wall,mono,me=1800000000,100,"Player-1-Owner"
local secret=setmetatable({},{__tostring=function() error("secret string") end,__index=function() error("secret field") end})
issecretvalue=function(value) return rawequal(value,secret) end
GetServerTime=function() return wall end;GetTime=function() return mono end
UnitGUID=function(unit) if unit=="player" then return me end end
GetRealZoneText=function() return "Красногорье" end;date=os.date
local S={}
assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
assert(loadfile(base.."/Memory.lua"))("Gankmark",S)
assert(loadfile(base.."/Relations.lua"))("Gankmark",S)
local M,R=S.Memory,S.Relations
local function reset()
    wall=1800000000;mono=100;me="Player-1-Owner"
    S.db=S.Settings({});M.Initialize();R.Initialize();S.Blacklist=nil
end
local function advance(seconds) wall=wall+seconds;mono=mono+seconds end
local function player(name,target) return {name=name,active=true,targetsMe=target==true} end
local function death(id,name,victim)
    return {id=id,name=name or "Подтверждённый Игрок",at=wall,source="death_recap",sourceGUID="Player-1-Killer",
        victimGUID=victim or me,victimName="Мой Персонаж",zone="Красногорье",spell="Огненный шар",hp=secret,unit="target"}
end
local function find(name,key) for _,tag in ipairs(R.Tags(name)) do if tag.key==key then return tag end end end
local function encode(value)
    if type(value)~="table" then return type(value)..":"..tostring(value) end
    local keys={};for key in pairs(value) do keys[#keys+1]=key end
    table.sort(keys,function(a,b) return tostring(a)<tostring(b) end)
    local out={};for _,key in ipairs(keys) do out[#out+1]=encode(key).."="..encode(value[key]) end
    return "{"..table.concat(out,",").."}"
end
local function safe(value)
    if rawequal(value,secret) then return false end
    if type(value)~="table" then return true end
    for key,item in pairs(value) do if key=="hp" or key=="unit" or key=="sourceGUID" or not safe(item) then return false end end
    return true
end

reset()
local name="Полезный Попутчик"
check(#R.Tags(name)==0 and not R.HasAny(name) and #R.Names()==0,"unknown identity has no invented social history")
local revision=M.revision
check(R.Toggle(name,"favorite") and R.Has(name,"favorite"),"manual favorite can be created without a recorded encounter")
check(M.revision>revision and R.revision>0 and not S.db.watchlist[name],"relation updates invalidate dossier views without blacklisting")
check(R.Set(name,"friend",true) and R.Set(name,"helpful",true) and R.Set(name,"rival",true),"manual relationships coexist without overriding one another")
local tags=R.Tags(name)
check(tags[1].key=="favorite" and tags[2].key=="friend" and tags[3].key=="helpful" and tags[4].key=="rival","manual relation order is stable")
check(tags[1].source=="manual" and tags[3].detail:find("Твоя",1,true),"manual help and friendship keep explicit authorship")
check(M.Get(name).encounters==0 and #M.Timeline(name)==0 and M.Presence(name).state=="archive","relation-only dossier never manufactures observations or presence")
check(#M.People("Приятель")==1 and #M.People("",true)==0,"social labels are searchable but not in blacklist-only catalog")
check(not R.Toggle(name,"killed") and not R.Set(name,"seen",true),"confirmed and observed tags cannot be set manually")
check(R.Tags(name)==tags,"unchanged tag reads reuse their read model")
revision=R.revision;check(R.Set(name,"friend",true) and R.revision==revision,"unchanged manual choice creates no extra revision")
check(R.Toggle(name,"favorite") and not R.Has(name,"favorite") and R.Has(name,"friend"),"removing one tag preserves other manual choices")

local contact="Сохранённый Контакт"
check(R.Remember(contact,{class="MAGE",className="Маг",guild="Исследователи",level=28,hp=secret}),"explicit contact saves public identity metadata")
check(R.Has(contact,"saved") and not R.Has(contact,"favorite") and not R.Has(contact,"seen"),"remembering is separate from favorite and observation")
check(M.Get(contact).class=="MAGE" and M.Get(contact).guild=="Исследователи" and M.Get(contact).encounters==0,"virtual contact uses known class and guild without fake meetings")
check(M.Export(contact):find("Сохранён вручную",1,true),"contact export states that it was saved manually")
check(not R.Remember(secret) and not R.Set("Bad; Name","friend",true) and not R.Set(contact,"friend",secret),"invalid and secret manual input is rejected")
local saved=encode(S.db.relations);R.Text(contact);R.Tags(contact);R.Names();M.People();M.Export(contact)
check(encode(S.db.relations)==saved,"reading social models search and export never rewrites saved relations")
local sparse="Известный Контакт"
M.Update({player(sparse)})
local rawProfile=encode(M.db.people[sparse]);local sparseCount=M.Get(sparse).encounters
R.Remember(sparse,{class="MAGE",className="Маг",guild="Известная Гильдия",level=40})
check(M.Get(sparse).class=="MAGE" and M.Get(sparse).guild=="Известная Гильдия" and M.Get(sparse).level==40,"manual public capture fills missing observed-profile metadata in the dossier view")
check(#M.People("Известная Гильдия")==1 and M.People("Известная Гильдия")[1].className=="Маг","people search and list use the same metadata fallback")
check(encode(M.db.people[sparse])==rawProfile and M.Get(sparse).encounters==sparseCount,"read-model enrichment never edits raw observations or creates a meeting")
local enriched=player(sparse);enriched.class="ROGUE";enriched.className="Разбойник";enriched.guild="Новая Гильдия";enriched.level=41
M.Update({enriched})
check(M.Get(sparse).class=="ROGUE" and M.Get(sparse).guild=="Новая Гильдия" and M.Get(sparse).level==41,"actual observed metadata always wins over saved contact fallback")

-- Derived relationship tags share the original encounter semantics.
M.Update({player(contact,true)})
check(R.Has(contact,"seen") and R.Has(contact,"targeted") and not R.Has(contact,"saved"),"actual observation replaces empty-contact wording and exposes targeting")
check(not R.Has(contact,"killed") and not R.Has(contact,"attacked"),"targeting is neither an attack nor a kill")
for i=1,2 do M.Update({});advance(120);M.Update({player(contact)}) end
check(R.Has(contact,"familiar") and R.Has(contact,"seen") and find(contact,"seen")==nil,"third real encounter produces familiar face without redundant displayed seen tag")
check(find(contact,"familiar").source=="observation" and M.Get(contact).encounters==3,"familiar tag is derived from observed meetings")
tags=R.Tags(contact);revision=R.revision
advance(5);M.Update({player(contact)})
check(R.Tags(contact)==tags and R.revision==revision,"continuous timestamp updates do not rebuild social tags")

-- Only normalized evidence of an exact player death creates the killed tag.
local killer="Подтверждённый Игрок"
local ok,entry=R.RecordDeath(death("death-one",killer))
check(ok and entry.id=="death-one" and R.Has(killer,"killed"),"verified death produces an automatic social fact")
check(find(killer,"killed").label=="Убивал тебя" and find(killer,"killed").source=="confirmed","current victim gets precise killed-you wording and confirmed origin")
check(M.Get(killer).encounters==0 and #M.Timeline(killer)==0 and not S.db.watchlist[killer],"death evidence does not fabricate proximity or blacklist membership")
check(entry.sourceGUID==nil and entry.unit==nil and entry.hp==nil and safe(S.db.relations),"saved death evidence excludes attacker GUID and unrelated private payload")
local deathEpisode=M.Episodes(killer)[1]
check(deathEpisode.id=="death:death-one" and deathEpisode.origin=="death" and deathEpisode.events[1].victimName=="Мой Персонаж","derived death episode retains stable ID, actual victim and separate origin")
check(M.Episodes(killer)[1]==deathEpisode and #M.Timeline(killer)==0,"death history uses cached read model without copying into observation archive")
check(M.DescribeEvent(deathEpisode.events[1]):find("Подтверждённая смерть",1,true) and not M.DescribeEvent(deathEpisode.events[1]):find("напал",1,true),"death episode wording makes no first-attacker inference")
S.db.notes[killer]="Моя личная пометка"
local mixedSummary=M.Summary(killer)
check(mixedSummary.provenance:find("Подтверждённая смерть",1,true) and mixedSummary.provenance:find("Записано тобой",1,true),"adding a personal annotation cannot relabel independent death evidence as only authored text")
S.db.notes[killer]=nil
check(not R.DeathText(killer):find(" · ",1,true) and not R.Text(killer):find(" · ",1,true),"generated social-history separators use plain font-safe punctuation")
entry.zone="Changed response"
check(R.Deaths(killer)[1].zone=="Красногорье","returned death result is not a mutable saved record")
ok,entry=R.RecordDeath(death("death-one",killer));check(not ok and entry=="duplicate","same death ID is recorded once")
local same=death("death-one","Другой Подозреваемый");same.source="party_kill"
check(not R.RecordDeath(same) and not R.HasAny(same.name),"another source and attacker name cannot double-count the same death")
local bad=death("bad-source",killer);bad.source="target"
check(not R.RecordDeath(bad),"last target cannot serve as death evidence")
bad=death("bad-self",killer);bad.sourceGUID=bad.victimGUID
check(not R.RecordDeath(bad),"self attribution is rejected")
bad=death("bad-npc",killer);bad.sourceGUID="Creature-1-Killer"
check(not R.RecordDeath(bad),"creature or pet is not silently converted to a player killer")
bad=death("bad-secret",killer);bad.sourceGUID=secret
check(not R.RecordDeath(bad),"secret attacker GUID is rejected")
bad=death("bad-victim",killer);bad.victimGUID=secret
check(not R.RecordDeath(bad),"unknown victim cannot support killed-you history")
bad=death("bad-date",killer);bad.at=secret
check(not R.RecordDeath(bad),"unknown death time is not replaced by the current clock")
bad=death("bad-id",killer);bad.id=secret
check(not R.RecordDeath(bad),"missing stable death ID cannot bypass deduplication")

me="Player-1-Alt"
check(find(killer,"killed").label=="Убивал твоего персонажа" and find(killer,"killed").detail:find("Мой Персонаж",1,true),"changing alt does not claim that the new current character died")
check(M.Export(killer):find("Смерть персонажа Мой Персонаж",1,true),"export keeps the victim identity explicit across alts")
advance(1);local alt=death("alt-death",killer);alt.victimName="Второй Персонаж"
check(R.RecordDeath(alt) and find(killer,"killed").label=="Убивал тебя" and find(killer,"killed").detail:find(": 1.",1,true),"current-alt death starts its own truthful victim counter")
me="Player-1-Owner"
check(find(killer,"killed").detail:find(": 1.",1,true),"switching back restores the original victim count instead of mixing two alts")
local ownBefore=M.Get(killer).encounters
M.SetPersistence(false);M.Clear();M.Initialize()
check(R.Has(killer,"killed") and R.Has(name,"friend") and R.Has(contact,"saved") and ownBefore==0,"optional observation clear preserves social choices and confirmed deaths")
check(#M.Episodes(killer)==2 and #M.Timeline(killer)==0 and M.Export(killer):find("Встреч в живом списке пока не записано",1,true),"confirmed deaths remain readable after optional archive clear with honest unit-observation wording")
check(not R.Has(contact,"seen") and not R.Has(contact,"targeted"),"derived automatic observations disappear when their actual archive is cleared")
local before=S.db.relations.people[killer].victims[me].count
for i=1,16 do advance(1);assert(R.RecordDeath(death("more-"..i,killer))) end
check(#R.Deaths(killer)==R.MAX_DEATHS and S.db.relations.people[killer].victims[me].count==before+16,"bounded detailed evidence preserves accurate victim totals")
S.db.relations=R.Sanitize(S.db.relations);R.Initialize()
check(S.db.relations.people[killer].victims[me].count==before+16 and not R.RecordDeath(death("more-16",killer)),"reload sanitation neither recounts retained rows nor resets dedupe")

-- Manual choices are not silently evicted to admit automatic evidence.
reset()
for i=1,R.MAX_PEOPLE do assert(R.Set("Контакт "..i,"favorite",true)) end
saved=encode(S.db.relations)
check(not R.Remember("Лишний Контакт") and not R.RecordDeath(death("full","Лишний Контакт")),"full relation storage rejects admission without silently evicting manual favorites")
check(encode(S.db.relations)==saved and R.StorageStats().full,"capacity refusal leaves all manual state unchanged")
S.db.notes["Контакт 1"]="Личная заметка";M.SaveRecollection("Контакт 1","Моё воспоминание")
check(R.Forget("Контакт 1") and R.Remember("Лишний Контакт"),"explicit relation removal frees a contact slot")
check(S.db.notes["Контакт 1"]=="Личная заметка" and #M.Recollections("Контакт 1")==1,"forgetting relations leaves authored writing intact")
check(R.Set("Контакт 2","favorite",false) and not R.HasAny("Контакт 2"),"removing final manual tag releases an otherwise empty contact")
local overflow={people={},deathIds={}}
for i=1,305 do overflow.people["Импорт "..i]={tags={friend=true}} end
S.db.relations=R.Sanitize(overflow);R.Initialize()
check(R.StorageStats().people==305 and R.StorageStats().overLimit==5 and not R.Remember("Ещё один"),"valid manual import overflow survives loading and blocks new additions")

-- Incoming relation data protects memory during settings sanitation.
reset()
local incoming={watchlist={},notes={},relations=R.Sanitize({people={["Старый Друг"]={tags={friend=true}}}})}
local past={people={["Старый Друг"]={encounters=4,lastSeen=wall-31*86400}},events={}}
check(M.Sanitize(past,incoming).people["Старый Друг"].encounters==4,"incoming relation preferences protect stored encounters before S.db switches")
check(R.Remember("Старый Друг"),"contact creation accepted")
M.Update({player("Старый Друг")});advance(31*86400);M.Update({})
check(M.Get("Старый Друг").encounters==1,"manual contact protects real observations from age expiry")

-- Secret and corrupt persisted values cannot become confirmed death claims.
local sanitized=R.Sanitize({people={
    ["Валидный Друг"]={tags={friend=true,killed=true},remembered=true,class=secret,guild=secret,hp=secret},
    ["Выдуманный Убийца"]={tags={killed=true},deathCount=99,deaths={{id="x",at=wall,source="target",victimGUID=me}}},
    ["Bad; Name"]={tags={friend=true}},["Скрытый"] =secret},deathIds={secret,{id=secret,at=wall}}})
check(sanitized.people["Валидный Друг"].tags.friend and not sanitized.people["Валидный Друг"].tags.killed,"sanitizer only accepts known manual relationship keys")
check(not sanitized.people["Выдуманный Убийца"] and safe(sanitized),"unproven saved counter and secret metadata cannot manufacture confirmed history")

-- Removing a manual blacklist decision does not erase independent evidence.
reset()
assert(loadfile(base.."/Blacklist.lua"))("Gankmark",S)
local attacker="Прежний Нападавший"
S.db.watchlist[attacker]=true
S.db.blacklist={[attacker]={firstAt=wall,lastAt=wall,count=1,event="SPELL_DAMAGE"}}
assert(M.Attack(attacker,{at=wall,zone="Красногорье",event="SPELL_DAMAGE"}))
check(R.Has(attacker,"attacked"),"preserved legacy attack metadata supplies a confirmed relation")
check(S.Blacklist.Forget(attacker),"blacklist removal clears its own evidence metadata")
S.db.watchlist[attacker]=nil;M.Mark("unwatch",attacker)
local rawBefore=encode(M.db);local relationBefore=encode(S.db.relations)
local retained=find(attacker,"attacked")
check(retained and retained.source=="confirmed" and retained.at==wall and retained.label=="Атаковал твоего персонажа","validated retained attack keeps its tag after blacklist metadata is removed")
check(encode(M.db)==rawBefore and encode(S.db.relations)==relationBefore,"attack relation fallback is a read model and stores no duplicate evidence")
local manualOnly="Ручная Осторожность"
S.db.watchlist[manualOnly]=true;M.Mark("watch",manualOnly)
check(not R.Has(manualOnly,"attacked"),"manual blacklist membership alone never creates an attack tag")
M.Clear()
check(not R.Has(attacker,"attacked"),"clearing the remaining actual evidence invalidates the derived attack tag")

-- A bounded dedupe ring rejects forgotten old IDs by time watermark.
reset()
local sparseFirst=death("sparse-first",killer);local sparseLast=death("sparse-last",killer)
sparseFirst.at=wall-2;sparseLast.at=wall-1
S.db.relations=R.Sanitize({people={[killer]={deaths={[1]=sparseFirst,[9]=sparseLast}}},deathIds={
    [1]={id="sparse-first",at=wall-2},[7]={id="already-counted",at=wall-3}}})
R.Initialize()
check(#R.Deaths(killer)==2 and S.db.relations.people[killer].deathCount==2,"sparse saved death arrays retain later confirmed details and their victim counts")
local duplicateAfterGap=death("already-counted",killer);duplicateAfterGap.at=wall-3
local accepted,duplicateReason=R.RecordDeath(duplicateAfterGap)
check(not accepted and duplicateReason=="duplicate" and S.db.relations.people[killer].deathCount==2,"a gap in saved deduplication history cannot re-admit an already counted death")
reset()
for i=1,605 do advance(1);assert(R.RecordDeath(death("bounded-"..i,killer))) end
check(#S.db.relations.deathIds==600 and #R.Deaths(killer)==12,"automatic evidence and duplicate index stay independently bounded")
local old=death("bounded-1",killer);old.at=1800000001
check(not R.RecordDeath(old) and S.db.relations.people[killer].deathCount==605,"expired duplicate ID cannot re-enter after the ring forgets its key")
check(R.Forget(killer) and not R.Has(killer,"killed") and not R.RecordDeath(death("bounded-605",killer)),"explicit forget removes relationship evidence without immediately resurrecting it from a repeated death")
print("Relations: "..checks.." checks passed")
