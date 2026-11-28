-- Lua 5.1: factual episodes and explicit authored memories.
local base=arg and arg[1] or "."
local checks=0
local function check(ok,why) assert(ok,why);checks=checks+1 end
local wall,mono,zone,sub=1800000000,100,"Красногорье",nil
local secret=setmetatable({},{__tostring=function() error("secret string") end,__index=function() error("secret index") end})
issecretvalue=function(value) return rawequal(value,secret) end
GetServerTime=function() return wall end
GetTime=function() return mono end
GetRealZoneText=function() return zone end
GetSubZoneText=function() return sub end
date=os.date
local S={};assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
assert(loadfile(base.."/Memory.lua"))("Gankmark",S)
local M=S.Memory
local function reset()
    wall=1800000000;mono=100;zone="Красногорье";sub=nil
    S.db=S.Settings({archivePeople=300,archiveEvents=600,archiveDays=30,archiveZones=12,archiveRecollections=200});M.Initialize();S.Blacklist=nil
end
local function advance(n) mono=mono+n;wall=wall and wall+n end
local function player(name,target) return {name=name or "Вернувшийся Игрок",active=true,targetsMe=target==true} end
local function allText(summary) return summary.headline.."\n"..table.concat(summary.lines,"\n").."\n"..(summary.reason or "") end
local function fingerprint(value)
    if type(value)~="table" then return type(value)..":"..tostring(value) end
    local keys={};for key in pairs(value) do keys[#keys+1]=key end
    table.sort(keys,function(a,b) return tostring(a)<tostring(b) end)
    local parts={}
    for _,key in ipairs(keys) do parts[#parts+1]=fingerprint(key).."="..fingerprint(value[key]) end
    return "{"..table.concat(parts,",").."}"
end
local function safeTree(value)
    if type(value)~="table" then return not rawequal(value,secret) end
    for key,item in pairs(value) do
        if key=="unit" or key=="guid" or key=="hp" or key=="displayHP" or not safeTree(item) then return false end
    end
    return true
end

reset()
local name="Вернувшийся Игрок"
M.Update({player(name)})
local raw=fingerprint(M.db)
local episodes=M.Episodes(name);local firstID=episodes[1].id
check(#episodes==1 and episodes[1].count==1 and episodes[1].title:find("Встреча",1,true),"first observed encounter has one factual episode")
check(M.Episodes(name)==episodes and M.Episodes(name)[1]==episodes[1],"unchanged reads reuse episode structure")
check(fingerprint(M.db)==raw and episodes[1].events[1]~=M.db.events[1],"building episodes neither edits nor exposes saved event objects")
advance(600);M.Update({player(name,true)})
episodes=M.Episodes(name)
check(#episodes==1 and episodes[1].id==firstID and episodes[1].count==2,"later targeting during continuous encounter expands the same stable episode")
check(episodes[1].events[1].kind=="target" and episodes[1].events[2].kind=="encounter","episode details preserve newest-first factual order")
check(episodes[1].summary:find("не подтверждает атаку",1,true),"targeting is explicitly weaker evidence than an attack")
local priorSeq=episodes[1].seq
M.Update({});advance(120);M.Update({player(name,true)})
episodes=M.Episodes(name)
check(#episodes==2 and episodes[2].id==firstID and episodes[1].id~=firstID,"separate encounter boundary is never folded into an old episode")
check(episodes[1].seq>priorSeq and episodes[1].count==2 and M.Get(name).encounters==2,"grouping does not inflate or lose encounter counters")
local before=#M.Timeline(name)
S.db.notes[name]="Он сказал, что напал первым";M.Mark("note",name)
S.db.watchlist[name]=true;M.Mark("watch",name)
episodes=M.Episodes(name)
check(#episodes==4 and episodes[1].origin=="watch" and episodes[2].origin=="note","manual actions retain separate provenance instead of becoming combat episodes")
check(#M.Timeline(name)==before+2 and M.Get(name).encounters==2,"manual actions do not alter observation totals")
local summary=M.Summary(name)
check(type(summary)=="table" and #summary.lines<=3 and summary.reason:find("Сама метка",1,true),"summary is concise and identifies unproven manual blacklist membership")
check(not summary.headline:find("атака",1,true),"authored allegation and targeting cannot become a confirmed-attack headline")
check(allText(summary):find(S.db.notes[name],1,true) and summary.provenance:find("тобой",1,true),"summary includes current user words with their origin")
check(M.Summary(name)==summary,"unchanged summary reads reuse computed meaning")
local summaryRev=M.revision;advance(1);M.Update({player(name,true)})
check(M.revision==summaryRev and M.Summary(name)==summary,"ordinary scan timestamps do not rebuild summary")
local p=M.Get(name);local count=p.encounters
M.Attack(name,{at=wall,zone=zone,event="SPELL_DAMAGE",spell="Огненный шар"})
summary=M.Summary(name)
check(summary.headline=="Зафиксирована атака по тебе" and p.encounters==count,"only attack evidence creates attack headline without inventing a meeting")
check(M.Episodes(name)[1].origin=="attack" and M.Episodes(name)[1].count==1,"already classified attack episode stays independent")
check(not allText(summary):find("убил",1,true),"attack does not invent a kill")
local saved=fingerprint(M.db);M.Summary(name);M.SummaryText(name);M.Episodes();M.Export(name)
check(fingerprint(M.db)==saved,"all dossier read models and export leave raw archive unchanged")

-- Explicit writing survives archive lifetime and does not become telemetry.
reset();name="Запомненный Игрок"
local written,err=M.SaveRecollection(name,"Помог у моста\nМы обменялись историями")
check(written and not err and written.at==wall and written.zone==zone and written.provenance=="Записано тобой","new authored memory stores creation context and author label")
check(M.Get(name).encounters==0 and M.Get(name).firstSeen==nil and #M.Timeline()==0 and M.Presence(name).state=="archive","memo-only profile has no invented observation or live presence")
check(#M.People("моста")==1 and #M.People("",true)==0,"memo text is searchable without implying blacklist membership")
local firstAt=written.at;local firstZone=written.zone;local id=written.id;local rev=M.revision
advance(75);zone="Сумеречный лес"
written=M.SaveRecollection(name,"Исправленное воспоминание",id)
check(written.id==id and written.at==firstAt and written.zone==firstZone and written.editedAt==wall,"editing preserves original identity, date and place")
check(M.revision==rev+1 and #M.Recollections(name)==1,"editing invalidates views without creating a second memory")
local current=M.Recollections(name)
check(M.Recollections(name)==current and current[1]~=S.db.recollections.entries[1],"memo lists are cached snapshots independent of SavedVariables")
rev=M.revision;M.SaveRecollection(name,written.text,id)
check(M.revision==rev,"unchanged memoir save creates no extra revision")
local beforeSaved=fingerprint(S.db)
check(not M.SaveRecollection("Другой Игрок","Не переносить",id),"editing ID cannot move a different player's record")
check(not M.SaveRecollection(name,"",id) and not M.SaveRecollection(name,string.rep("Ж",401),id),"empty and overlength edits are rejected without deleting writing")
check(not M.SaveRecollection(name,"Secret id",secret) and not M.SaveRecollection(secret,"No") and not M.SaveRecollection(name,secret),"secret identity text and editing ID are rejected")
check(fingerprint(S.db)==beforeSaved,"rejected edits preserve saved data exactly")
written=M.SaveRecollection(name,string.rep("Ж",400),id)
check(S.NoteLength(written.text)==400,"Unicode limit allows all four hundred Russian characters")
check(M.SaveRecollection(name,"Удаляемое воспоминание"),"second memory can coexist with first")
local newer=M.Recollections(name)[1]
check(newer.id~=id and #M.Recollections(name)==2,"same-time memories have distinct monotonic IDs")
check(M.DeleteRecollection(newer.id) and not M.DeleteRecollection(newer.id) and #M.Recollections(name)==1,"explicit deletion removes only the chosen memory")
check(not M.DeleteRecollection(secret),"secret delete ID cannot touch authored data")
S.db.notes[name]="Постоянная заметка о проводнике"
check(#M.People("проводнике")==1,"current note text is searchable alongside memories")
M.SetPersistence(false);M.Clear();M.Initialize()
check(#M.Recollections(name)==1 and M.Recollections(name)[1].id==id and M.Get(name).encounters==0,"history off, clear and reload preserve authored memories")
local copy=M.Export(name)
check(copy:find("ЛИЧНЫЕ ВОСПОМИНАНИЯ",1,true) and copy:find(string.rep("Ж",400),1,true) and copy:find("не автоматически подтверждённые",1,true),"export includes full authored text under a distinct provenance heading")
check(not copy:find("Зафиксирована атака",1,true),"memo-only export never upgrades prose into an attack")
check(M.DeleteRecollection(id) and #M.Recollections(name)==0,"last authored memory can be explicitly removed")
S.db.notes[name]=nil
check(not M.Get(name) and #M.People()==0,"deleting last authored reason removes only the virtual profile")

-- Admission refuses new writing at capacity instead of evicting old work.
reset()
for i=1,M.MAX_RECOLLECTIONS do assert(M.SaveRecollection("Автор Игрок","Запись "..i)) end
local filled=fingerprint(S.db.recollections);local n=M.RecollectionStats()
written,err=M.SaveRecollection("Другой Автор","Новая")
check(not written and type(err)=="string" and n.full and n.count==200 and n.overLimit==0,"full store gives an actionable rejection")
check(fingerprint(S.db.recollections)==filled,"failed capacity admission cannot evict or renumber existing writing")
local first=M.Recollections()[#M.Recollections()]
check(M.SaveRecollection(first.name,"Отредактировано при заполнении",first.id),"full store still permits editing existing records")
check(M.DeleteRecollection(first.id) and M.SaveRecollection("Другой Автор","Теперь помещается"),"explicit removal frees a slot without lowering the ID serial")

-- Sanitation keeps authorship without secrets, duplicate identities or loss.
reset()
local imported={serial=secret,entries={
    {id=4,name="Первый Автор",text="Мой текст",at=wall,zone=zone,guid="PRIVATE",hp=secret},
    {id=4,name="Второй Автор",text="Другой текст",at=secret,zone=secret,unit="target"},
    {id=7,name="Первый Автор",text=string.rep("Я",401),at=wall-1},
    {id=8,name="Bad; Name",text="Invalid"},secret,{id=9,name="Третий Автор",text=secret}}}
local safe=M.SanitizeRecollections(imported)
check(#safe.entries==3 and safe.serial>=8 and safeTree(safe),"sanitation retains valid writing and discards secret fields and invalid identities")
local seen={};for _,entry in ipairs(safe.entries) do check(not seen[entry.id],"duplicate source IDs are repaired without overwriting another memory");seen[entry.id]=true end
local undated
for _,entry in ipairs(safe.entries) do if entry.name=="Второй Автор" then undated=entry end end
check(undated and undated.at==nil and undated.zone==nil,"unknown imported context remains unknown")
local sparse={serial=3,entries={
    [1]={id=1,name="Первый Автор",text="Запись до пропуска",at=wall},
    [4]={id=3,name="Второй Автор",text="Запись после пропуска",at=wall-1},
    [12]={id=3,name="Третий Автор",text="Другая запись с повтором номера",at=wall-2},
    metadata={id=9,name="Не Запись",text="Служебное поле"}}}
local sparseBefore=fingerprint(sparse)
local restored=M.SanitizeRecollections(sparse)
check(#restored.entries==3 and fingerprint(sparse)==sparseBefore,"gaps in imported numeric arrays do not discard later personal writing or consume non-array metadata")
check(fingerprint(M.SanitizeRecollections(sparse))==fingerprint(restored),"recovering sparse records and duplicate IDs is deterministic")
S.db.recollections=restored;M.Initialize()
local recovered=M.Recollections("Второй Автор")[1]
check(recovered and recovered.text=="Запись после пропуска" and M.SaveRecollection(recovered.name,"Исправлено после восстановления",recovered.id),"a recovered personal record remains readable and editable under its exact identity after reload")
check(M.Recollections("Третий Автор")[1].text=="Другая запись с повтором номера","editing a recovered record never overwrites another repaired duplicate ID")
local overflow={serial=0,entries={}}
for i=1,205 do overflow.entries[i]={id=i,name="Сохранённый Автор",text="Текст "..i,at=wall} end
S.db.recollections=M.SanitizeRecollections(overflow);M.Initialize()
check(M.RecollectionStats().count==205 and M.RecollectionStats().overLimit==5 and not M.SaveRecollection("Сохранённый Автор","Новый"),"valid saved overflow is preserved, exposed and blocks new admission")
check(M.StorageStats().recollections==205 and M.StorageStats().recollectionsOverLimit==5,"storage diagnostics expose separate authored usage")

-- Authorial priority protects observed memory, not fake meetings.
reset();name="Важный Автор"
M.SaveRecollection(name,"Помню его помощь");M.Update({player(name)})
advance(31*86400);M.Update({})
check(M.Get(name).encounters==1,"authored memory protects associated observation from age pruning")
for i=1,305 do advance(1);M.Update({player("Прохожий "..i)}) end
check(M.Get(name).encounters==1 and M.StorageStats().people==300,"authored priority survives ordinary capacity eviction while profile archive remains bounded")
local incoming={notes={},watchlist={},recollections=M.SanitizeRecollections({entries={{id=1,name="Старый Автор",text="Сохранить",at=wall}}})}
local old={people={["Старый Автор"]={encounters=2,lastSeen=wall-31*86400}},events={}}
check(M.Sanitize(old,incoming).people["Старый Автор"].encounters==2,"incoming memoir protection applies before preferences become current")

reset();wall=nil;zone=secret
written=M.SaveRecollection("Без Даты","Написано без доступного времени")
check(written and written.at==nil and written.zone==nil and M.Get(written.name).firstSeen==nil,"missing public clock and zone never borrow session timing or observation dates")
check(M.Export(written.name):find("время не записано",1,true) and safeTree(S.db.recollections),"undated authored export is explicit and secret-free")
wall=1800000000;zone="Зона";local original=M.SaveRecollection("Ход Часов","Первое")
wall=wall-3600;local edited=M.SaveRecollection(original.name,"Исправлено после перевода часов",original.id)
check(edited.at==original.at and M.Get(original.name).encounters==0,"clock rollback cannot rewrite creation time or manufacture a new meeting")
check(M.Age(edited.at)~="только что","future timestamp is not presented as a current event after clock rollback")
-- Authored memory location is a creation-time snapshot, preserved on edits.
reset();zone="Азшара";sub="Храбростан"
local locatedMemory=M.SaveRecollection("Память Места","Запомнил у дороги")
check(locatedMemory.zone==zone and locatedMemory.subZone==sub,"authored memory captures current zone and subzone")
local memoryEpoch=locatedMemory.at
advance(30);zone="Степи";sub="Перекрёсток"
local editedMemory=M.SaveRecollection(locatedMemory.name,"Уточнил слова",locatedMemory.id)
check(editedMemory.at==memoryEpoch and editedMemory.zone=="Азшара" and editedMemory.subZone=="Храбростан",
    "editing personal writing preserves original place and time")
S.db.recollections=M.SanitizeRecollections(S.db.recollections);M.Initialize()
check(M.Recollections(locatedMemory.name)[1].subZone=="Храбростан" and #M.People("Храбростан")==1,
    "saved authored subzone survives reload and is searchable without observations")
check(M.Export(locatedMemory.name):find("Азшара / Храбростан",1,true),"authored export includes original subzone")
local legacyMemo=M.SanitizeRecollections({entries={{id=1,name="Старая Память",text="Старая запись",zone="Азшара"}}})
check(legacyMemo.entries[1].subZone==nil,"old authored record never borrows current subzone")
local badMemo=M.SanitizeRecollections({entries={
    {id=1,name="Секретное Место",text="Запись",zone="Азшара",subZone=secret},
    {id=2,name="Дубль Места",text="Запись",zone="Азшара",subZone="Азшара"},
    {id=3,name="Без Зоны",text="Запись",subZone="Случайная подзона"}}})
for _,entry in ipairs(badMemo.entries) do check(entry.subZone==nil,"invalid or unpaired authored subzone is not saved") end
reset();zone="Азшара";sub="Храбростан";M.Update({player("Эпизод Места")})
sub="Медвежий угол";advance(1);M.Update({player("Эпизод Места",true)})
local placeEpisode=M.Episodes("Эпизод Места")[1]
check(placeEpisode.zone==zone and placeEpisode.subZone==sub and placeEpisode.title:find("Азшара / Медвежий угол",1,true),
    "episode displays paired location from its latest constituent observation")
check(placeEpisode.events[2].subZone=="Храбростан" and placeEpisode.events[1].subZone=="Медвежий угол",
    "episode expansion preserves each original event's distinct subzone")
zone="Красногорье";sub="";M.Update({});advance(120);M.Update({player("Эпизод Места",true)})
check(M.Episodes("Эпизод Места")[1].zone==zone and M.Episodes("Эпизод Места")[1].subZone==nil,
    "episode without subzone never reuses a previous encounter's subzone")

print("Chronicle: "..checks.." checks passed")
