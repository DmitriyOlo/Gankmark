-- Lua UI fixture only. Playback must have no delivery or target side effects.
local base=arg and arg[1] or "Gankmark"
local checks=0
local function check(ok,why) assert(ok,why);checks=checks+1 end
local function client(locale)
    local args=arg
    arg={base,"package"}
    local c=assert(loadfile(base.."/tests/run.lua"))()
    arg=args
    c.methods.SetJustifyV=function() end
    GetLocale=function() return locale end
    IsInInstance=function() return false,"none" end
    c.entities.player={guid="Player-1-Me",first="Local",last="Player",visible=true,player=true}
    UISpecialFrames={}
    local S={}
    for line in io.lines(base.."/Gankmark.toc") do
        local file=line:match("^([%w_]+%.lua)%s*$")
        if file then assert(loadfile(base.."/"..file))("Gankmark",S) end
    end
    S.db=S.Settings({language=locale,notes={["One Name"]="secret note"}})
    S.Locale:Initialize(S.db)
    S.Memory.Initialize();S.Relations.Initialize();S.SocialCapture.Initialize()
    PlaySound=function() error("replay attempted an alert") end
    TargetUnit=function() error("replay attempted a target change") end
    return c,S
end
local function click(b)
    assert(b:IsVisible(),"hidden button")
    b:GetScript("OnClick")(b,"LeftButton")
