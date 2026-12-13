-- Session recap exercised through actual journal, alert, and death adapters.
local root=arg and arg[1] or "."
local checks=0
local function check(ok,why) assert(ok,why);checks=checks+1 end
local function client(locale)
    local args=arg
    arg={root,"package"}
    local c=assert(loadfile(root.."/tests/run.lua"))()
    arg=args
    c.methods.SetJustifyV=function() end
    c.methods.SetFocus=function(self) self.focused=true end
    c.methods.HighlightText=function(self) self.highlighted=true end
    IsInInstance=function() return false,"none" end
    GetRealZoneText=function() return "PrivateZone" end
    GetSubZoneText=function() return "MyCamp" end
    GetLocale=function() return locale end
    c.entities.player={guid="Player-1-Me",first="Local",last="Player",visible=true,player=true}
    local S={}
    for line in io.lines(root.."/Gankmark.toc") do
        local file=line:match("^([%w_]+%.lua)%s*$")
        if file then assert(loadfile(root.."/"..file))("Gankmark",S) end
    end
    S.db=S.Settings({language=locale,notes={["Opposing Player"]="sensitive text"},archiveEvents=1})
    S.Locale:Initialize(S.db)
    S.Relations.Initialize();S.Memory.Initialize();S.SocialCapture.Initialize()
    check(#S.Locale.conflicts==0,"session text is consistent with the full language catalog")
    return c,S
end
local function click(b)
    assert(b:IsVisible())
    b:GetScript("OnClick")(b,"LeftButton")
end
local function exercise(locale)
    local c,S=client(locale)
    local T,C,H=S.Session,S.SocialCapture,S.AlertHistory
    local enemy="Opposing Player"
    local record={name=enemy,active=true,guid="Player-2-Opponent",targetsMe=true}
    local ru=locale=="ruRU"
    check(not T.frame and T.encounters==0 and T.deaths==0,"no automatic popup or totals from the past")
    local empty=T:Summary()
    T:Show()
    check(T.heading:GetText()==(ru and "Итоги вылазки" or "Session recap"),"heading uses current locale")
    check(T.name:GetText()==(ru and "Пока без записей о смерти" or "No deaths recorded yet"),"empty state")
    check(not T.notes:IsVisible(),"no personal death note before a verified recap")
    local recap=C_DeathRecap
    C_DeathRecap=nil
    T:Refresh()
    local title,why=C.Status()
    check(T.name:GetText()==title and T.detail:GetText()==why,"missing recap API disclosed")
    C_DeathRecap=recap
    C.SetEnabled(false);T.frame:GetScript("OnUpdate")(T.frame,0.3)
    check(T.detail:GetText()==select(2,C.Status()),"disabled capture explained")
    C.SetEnabled(true)
    click(T.close)
    S.Memory.Update({record,record,{active=true,demo=true,name="Fake Demo"},{active=false,name="Stale Name"}})
    S.Memory.Update({record})
    check(T.encounters==1 and T.targets==1 and T.repeats==0,"duplicates, previews, stale snapshots and repeated ticks excluded")
    S.Memory.Update({});c.advance(S.Memory.GAP+1)
    S.Memory.Update({record})
    check(T.encounters==2 and T.targets==2 and T.repeats==1 and #S.Memory.db.events==1,"aggregate survives archive pruning")
    H:Record({name=enemy,demo=true},"target")
    check(T.alerts==0,"preview ignored")
    H:Record({name=enemy},"return")
    c.advance(61)
    local secondary={name=enemy,context={name=enemy,targetsMe=true}}
    H:Record({name="Someone Else",others={secondary,secondary}},"new")
    check(T.alerts==2 and #H.entries==3,"group counts once")
    c.advance(4.5)
    H:Record({name=enemy},"friendly")
    H:Record({name="Opposing"},"target")
    H:Record({name=enemy},"near")
    c.advance(0.5)
    C.Observe({record})
    local hit={timestamp=GetServerTime(),destGUID=c.entities.player.guid,sourceGUID=record.guid,
        sourceFlags=0x548,event="SPELL_DAMAGE",overkill=1}
    local packet={}
    C_DeathRecap.GetRecapEvents=function() return packet end
    C.OnEvent("PLAYER_DEAD")
    for i=1,31 do H:Record({name=enemy},"new") end
    c.advance(0.4);C.Tick()
    check(T.last.candidates and not T.last.name and T.deaths==0,"unresolved recap makes no claim")
    packet={hit};c.advance(1.1);C.Tick()
    check(T.last.name==enemy and T.deaths==1 and #T.last.lines==2,"only hostile, exact, timely pre-death alerts eligible")
    check(T.last.lines[1].group and T.last.lines[1].delta==5 and T.last.lines[2].delta==0.5,"pre-death timeline frozen before delayed read and history rollover")
    C.OnEvent("PLAYER_DEAD");C.Tick()
    check(T.deaths==1,"duplicate death ignored")
    check(not T.frame:IsShown(),"alerts and death never reopen the panel")
    UIParent:SetSize(610,380)
    T:Show()
    check(T.frame.scale<1 and T.name:GetText()==enemy and T.detail:GetText():find("MyCamp",1,true),"scaled panel shows the confirmed location")
    check(T.rows[1].reason:GetText()==(ru and "Выбрал тебя целью" or "Targeted you"),"timeline localized")
    check(T.rows[1].group:GetText()==(ru and "С другими" or "With others"),"a grouped alert is distinguished from party membership")
    check(T.rows[2].delta:GetText()==(ru and "<1 с" or "<1s"),"sub-second precision does not imply a full second")
    check(T.fraction:GetText()=="1 / 2" and T.bar:GetWidth()==350,"familiar encounters bar uses journal events")
    local summary=T:Summary()
    check(T.notes:IsVisible() and #S.Memory.Recollections(enemy)==0 and T.frame.panelHeight==500,"notes are opt-in for the verified player")
    c.advance(12)
    click(T.actions[1]);click(T.actions[1])
    local entries=S.Memory.Recollections(enemy)
    check(#entries==1 and entries[1].text:find(date("%d.%m.%Y %H:%M:%S",T.last.at),1,true)
        and entries[1].text:find(ru and "мало здоровья" or "low on health",1,true),"saved once at death time, not click time")
    check(T.noteStatus:GetText()==(ru and "Запись уже добавлена." or "Already saved."),"double click acknowledged")
    local first=entries[1].text
    S.Memory.ApplyStorageLimits({archiveRecollections=1})
    click(T.actions[2])
    check(not T.last.saved[2] and #S.Memory.Recollections(enemy)==1 and T.noteStatus:GetText():find("1"),"full storage reported without losing the retry")
    S.Memory.ApplyStorageLimits({archiveRecollections=0})
    click(T.actions[2])
    entries=S.Memory.Recollections(enemy)
    check(#entries==2 and (entries[1].text==first or entries[2].text==first)
        and (entries[1].text..entries[2].text):find(ru and "Противников" or "several opponents",1,true),"two independent memories, no overwrite")
    check(T:Summary()==summary and T.actions[2].saved,"personal notes never enter the export")
    local saved=S.db.memory
    click(T.copy)
    check(T.field.focused and T.field.highlighted and not T.settings:IsShown(),"copy is explicitly selected without overlapping navigation")
    local text=T.field:GetText()
    check(text~=empty and text==T:Summary() and #text<255,"bounded summary")
    for _,forbidden in ipairs({"MyCamp","Local","Opposing","PrivateZone","sensitive","Player-","|","http"}) do
        check(not text:find(forbidden,1,true),"no private content in the copy field: "..forbidden)
    end
    T.field:SetText("private replacement");T.field:GetScript("OnTextChanged")(T.field,true)
    check(T.field:GetText()==text,"copy field is read-only")
    H:Record({name="New Entry"},"new");T:Refresh()
    check(T.field:GetText()==text and T:Summary()~=text,"selection stays frozen until copied again")
    T.field:GetScript("OnEscapePressed")()
    check(not T.field.focused and not T.field:IsVisible() and T.settings:IsVisible(),"escape restores links")
    click(T.copy);T.field:GetScript("OnEditFocusLost")()
    check(not T.snapshot and not T.field:IsVisible() and T.recent:IsVisible(),"focus loss exits copy mode")
    check(S.db.memory==saved and not S.db.session and S.db.notes[enemy]=="sensitive text","no persistence or mutation of notes")
    c.entities.player.guid="Player-3-Other"
    local prior=T.noteStatus:GetText()
    click(T.actions[1])
    check(T.noteStatus:GetText()==prior,"click re-checks identity before UI refresh")
    T.frame:GetScript("OnUpdate")(T.frame,0.3)
    check(not T.notes:IsVisible() and T.frame.panelHeight==452 and T.name:GetText()~=enemy and T.rows[1].reason:GetText()=="","character swap hides private evidence and notes")
    c.entities.player.guid=hit.destGUID
    S.Panels:ActivatePrimaryWindow(nil)
    check(not T.frame:IsShown(),"primary window excludes session recap")
    C.OnEvent("PLAYER_ALIVE");c.advance(4)
    H:Record({name=enemy},"target")
    C.OnEvent("PLAYER_LEAVING_WORLD");C.OnEvent("PLAYER_ENTERING_WORLD")
    c.advance(2);C.Observe({record});hit.timestamp=GetServerTime()
    C.OnEvent("PLAYER_DEAD");c.advance(0.4);C.Tick()
    check(T.deaths==2 and #T.last.lines==0,"world boundary prevents joining unrelated alerts")
    C.OnEvent("PLAYER_ALIVE");c.advance(4);hit.timestamp=GetServerTime();hit.environmentalType="FALLING"
    C.OnEvent("PLAYER_DEAD");c.advance(0.4);C.Tick()
    T:Show()
    check(not T.last.name and not T.last.candidates and T.deaths==2,"environmental source never implicates earlier killer")
    check(T.detail:GetText()==(ru and "Игра указала урон от окружения." or "The game reported environmental damage."),"negative result is clear")
    C.OnEvent("PLAYER_ALIVE");c.advance(4);C.OnEvent("PLAYER_DEAD")
    C.OnEvent("PLAYER_LEAVING_WORLD")
    check(T.last.code=="interrupted" and not T.last.candidates,"interrupted recap discarded")
    C.OnEvent("PLAYER_ENTERING_WORLD");c.advance(4);C.Observe({record})
    H:Record({name=enemy},"target")
    hit.timestamp=GetServerTime();hit.environmentalType=nil;hit.destGUID="Player-3-Other"
    C.OnEvent("PLAYER_DEAD")
    for i=1,C.MAX_TRIES do c.advance(1.1);C.Tick() end
    check(T.last.code=="wrong_victim" and not T.last.candidates and not T.last.name and #T.last.lines==0,"mismatched victim cannot inherit prior evidence")
    C.OnEvent("PLAYER_ALIVE");c.advance(4)
    H:Record({name=enemy},"near")
    C.SetEnabled(false);C.SetEnabled(true)
    c.advance(2);C.Observe({record})
    hit.destGUID=c.entities.player.guid;hit.timestamp=GetServerTime()
    C.OnEvent("PLAYER_DEAD");c.advance(0.4);C.Tick()
    check(T.deaths==3 and #T.last.lines==0,"disabling death capture discards old candidates")
    C.OnEvent("PLAYER_ALIVE");c.advance(4)
    for i=1,4 do
        H:Record({name=enemy,others={{name="Someone Else",context={name="Someone Else"}}}},"new")
        c.advance(1)
    end
    hit.timestamp=GetServerTime()
    C.OnEvent("PLAYER_DEAD");c.advance(0.4);C.Tick()
    check(#T.last.lines==3 and T.last.lines[1].delta==3 and T.last.lines[3].delta==1 and T.last.lines[1].group,"newest three alerts in chronological order, including a grouped primary")
end
exercise("enUS");exercise("ruRU")
print("Session recap: "..checks.." checks passed")
