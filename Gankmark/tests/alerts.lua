-- Standalone Lua 5.1 policy tests for actual Features.lua.
-- Run: lua tests/alerts.lua /path/to/Gankmark
-- The capture stub observes requested alerts only; Core's sound/BG engine is
-- covered by tests/run.lua and is not reproduced here.
local base=arg and arg[1] or "."
local checks,now=0,100
local function check(condition,label) assert(condition,label);checks=checks+1 end
GetTime=function() return now end
date=os.date
GetRealZoneText=function() return "Тестовая зона" end
local S={}
assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
assert(loadfile(base.."/Features.lua"))("Gankmark",S)
local F=S.Features
local output={}
S.Alert=function(force,heading,name,priority,detail,context)
    output[#output+1]={force=force,heading=heading,name=name,priority=priority,detail=detail,context=context}
end
local function reset(profile)
    now=100;output={};S.Memory=nil;S.Blacklist=nil;S.Relations=nil;S.db=S.Settings({profile=profile or "all"});F.Initialize()
end
local function player(id,name)
    return {id=id,name=name or id,className="Маг",active=true}
end
local function consume(events,alerts)
    output={};F.Consume(events or {},alerts or {});return output[1]
end
local function returned(record,absent) return {kind="return",record=record,absent=absent} end
local function targeting(record) return {kind="target",record=record} end

reset()
local a=player("a","Первый Игрок")
local one=consume({targeting(a)},{a})
check(#output==1 and one.priority==5,"new and target episode requests one highest-priority alert")
check(one.name==a.name and one.heading=="ЦЕЛЯТСЯ В ТЕБЯ","same player in two streams does not inflate the cohort")
check(one.force==false,"automatic observation does not bypass the Core mute policy")
local aAlias=player("a","Первый Игрок")
local b=player("b","Второй Игрок")
local c=player("c","Третий Игрок")
now=108
one=consume({targeting(aAlias)},{a,aAlias,b,c})
check(#output==1 and one.name=="Первый Игрок / ещё 2","cohort counts distinct identities across aliases and streams")
check(one.priority==5,"cohort presentation retains strongest threat")
check(one.context.name==a.name and one.context.id==a.id and one.context.cohortCount==3,
    "banner action identity is separate from the decorated cohort display")

reset()
a=player("ordinary","Обычный Игрок")
one=consume({returned(a,2)},{a})
check(not one and #output==0,"brief ordinary return cannot bypass policy through duplicate new stream")
check(F.journal[1].kind=="return" and #F.journal==1,"suppressed brief return remains available in technical history")
check(F.cooldown["return:ordinary"]==nil,"suppression does not consume the first eligible return cooldown")
check(not consume({returned(a,7.99)},{a}),"ordinary loss just under eight seconds remains quiet")
one=consume({returned(a,8)},{a})
check(one and one.heading=="ПРОТИВНИК ВЕРНУЛСЯ" and one.priority==3,"ordinary return alerts at eight-second boundary")
check(one.name==a.name,"duplicate return and new stream is one player")
now=119
check(not consume({returned(a,30)},{a}),"ordinary repeat inside twenty-second cooldown remains quiet")
now=120
check(consume({returned(a,30)},{a})~=nil,"ordinary repeat is eligible at twenty-second boundary")
local other=player("other","Другой Игрок")
now=121
check(consume({returned(other,8)},{other})~=nil,"one person's cooldown cannot hide another return")

reset()
a=player("marked","Отмеченный Игрок");S.db.watchlist[a.name]=true
check(not consume({returned(a,1.99)},{a}),"marked source flicker below two seconds is quiet")
one=consume({returned(a,2)},{a})
check(one and one.priority==4 and one.heading=="ПРОТИВНИК ВЕРНУЛСЯ","marked return alerts at two seconds")
now=107
check(not consume({returned(a,5)},{a}),"marked repeat respects its eight-second cooldown")
now=108
check(consume({returned(a,5)},{a})~=nil,"marked return resumes at eight-second boundary")

reset()
a=player("watching","Смотрящий Игрок");a.targetsMe=true
check(not consume({returned(a,1.99)},{a}),"targeting player's sub-two-second return is quiet")
one=consume({returned(a,2)},{a})
check(one and one.priority==4,"targeting player's return receives important return policy")
now=101
one=consume({targeting(a)},{})
check(one and one.priority==5,"actual targeting event is independent of previous return cooldown")
now=108
check(not consume({targeting(a)},{}),"repeated target event is quiet before eight seconds")
now=109
check(consume({targeting(a)},{})~=nil,"target event resumes at its eight-second boundary")

reset()
local ordinary=player("ordinary","Обычный Вернувшийся")
local marked=player("marked","Опасный Новый");S.db.watchlist[marked.name]=true
one=consume({returned(ordinary,12)},{ordinary,marked})
check(one.priority==4 and one.name=="Опасный Новый / ещё 1","marked arrival outranks ordinary return")
check(one.heading=="ОПАСНЫЙ ИГРОК РЯДОМ","marked arrival headline identifies personal warning")
reset()
local familiar=player("known","Знакомый Игрок");familiar.familiar=true
local fresh=player("fresh","Новый Игрок")
one=consume({}, {fresh,familiar})
check(one.priority==2 and one.name=="Знакомый Игрок / ещё 1","familiar arrival outranks unannotated new player")
check(one.heading=="ЗНАКОМЫЙ ПРОТИВНИК РЯДОМ" and one.detail=="Вы уже встречались","familiar alert supplies context when there is no note")
S.db.notes[familiar.name]="Проверять переправу.\nНе спешить через мост."
one=consume({}, {fresh,familiar})
check(one.detail=="Твоя заметка: Проверять переправу. Не спешить через мост.","banner condenses paragraphs into a readable personal annotation")
check(one.context.note==S.db.notes[familiar.name],"full personal note survives in banner context without losing paragraphs")
reset()
one=consume({}, {fresh})
check(one.priority==1 and one.heading=="ОБНАРУЖЕН ПРОТИВНИК","first ordinary arrival remains the lowest alert priority")

reset("danger")
local threat=player("threat","Выбрал Меня");threat.targetsMe=true
ordinary=player("ordinary","Обычный Игрок")
marked=player("marked","Моя Метка");S.db.watchlist[marked.name]=true
one=consume({targeting(threat)},{ordinary,marked,threat})
check(one.name=="Выбрал Меня / ещё 1" and one.priority==5,"danger profile counts only eligible identities")
check(not consume({}, {ordinary}),"danger profile suppresses ordinary arrivals")
check(not consume({returned(ordinary,12)},{ordinary}),"danger profile suppresses ordinary returns")
reset("silent")
a=player("silent","Тихий Игрок");a.targetsMe=true;S.db.watchlist[a.name]=true
check(not consume({targeting(a),returned(a,20)},{a}),"silent profile requests no observation alert even for marked threats")
check(#F.journal==2,"silent profile still records public transitions")

reset()
local unnamedOne={id="guid-one",active=true}
local unnamedAlias={id="guid-one",active=true}
local unnamedTwo={id="guid-two",active=true}
one=consume({}, {unnamedOne,unnamedAlias,unnamedTwo})
check(one.name=="Имя скрыто / ещё 1","unknown names count by distinct public identity rather than shared display label")
check(one.detail==nil,"unknown player does not borrow another player's personal note")
check(one.context.name==nil and one.context.id=="guid-one","unnamed observation has no fabricated dossier identity")
-- A fallback identity is deliberately table identity: two anonymous records
-- cannot safely be inferred to be one player, but one repeated table is one.
local anonymousOne={active=true};local anonymousTwo={active=true}
one=consume({}, {anonymousOne,anonymousOne,anonymousTwo})
check(one.name=="Имя скрыто / ещё 1","missing identity fallback deduplicates only the same observation object")
local crowd={}
for i=1,25 do crowd[i]=player("crowd-"..i,"Игрок "..i) end
one=consume({},crowd)
check(#output==1 and one.name=="Игрок 1 / ещё 24","crowded arrival produces one aggregated request")

reset()
a=player("old","Старый Игрок")
consume({targeting(a)},{})
now=221;consume({}, {})
check(F.cooldown["target:old"]==nil,"inactive cooldown entries are pruned after their retention window")

-- Recall is a historical annotation, not another live observation. The old
-- timestamp must come from the pre-update record, never Summary's new lastSeen.
reset()
a=player("prior","Знакомый Возвращается");a.familiar=true
a.previousEncounterAt=1800000000;a.previousEncounterZone="Старая переправа"
S.Memory={WallNow=function() return 1800086400 end,
    Summary=function() error("post-update summary must not be read for prior encounter") end,
    Recollections=function() return {} end}
one=consume({returned(a,120)},{a})
check(one.detail:find("Предыдущее наблюдение:",1,true) and one.detail:find("Старая переправа",1,true),
    "return banner recalls the actual previous observation instead of only a counter")
check(one.context.previousEncounterAt==1800000000 and one.context.previousEncounterZone=="Старая переправа",
    "previous observation time and place remain available to the full tooltip")
check(one.context.kind=="return" and one.context.provenance=="Наблюдение клиента" and not one.context.targetsMe,
    "return context does not invent targeting or attack provenance")
local context=one.context
a.name="Другой Игрок";a.id="different";a.previousEncounterAt=1800086400;a.previousEncounterZone="Новое место"
check(context.name=="Знакомый Возвращается" and context.id=="prior" and context.previousEncounterAt==1800000000,
    "queued banner snapshots identity and prior fact rather than retaining mutable observation")
check(not consume({},{}),"new historical context does not itself generate scan alerts")

reset()
a=player("memoir","Человек С Историей");a.familiar=true;a.encounters=83
local memoir={id=7,name=a.name,text="Вместе переждали засаду.\nДал уйти первым.",at=1800000000,zone="Холмы"}
local memoirReads=0
S.Memory={WallNow=function() return 1800086400 end,Recollections=function(name)
    memoirReads=memoirReads+1
    check(name==a.name,"memoir lookup uses the exact observed name")
    return {{id=99,name="Посторонний Игрок",text="Не его воспоминание"},memoir,
        {id=3,name=a.name,text="Более старая запись",at=1799000000}}
end}
one=consume({}, {a})
check(one.detail:find("Ты записал",1,true) and one.detail:find("Вместе переждали засаду",1,true),
    "latest personal recollection takes precedence over encounter counters")
check(not one.detail:find("Не его",1,true) and not one.detail:find("Более старая",1,true),
    "recollection selection ignores other identities and older memories")
check(one.context.recollection.id==7 and one.context.recollection.provenance=="Записано тобой"
    and one.context.recollection.text==memoir.text,"recollection keeps explicit personal provenance and full text")
context=one.context;memoir.text="Переписанная запись";memoir.id=8
check(context.recollection.id==7 and context.recollection.text:find("Дал уйти первым",1,true),
    "queued memory does not change when source recollection is edited")
S.db.notes[a.name]="Не подходить к мосту."
one=consume({}, {a})
check(one.detail=="Твоя заметка: Не подходить к мосту." and one.context.recollection==nil,
    "current personal annotation is more immediately useful than an older recollection")
check(memoirReads==1,"unused personal recollections are not read on a note-backed banner")
S.db.notes[a.name]=string.rep("Ж",150).."\nПродолжение"
one=consume({}, {a})
check(one.detail=="Твоя заметка: "..string.rep("Ж",100).."...","long Cyrillic annotation is shortened by characters without broken UTF-8")
check(one.context.note==S.db.notes[a.name],"short banner never truncates the full annotation in its context")

reset()
a=player("blacklisted","Сохранённый Противник");S.db.watchlist[a.name]=true
S.Blacklist={Summary=function(name)
    check(name==a.name,"blacklist reason uses the banner's exact identity")
    return "Автоматически: атака по тебе. Последняя: 01.01.2026 / Лес\nЭпизодов: 2."
end}
one=consume({}, {a})
check(one.detail:find("Сохранённая причина ЧС:",1,true) and one.context.reason:find("01.01.2026",1,true),
    "saved attack reason is explicitly historical rather than a new attack claim")
check(not one.context.targetsMe and one.context.kind=="new","blacklist history does not manufacture a current targeting event")
S.db.notes[a.name]="Не оставаться одному."
one=consume({}, {a})
check(one.detail=="Твоя заметка: Не оставаться одному." and one.context.reason~=nil,
    "actionable personal note leads while blacklist evidence remains in the context")
reset()
a=player("manual","Ручная Метка");S.db.watchlist[a.name]=true
one=consume({returned(a,2)},{a})
check(one.detail=="В твоём чёрном списке" and not one.detail:find("атак",1,true),
    "manual blacklist does not invent an observed attack")
reset()
a=player("target-only","Только Цель");a.targetsMe=true
one=consume({targeting(a)},{})
check(one.context.kind=="target" and one.context.targetsMe and one.context.reason==nil,
    "targeting is represented as targeting, with no fabricated blacklist reason")

reset()
a=player("future","Повреждённая Дата");a.familiar=true
S.Memory={WallNow=function() return 1800000000 end}
a.previousEncounterAt=1800086400;a.previousEncounterZone="Будущее"
one=consume({}, {a})
check(one.detail=="Вы уже встречались" and one.context.previousEncounterAt==nil,
    "future timestamp cannot become a purported prior encounter")
a.previousEncounterAt=nil
one=consume({}, {a})
check(not one.context.previousEncounterText,"a zone without a dated prior observation does not invent a past encounter")

-- Relationships are social memory, independent of the manual danger list.
reset()
a=player("social","Избранный Знакомый")
local relationRows={
    {key="favorite",label="Избранное",source="manual",detail="Ты отметил этого игрока."},
    {key="friend",label="Приятель",source="manual",detail="Твоя личная отметка."},
    {key="seen",label="Встречались",source="observation",detail="Есть сохранённое наблюдение."}}
S.Relations={Tags=function(name)
    check(name==a.name,"relationship lookup is bound to the exact observed name")
    return relationRows
end}
one=consume({}, {a})
check(one.priority==1 and not F.IsWatched(a) and next(S.db.watchlist)==nil,
    "favorite and friend do not promote an arrival to danger or modify blacklist")
check(one.detail=="Твоя отметка: Приятель" and one.context.relationText:find("Избранное / Твоя отметка",1,true),
    "social context names the personal relationship and keeps all sources")
check(one.context.relations[3].source=="observation" and one.context.relations[3].sourceLabel=="Наблюдение клиента",
    "observed and manually assigned tags keep different provenance")
context=one.context;relationRows[2].label="Новое название";relationRows[2].detail="Изменилось"
check(context.relations[2].label=="Приятель" and context.relationText:find("Приятель",1,true),
    "queued relationship context is a snapshot independent of later tag edits")
S.db.notes[a.name]="Лучше поговорить у ворот."
one=consume({}, {a})
check(one.detail=="Твоя заметка: Лучше поговорить у ворот." and one.context.relationText~=nil,
    "current writing still leads over relationship labels")
S.db.notes[a.name]=nil
S.Memory={Recollections=function(name) return {{id=1,name=name,text="Поделился припасами у переправы.",at=1800000000}} end}
one=consume({}, {a})
check(one.detail:find("Поделился припасами",1,true) and one.context.relationText~=nil,
    "authored memory retains precedence while social tags stay available")
check(not consume({returned(a,2)},{a}),"favorite does not acquire the two-second dangerous-return threshold")

reset("danger")
a=player("historical","Бывший Противник")
relationRows={{key="favorite",label="Избранное",source="manual",detail="Твоя отметка."},
    {key="killed",label="Убивал тебя",source="confirmed",detail="История смерти: 01.01.2026, Сумеречный лес."},
    {key="targeted",label="Выбирал тебя целью",source="observation",detail="Во время прошлой встречи."}}
S.Relations={Tags=function() return relationRows end}
check(not consume({}, {a}),"historical death and social tags alone do not bypass danger profile")
S.db.profile="all"
one=consume({}, {a})
check(one.priority==1 and one.detail=="В истории: Убивал тебя" and not one.context.targetsMe,
    "confirmed old death is contextual history, not a current threat or targeting event")
check(one.context.relationText:find("История смерти: 01.01.2026",1,true),
    "historical relation context retains the evidence date and place")
a.targetsMe=true
one=consume({targeting(a)},{})
check(one.priority==5 and one.heading=="ЦЕЛЯТСЯ В ТЕБЯ" and one.context.kind=="target",
    "a real targeting transition still outranks all social context")
check(next(S.db.watchlist)==nil,"historical relation rendering never writes the manual blacklist")

reset()
a=player("basic","Уже Виденный");a.familiar=true;a.previousEncounterAt=1800000000;a.previousEncounterZone="Прежняя зона"
S.Relations={Tags=function() return {{key="seen",label="Встречались",source="observation",detail="Одно наблюдение."}} end}
one=consume({}, {a})
check(one.detail:find("Прежняя зона",1,true) and one.context.relationText:find("Встречались",1,true),
    "generic seen tag does not displace a useful previous encounter location")

-- Live search uses bounded current writing and cached relation labels, not
-- the entire encounter archive. It never changes identity or danger policy.
reset()
a=player("search-one","Поисковый Игрок");b=player("search-two","Другой Игрок")
S.db.notes[a.name]=string.rep("я",250).."\nСекретная Переправа"
local relationCalls=0
S.Relations={Text=function(name)
    relationCalls=relationCalls+1
    return name==a.name and "Избранное · Приятель" or "Встречались"
end,Tags=function() error("live search must use bounded relation labels") end}
S.Memory={Timeline=function() error("live search must not walk event history") end}
S.db.filter="секретная переправа"
local filtered=F.Filter({a,b})
check(#filtered==1 and filtered[1]==a and filtered[1].name=="Поисковый Игрок",
    "live search matches full personal annotation beyond the visible excerpt without replacing record")
S.db.filter="избранное";filtered=F.Filter({a,b})
check(#filtered==1 and filtered[1]==a and relationCalls==4,"relation label search uses exact-name bounded text")
S.db.filter="  ПРИЯТЕЛЬ  ";filtered=F.Filter({a,b})
check(#filtered==1 and filtered[1]==a,"social search folds Cyrillic case and trims outer query whitespace")
S.db.filter="маг";filtered=F.Filter({a,b})
check(#filtered==2,"extended personal search preserves existing class search")
S.db.profile="danger"
check(not F.Allows(a) and next(S.db.watchlist)==nil,"matching a favorite or annotation does not change alert eligibility")

-- Exercise the real roster tooltip without recreating its content policy.
reset()
assert(loadfile(base.."/UI.lua"))("Gankmark",S)
S.Book={}
local tooltipLines={}
GameTooltip={SetText=function(_,value) tooltipLines={value} end,
    AddLine=function(_,value) tooltipLines[#tooltipLines+1]=value end,Show=function() end}
S.UI.PositionTooltip=function() end
S.Detection={sourceLabels={plate="Пластина"}}
S.Range={Text=function() return "5-10" end}
a=player("tooltip","Игрок Из Памяти");a.source="plate";a.targetsMe=true
local previousShift=IsShiftKeyDown
IsShiftKeyDown=function() return false end
local knownKiller=F.IsKnownKiller
F.IsKnownKiller=function(record) return record==a and record.active==true end
S.Memory={Get=function() return {encounters=4} end,Age=function() return "вчера" end,
    Recollections=function() return {{text="Личная запись о мосте",at=1800000000}} end}
S.Relations={Tags=function() return {
    {key="favorite",label="Избранное",source="manual",detail="Ты отметил этого игрока."},
    {key="killed",label="Убивал тебя",source="confirmed",detail="Сохранённая смерть, 01.01.2026."}}
end}
S.UI:DrawTooltip({record=a,ready=true})
local tooltip=table.concat(tooltipLines,"\n")
check(tooltip:find("Твои метки: Избранное",1,true) and not tooltip:find("В истории: Убивал тебя",1,true),
    "compact roster hover retains manual tags and keeps generic history behind expansion")
check(tooltip:find("Выбрал тебя целью",1,true) and tooltip:find("Раньше убивал тебя",1,true)
    and tooltip:find("Это история, не новая атака.",1,true),"compact hover preserves current targeting and separately verified past-killer context")
check(not tooltip:find("Источник:",1,true) and not tooltip:find("Личная запись о мосте",1,true)
    and tooltip:find("Зажми Shift",1,true),"compact hover exposes expansion without verbose source or recollection metadata")
check(not tooltip:find("Сохранённая смерть, 01.01.2026",1,true) and tooltip:find("Alt+ПКМ",1,true),
    "roster hover avoids detailed evidence paragraphs and exposes the full dossier action")
check(not tooltip:find("Чёрный список:",1,true) and a.name=="Игрок Из Памяти",
    "social tooltip does not invent blacklist membership or decorate the actual identity")
IsShiftKeyDown=function() return true end
S.UI:DrawTooltip({record=a,ready=true});tooltip=table.concat(tooltipLines,"\n")
check(tooltip:find("В истории: Убивал тебя",1,true) and tooltip:find("Источник: Пластина",1,true)
    and tooltip:find("Личная запись о мосте",1,true),"Shift expansion restores historical label, source and personal recollection")
IsShiftKeyDown=previousShift;F.IsKnownKiller=knownKiller
a.active=false;a.lostAt=now-5;a.remaining=55
S.UI:DrawTooltip({record=a,ready=false})
tooltip=table.concat(tooltipLines,"\n")
check(tooltip:find("Нет данных 5 с",1,true) and tooltip:find("HP и расстояние сохранены ранее",1,true),
    "social memory never hides the stale-source warning")

-- Run the real Memory.Update -> Features.Consume order used by Core. The
-- returned record has already moved to a new zone when the alert is built.
reset()
local wall,zone=1800000000,"Первый лес"
GetServerTime=function() return wall end
GetRealZoneText=function() return zone end
assert(loadfile(base.."/Memory.lua"))("Gankmark",S)
S.Memory.Initialize()
a=player("integration","Реальный Знакомый")
S.Memory.Update({a});consume({}, {a})
now=110;wall=wall+10;S.Memory.Update({})
now=240;wall=wall+130;zone="Новая дорога"
local again=player("integration",a.name)
S.Memory.Update({again})
one=consume({returned(again,130)},{again})
check(S.Memory.Get(a.name).lastZone=="Новая дорога" and one.context.previousEncounterZone=="Первый лес",
    "real memory integration preserves previous place after the stored profile is refreshed")
check(one.context.previousEncounterAt==1800000000 and one.context.previousEncounterAt<S.Memory.Get(a.name).lastSeen,
    "return banner never substitutes this scan's timestamp for the historical encounter")
for i=1,10 do
    now=now+1;wall=wall+1;S.Memory.Update({player("integration",a.name)})
    check(not consume({},{}),"continuous scans of the remembered player remain quiet")
end
-- Delivery can decline a valid observation while a stronger banner is visible.
-- Logging is independent, and only a new transition may try again later.
reset()
local captureAlert=S.Alert
local deliveryAttempts=0
S.Alert=function(...) deliveryAttempts=deliveryAttempts+1;captureAlert(...);return false,"priority" end
a=player("declined","Отклонённое Предупреждение");S.db.watchlist[a.name]=true
consume({returned(a,3)}, {})
check(deliveryAttempts==1 and F.cooldown["return:declined"]==nil,"declined delivery does not consume the selected return cooldown")
check(#F.journal==1 and F.journal[1].kind=="return","declined warning still logs the factual return")
now=101;consume({}, {})
check(deliveryAttempts==1,"empty scans never replay a declined warning")
S.Alert=captureAlert
one=consume({returned(a,3)}, {})
check(one and F.cooldown["return:declined"]==101,"a fresh return can deliver after the stronger warning ends")
now=102;check(not consume({returned(a,3)}, {}),"accepted return still starts the original eight-second throttle")
reset("silent");a=player("muted-target","Тихая Цель");a.targetsMe=true
consume({targeting(a)}, {})
check(F.cooldown["target:muted-target"]==nil,"silent profile does not consume an unrequested target warning")
S.db.profile="all";now=101
check(consume({targeting(a)}, {})~=nil,"a new targeting transition after unmuting remains eligible")
reset();a=player("secondary","Не Показанная Цель");a.targetsMe=true
b=player("primary","Показанная Цель");b.targetsMe=true
-- Explicit bounds make the primary choice independent of token order.
b.rangeLo,b.rangeHi=0,10
consume({targeting(b),targeting(a)}, {})
check(F.cooldown["target:primary"]==100 and F.cooldown["target:secondary"]==nil,
    "cohort count does not consume another identity's unshown target warning")
print("PASS alerts: "..checks.." assertions; Lua 5.1.")