end
local function exercise(locale)
    local c,S=client(locale)
    local U=S.ReplayUI
    local ru=locale=="ruRU"
    local function step(elapsed) U.frame:GetScript("OnUpdate")(U.frame,elapsed) end
    local function has(widget,s) return widget:GetText():find(s,1,true)~=nil end
    local summary=S.Session:Summary()
    local target={name="Unchanged"}
    c.entities.target=target
    check(not U.frame and #S.Locale.conflicts==0,"lazy construction, non-conflicting translations")
    UIParent:SetSize(610,380)
    U:Show("live")
    check(U.frame:IsShown() and U.frame:GetWidth()*U.frame:GetEffectiveScale()<=610
        and U.frame:GetHeight()*U.frame:GetEffectiveScale()<=380,"fits a small screen")
    check(U.empty:IsVisible() and not U.chart:IsVisible() and not U.frame.protected,"no interactive timeline before observations")
    check(U.heading:GetText()==(ru and "Последние 30 секунд" or "Last 30 seconds"),"localized title")
    local frame=U.frame
    click(U.modes.clip)
    check(U.view.mode=="clip" and U.modes.clip.selected and U.empty:IsVisible()
        and U.modes.clip.caption:GetText()==(ru and "Закладка" or "Bookmark"),"empty bookmark has its own localized tab")
    check(has(U.emptyHint,"/gankmark clip") and has(U.emptyHint,ru and "колёсико" or "Middle-click")
        and has(U.emptyHint,ru and "сеанса" or "session") and has(U.emptyHint,ru and "заменит" or "replaces"),
        "empty state gives both controls and describes replacement and expiry")
    click(U.modes.death)
    check(U.empty:IsVisible() and U.modes.death.selected and has(U.emptyTitle,ru and "смертью" or "pre-death"),"missing death distinct from an empty live clip")
    S.db.enabled=false
    click(U.modes.live)
    check(has(U.emptyHint,ru and "выключено" or "off"),"disabled state explained")
    click(U.modes.clip)
    check(has(U.emptyTitle,ru and "Включи" or "Enable") and not S.db.enabled,"bookmark never enables observation")
    c.drive(true)
    click(U.tryDemo)
    check(U.frame==frame and not U.empty:IsVisible() and U.chart:IsVisible()
        and has(U.stamp,ru and "ПРИМЕР" or "DEMO"),"sample is labeled and reuses the panel")
    check(U.index==37 and not U.playing and U.frame:GetScript("OnUpdate")==nil,"preview opens paused on first targeting")
    check(U.rows[1].selected and U.who.full==U.view.killer and U.rows[1].track.confirmed,"killer track corresponds to exact identity")
    check(has(U.position,"12") and not has(U.position,"-") and has(U.metrics[1].value,"-19")
        and has(U.metrics[2].value,"-12") and has(U.metrics[3].value,"-12"),"elapsed vs signed event times")
    check(has(U.locked,"1") and has(U.seen,"3") and has(U.alert,U.view.killer),"single alert on the current frame")
    check(U.rows[1].samples[37].mark:IsVisible() and U.rows[1].samples[37].bar:GetHeight()>U.rows[1].samples[23].bar:GetHeight(),"targeting differs by height as well as color")
    click(U.metrics[1])
    check(U.index==23 and not U.playing,"jump to first sighting")
    click(U.metrics[3]);click(U.next)
    check(U.index>37,"forward by event")
    click(U.back)
    check(U.index==37,"backward by event")
    click(U.play);step(0.25)
    check(U.index==37 and U.playing,"fractional playback does not skip a frame")
    step(0.25)
    check(U.index==38,"half second advances one frame")
    click(U.rate);step(0.5)
    check(U.index==40,"double speed")
    click(U.rate);step(1)
    check(U.index==41,"half speed")
    click(U.rate);click(U.play)
    check(U.speed==1 and not U.playing and U.frame:GetScript("OnUpdate")==nil,"pause removes the frame script")
    U:Seek(47)
    check(has(U.locked,"2") and has(U.seen,"2"),"simultaneous opponents are counted")
    U:Seek(51)
    check(U.rows[1].samples[51].mark:IsVisible() and not U.rows[1].samples[51].bar:IsVisible()
        and U.rows[1].range:GetText()=="" and has(U.alert,ru and "скрыт" or "Stealth"),"stealth alert in a gap never suggests continuing sight or range")
    click(U.rows[2])
    check(U.focus==U.rows[2].track and U.who.full==U.focus.name and not U.rows[1].selected,"individual track focus")
    click(U.rows[2])
    check(U.focus==nil and U.rows[1].selected,"second click restores original summary")
    click(U.play);step(99)
    check(U.index==61 and not U.playing and not U.frame:GetScript("OnUpdate"),"clamp at end and stop")
    click(U.play)
    check(U.index==U.view.start and U.playing,"replay starts at first event")
    local x=0
    GetCursorPosition=function() return x,0 end
    local function point(n) x=(U.seek:GetLeft()+10*n-5)*U.seek:GetEffectiveScale() end
    point(37);U.seek.scripts.OnMouseDown(U.seek,"LeftButton")
    check(U.index==37 and not U.playing and U.scrubbing,"scaling applied exactly once")
    point(150);step(0.08)
    check(U.index==61,"drag clamps to end")
    point(-4);U.seek.scripts.OnMouseUp(U.seek,"LeftButton")
    check(U.index==1 and not U.scrubbing and not U.frame:GetScript("OnUpdate"),"releasing drag clamps to start and stops sampling")
    U.seek.scripts.OnMouseWheel(U.seek,-1)
    check(U.index==2,"mouse wheel steps one frame")
    U:Seek(51);click(U.play);S.Panels:ActivatePrimaryWindow(nil)
    check(not U.frame:IsShown() and not U.view and not U.playing and not U.rows[1].track and not U.frame:GetScript("OnUpdate"),"switching panels drops playback and captured names")
    check(c.entities.target==target and S.Session:Summary()==summary and not S.db.enabled
        and not S.db.replay and #S.Memory.db.events==0 and S.db.notes["One Name"]=="secret note","demo leaves target, alerts and preferences untouched")
    c.drive(false)
    S.db.enabled=true
    local list={}
    for i=1,14 do
        local name=i==4 and string.rep("Ж",30) or "Opponent "..i
        list[i]={name=name,id="name:"..name,guid="Player-1-"..i,active=true,rangeExact=true,rangeLo=i}
    end
    S.Replay:Scan(list)
    c.drive(true)
    check(S.Replay:Bookmark() and not U.frame:IsShown() and not U.view,"in-combat bookmark opens no viewer")
    c.drive(false)
    U:Show("live")
    check(U.pageControls:IsVisible() and #U.view.tracks==12 and U.view.truncated,"crowd limits disclosed and paged")
    local frozen=U.view
    click(U.nextPage)
    check(U.page==2 and U.rows[1].track==U.view.tracks[4],"navigation binds the next three entries")
    local long
    for i,track in ipairs(U.view.tracks) do
        if track.name==list[4].name then U:Page(math.ceil(i/3));long=U.rows[(i-1)%3+1] end
    end
    check(long and long.track.name==list[4].name and has(long.name,"..."),"long names shortened only for display")
    long.scripts.OnEnter(long)
    check(GameTooltip:GetText()==list[4].name,"hover retains full exact name")
    for i=2,U.page do click(U.prevPage) end
    check(not GameTooltip:IsShown() and U.page==1,"tooltip closes before page reassignment")
    c.advance(31);S.Replay:Scan({list[1]})
    check(U.view==frozen and #U.view.tracks==12,"recording never advances the open snapshot")
    click(U.modes.live)
    check(U.view~=frozen and #U.view.tracks==1 and not U.rows[2]:IsVisible() and not U.pageControls:IsVisible(),"Now refreshes and clears stale tracks")
    click(U.modes.clip)
    check(U.modes.clip.selected and #U.view.tracks==12 and not U.view.dead and not U.playing
        and has(U.hint,ru and "Новая закладка" or "next bookmark"),"bookmark survives the rolling window and displays a replacement hint")
    check(S.Replay:Bookmark() and #U.view.tracks==12,"replacing a bookmark cannot disturb a running view")
    click(U.modes.clip)
    check(#U.view.tracks==1 and U.rows[1].track.name==list[1].name and not U.pageControls:IsVisible(),
        "reopening the tab selects the replacement clip")
    c.advance(3)
    local death={started=GetTime(),at=GetServerTime(),id="death-1",victimGUID=c.entities.player.guid}
    S.Replay:OnOutcome("pending",death)
    U:Show("death")
    check(not U.view.killer and U.view.dead and not U.rows[1].selected,"no unconfirmed attribution")
    U:Seek(55);U:Play(true)
    S.Replay:OnConfirmed({id=death.id,at=death.at,name=list[1].name,sourceGUID=list[1].guid,
        victimGUID=death.victimGUID,source="death_recap"})
    U:Confirm("wrong")
    check(not U.view.killer,"unrelated confirmation ignored")
    U:Confirm(death.id)
    check(U.index==55 and U.playing and U.view.killer==list[1].name and U.metrics[3].value:GetText()=="-","late confirmation preserves the cursor and does not invent an alert")
    click(U.modes.clip);U:Confirm(death.id)
    check(U.view.mode=="clip" and not U.view.dead and not U.view.killer,"a death verdict never attaches to a bookmark")
    click(U.close);U:Confirm(death.id)
    check(not U.frame:IsShown() and not U.view,"confirmation never opens the viewer")
end
exercise("ruRU");exercise("enUS")
print("Session replay UI: "..checks.." checks passed")
