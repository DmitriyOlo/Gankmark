-- Lua 5.1 note draft and copy-window scenarios. No client input simulation.
-- Usage: lua tests/notes.lua /path/to/Gankmark
local base=arg and arg[1] or "."
local checks=0
local function check(ok,name) assert(ok,name);checks=checks+1 end
local methods={}
local function make(kind,name,parent,template)
    assert(not template or not template:find("Secure"),"notes and copy windows must be unprotected")
    return setmetatable({kind=kind,name=name,parent=parent,scripts={},points={},shown=true},{__index=methods})
end
CreateFrame=make
function methods:CreateTexture() return make("Texture",nil,self) end
function methods:CreateFontString() return make("FontString",nil,self) end
function methods:SetPoint(point,relative,relativePoint,x,y) self.points[point]={relative=relative,point=relativePoint,x=x,y=y} end
function methods:ClearAllPoints() self.points={} end
function methods:SetSize(w,h) self.w,self.h=w,h end
function methods:SetWidth(w) self.w=w end
function methods:SetHeight(h) self.h=h end
function methods:GetWidth() return self.w or 100 end
function methods:GetHeight() return self.h or 100 end
function methods:SetText(v) self.text=v or "";if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self,false) end end
function methods:GetText() return self.text or "" end
function methods:SetScript(key,fn) self.scripts[key]=fn end
function methods:SetScale(v) self.scale=v end
function methods:SetFrameStrata(v) self.strata=v end
function methods:SetMultiLine(v) self.multiline=v end
function methods:SetMaxLetters(v) self.maxLetters=v end
function methods:ClearFocus() self.focused=false end
function methods:SetFocus() self.focused=true end
function methods:HighlightText() self.highlighted=true end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false;if self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:IsShown() return self.shown end
function methods:SetScrollChild(c) self.child=c end
function methods:GetVerticalScroll() return self.offset or 0 end
function methods:SetVerticalScroll(value) self.offset=value end
function methods:GetCursorPosition() return self.cursor or 0 end
function methods:SetCursorPosition(value) self.cursor=value end
function methods:SetMinMaxValues(lo,hi) self.minimum,self.maximum=lo,hi end
function methods:SetValue(value) self.value=value;if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,value) end end
function methods:GetValue() return self.value or 0 end
for _,n in ipairs({"SetOrientation","SetValueStep","SetObeyStepOnDrag","SetThumbTexture","SetAutoFocus","SetAllPoints","SetAlpha","SetClampedToScreen","SetFont","SetJustifyH","SetTextColor","SetMovable","SetBackdrop","SetBackdropColor","SetBackdropBorderColor","RegisterForDrag","SetColorTexture","SetWordWrap","SetTextInsets","EnableMouse"}) do methods[n]=function() end end
UIParent=make("Frame","UIParent");UIParent:SetSize(1200,900)
UISpecialFrames={};STANDARD_TEXT_FONT="Test";GetLocale=function() return "ruRU" end
local S={}
assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
assert(S.NOTE_LIMIT==400 and S.CleanNote and S.NoteLength,"production Unicode note helpers loaded")
local migrated=S.Settings({schema=1,x=1e308,y=-1e308,width=340})
check(migrated.x<=3000 and migrated.x>=-3000 and migrated.y<=2000 and migrated.y>=-2000,"legacy anchor conversion cannot reintroduce extreme raw coordinates after sanitization")
migrated=S.Settings({schema=1,x=100,y=100,width=340})
check(migrated.x==-90 and migrated.y==306 and migrated.anchorMode=="topleft","valid legacy center position still converts to the same top-left anchor")
S.db={notes={["Альфа Игрок"]="Исходная заметка"},watchlist={}}
local saves,toggles,refreshes=0,0,0
S.Features={SetNote=function(name,text) saves=saves+1;local value=S.CleanNote(text);S.db.notes[name]=value~="" and value or nil end,
    ToggleWatch=function(r) toggles=toggles+1;S.db.watchlist[r.name]=not S.db.watchlist[r.name] or nil end}
S.Refresh=function() refreshes=refreshes+1 end
assert(loadfile(base.."/AlertCard.lua"))("Gankmark",S)
assert(loadfile(base.."/Panels.lua"))("Gankmark",S)
local P=S.Panels
local function click(widget) widget.scripts.OnClick(widget) end
local function typeNote(value) P.noteEdit:SetText(value);P.noteEdit.scripts.OnTextChanged(P.noteEdit,true) end
P:ShowNote("Альфа Игрок")
check(P.noteWindow.strata=="FULLSCREEN_DIALOG" and P.noteEdit.multiline,"multiline editor stays above the book")
check(P.noteEdit:GetText()=="Исходная заметка" and P.noteEdit.maxLetters==1600,"saved note and human character limit loaded")
typeNote("Русский черновик\nВторая строка")
check(P.noteCount.text==S.NoteLength(P.noteEdit:GetText()).." / 400","counter counts Unicode characters, not UTF-8 bytes")
check(P.noteStatus.text:find("несохранённые",1,true),"dirty state is explicit")
P.noteEdit.cursor=12
P:ShowNote("Альфа Игрок")
check(P.noteEdit:GetText()=="Русский черновик\nВторая строка","reopening same identity preserves draft")
check(P.noteEdit.cursor==12,"reopening same visible editor preserves caret")
P:ShowNote("Бета Игрок");typeNote("Другой черновик");P:ShowNote("Альфа Игрок")
check(P.noteEdit:GetText()=="Русский черновик\nВторая строка","switching people preserves separate drafts")
P.noteEdit.scripts.OnCursorChanged(P.noteEdit,0,-180,1,18)
check(P.noteScroll:GetVerticalScroll()==68,"typing below visible area scrolls caret into view")
P.noteEdit.scripts.OnCursorChanged(P.noteEdit,0,-10,1,18)
check(P.noteScroll:GetVerticalScroll()==10,"moving caret above visible area scrolls back")
P.noteEdit.scripts.OnEscapePressed();P:ShowNote("Бета Игрок")
check(P.noteEdit:GetText()=="Другой черновик" and saves==0,"Escape retains session draft without saving")
click(P.noteCancel);P:ShowNote("Бета Игрок")
check(P.noteEdit:GetText()=="" and P.noteDrafts["Бета Игрок"]==nil,"explicit discard removes only selected draft")
P:ShowNote("Альфа Игрок");click(P.noteWatch)
check(not S.db.watchlist["Альфа Игрок"] and toggles==0 and P.noteDraft.watched,"danger mark is staged until save")
click(P.noteSave)
check(S.db.notes["Альфа Игрок"]=="Русский черновик\nВторая строка" and S.db.watchlist["Альфа Игрок"],"Save commits text and staged mark to same identity")
check(P.noteDrafts["Альфа Игрок"]==nil and not P.noteWindow:IsShown(),"save clears draft and closes editor")
P:ShowNote("Альфа Игрок");click(P.noteSave)
check(saves==1 and toggles==1,"unchanged save creates no note or mark event")
P:ShowNote("Альфа Игрок");click(P.noteWatch);typeNote("Отбросить это");click(P.noteCancel)
check(S.db.watchlist["Альфа Игрок"] and S.db.notes["Альфа Игрок"]=="Русский черновик\nВторая строка","discard does not apply staged mark or text")
P:ShowNote("Альфа Игрок");S.db.watchlist["Альфа Игрок"]=nil;click(P.noteSave)
check(not S.db.watchlist["Альфа Игрок"] and toggles==1,"untouched editor does not revert external mark change")
P:ShowNote("Бета Игрок");typeNote(string.rep("Ж",200));click(P.noteSave)
check(S.NoteLength(S.db.notes["Бета Игрок"])==200,"long Russian note saves fully instead of cutting at 240 bytes")
P:ShowNote("Бета Игрок");typeNote(string.rep("Ж",401));click(P.noteSave)
check(P.noteWindow:IsShown() and S.NoteLength(S.db.notes["Бета Игрок"])==200,"over-limit input is rejected without silent truncation")
check(P.noteStatus.text:find("Сократи на 1",1,true),"over-limit state tells user what to fix")
typeNote("");click(P.noteSave)
check(S.db.notes["Бета Игрок"]==nil,"saving empty note removes stored text")
P:ShowNote("Альфа Игрок");typeNote("Закрытая заметка");P.noteWindow:Hide();P:ShowNote("Альфа Игрок")
check(P.noteEdit:GetText()=="Закрытая заметка","close button path also keeps draft")
local before=saves;P.noteEdit.scripts.OnEnterPressed(P.noteEdit)
check(saves==before and P.noteWindow:IsShown(),"plain Enter does not save")
IsControlKeyDown=function() return true end;P.noteEdit.scripts.OnEnterPressed(P.noteEdit);IsControlKeyDown=nil
check(saves==before+1 and not P.noteWindow:IsShown(),"Ctrl Enter explicitly saves")
P:ShowCopy("Альфа Игрок","Первая строка\nВторая строка")
check(P.copyWindow:IsShown() and P.copyWindow.strata=="FULLSCREEN_DIALOG","copy snapshot opens above book")
check(P.copyText.multiline and P.copyText.focused and P.copyText.highlighted,"copy snapshot is selected for manual copy")
check(P.copySnapshot=="Первая строка\nВторая строка" and P.copyText:GetText()==P.copySnapshot,"export snapshot retains exact newlines")
P.copyText.text="Accidental typing";P.copyText.scripts.OnTextChanged(P.copyText,true)
check(P.copyText:GetText()==P.copySnapshot,"typing cannot alter export snapshot")
P:ShowCopy("Другой игрок",string.rep("Длинная строка\n",50))
check(P.copyText.h>258 and P.copyTitle.text=="Другой игрок","long snapshot remains scrollable and updates title")
P.copyText.scripts.OnEscapePressed()
check(not P.copyWindow:IsShown() and not P.copyText.focused,"Escape closes copy window and releases keyboard focus")
-- Wrapped paragraphs need their rendered height, not just a count of newlines.
local unbroken=string.rep("Широкая строка без ручного переноса. ",250)
P:ShowCopy("Большое досье",unbroken)
check(P.copyText.h>258 and P.copySnapshot==unbroken,"copy fallback includes wrapped paragraphs without altering the export")
P.copyMeasure.GetStringHeight=function(self)
    check(self.text==unbroken,"copy measurement receives the exact exported content before reading font height")
    return 9000
end
P:FitCopyText()
check(P.copyText.h>=9024,"copy scroll child reaches the full client-measured wrapped text height")
P.copyMeasure.GetStringHeight=function() return 30 end
P:ShowCopy("Короткое досье","Коротко")
check(P.copyText.h==258,"shorter copied content resets height instead of retaining a long empty scroll tail")
P.copyMeasure.GetStringHeight=nil
-- Data controls: minute default, one command per drag and meaningful capacity.
S.db=S.Settings({archivePeople=450,archiveEvents=900});S.UI={pending=false};S.Context={Status=function() return "Наблюдение включено" end}
S.LayoutValue=function(key) return S.db[key] end
local commands={}
S.Command=function(value)
    commands[#commands+1]=value
    local retained=value:match("^retention (%d+)$")
    if retained then S.db.retention=tonumber(retained) end
    if value=="deaths" then S.db.rememberDeaths=not S.db.rememberDeaths end
end
local storage={people=1,events=2,maxPeople=300,maxEvents=600,full=false,unsavedActive=0}
S.Memory={StorageStats=function() return storage end}
P:BuildSettings();P:Sync();P:SelectTab("data")
local retention=P.retentionControl
check(retention.slider.minimum==5 and retention.slider.maximum==120 and retention.value.text=="60 с","data slider shows one-minute default and allowed range")
check(P.retentionStatus==retention.value and P.retentionMinute.selected,"legacy retention ref preserved and one-minute action selected")
check(P.archiveStatus.text=="Архив: 1 имя / 2 записи","archive summary uses actual counts and readable plurals")
check(P.archiveDetail.text=="Лимиты: имена — 450 / события — 900","normal archive exposes configured limits without overflow warning")
retention.slider.scripts.OnMouseDown(retention.slider,"LeftButton");retention.slider:SetValue(75);P:Sync()
check(retention.value.text=="75 с" and S.db.retention==60 and #commands==0,"drag previews without commands and periodic sync does not move thumb")
retention.slider.scripts.OnMouseUp(retention.slider,"LeftButton")
check(#commands==1 and commands[1]=="retention 75" and S.db.retention==75,"one release applies selected retention once")
retention:Commit();check(#commands==1,"unchanged retention commit does not repeat command")
click(P.retentionMinute);P:Sync()
check(commands[#commands]=="retention 60" and retention.value.text=="60 с" and P.retentionMinute.selected,"one-minute button restores60seconds and syncs slider")
storage={people=300,events=600,maxPeople=300,maxEvents=600,full=true,unsavedActive=0};P:UpdateArchiveStatus()
check(not P.archiveDetail.text:find("не помещаются",1,true),"full rotating archive alone does not claim missing observations")
storage.unsavedActive=9;P:UpdateArchiveStatus()
check(P.archiveDetail.text:find("не помещаются в архив: 9",1,true) and P.archiveDetail.text:find("Живой список показывает всех",1,true),"actual unsaved active people are explicitly distinguished from live visibility")
storage.unsavedActive=0;P:UpdateArchiveStatus()
check(not P.archiveDetail.text:find("не помещаются",1,true),"resolved archive overflow clears warning")
-- People controls separate factual social memory from manual danger marks.
P:SelectTab("blacklist")
check(P.tabs.blacklist:IsShown() and not P.tabs.alerts:IsShown() and P.tabButtons.blacklist.label.text=="Люди и метки","people tab replaces blacklist-centered navigation")
check(P.socialStatus.text:find("недоступна",1,true),"missing death capture module is explicitly unavailable without disabling social labels")
local forgets,sequence={}, {}
local evidence={["Напавший Игрок"]="Подтверждённый урон"}
S.Blacklist={
    Status=function() return "Автодобавление недоступно в клиенте","Ручной чёрный список работает." end,
    Forget=function(name) forgets[#forgets+1]=name;sequence[#sequence+1]="forget";evidence[name]=nil end,
}
S.SocialCapture={Status=function() return "Память о PvP включена","Запоминаются только подтверждённые смерти от игроков." end}
P:Sync()
check(P.socialStatus.text=="Память о PvP включена" and P.socialDetail.text=="Запоминаются только подтверждённые смерти от игроков.","status comes from actual social capture module")
click(P.rememberDeaths)
check(not S.db.rememberDeaths and P.rememberDeaths.label.text:find("выкл",1,true),"death memory preference turns off independently of blacklist")
click(P.rememberDeaths)
check(S.db.rememberDeaths and P.rememberDeaths.selected,"death memory preference turns on without changing relationship classifications")
click(P.openFavorites);check(commands[#commands]=="favorites","settings open favorites directly")
local openedTarget=0;S.OpenCurrentPerson=function() openedTarget=openedTarget+1 end
click(P.currentPerson);check(openedTarget==1,"settings can save/open the selected player directly")
S.db.notes["Напавший Игрок"]="Не терять заметку";S.db.watchlist["Напавший Игрок"]=true
P:ShowNote("Напавший Игрок");click(P.noteWatch)
check(#forgets==0 and evidence["Напавший Игрок"] and S.db.watchlist["Напавший Игрок"],"staged removal does not erase automatic evidence")
click(P.noteCancel)
check(#forgets==0 and evidence["Напавший Игрок"] and S.db.watchlist["Напавший Игрок"],"discard preserves blacklist and evidence")
local originalToggle=S.Features.ToggleWatch
S.Features.ToggleWatch=function(record) sequence[#sequence+1]="toggle";originalToggle(record) end
P:ShowNote("Напавший Игрок");click(P.noteWatch);click(P.noteSave)
check(forgets[1]=="Напавший Игрок" and sequence[1]=="forget" and sequence[2]=="toggle","saved removal suppresses automatic episode before roster refresh")
check(not evidence["Напавший Игрок"] and not S.db.watchlist["Напавший Игрок"] and S.db.notes["Напавший Игрок"]=="Не терять заметку","blacklist removal clears evidence and preserves note")
S.db.watchlist["Напавший Игрок"]=true;sequence={}
S.Blacklist.Forget=function(name) sequence[#sequence+1]="forget";S.db.watchlist[name]=nil end
P:ShowNote("Напавший Игрок");click(P.noteWatch);click(P.noteSave)
check(#sequence==1 and sequence[1]=="forget" and not S.db.watchlist["Напавший Игрок"],"Forget integrations that also remove membership cannot cause re-adding")
-- Staged mark intent stays distinct from an untouched field after an outside change.
P:ShowNote("Внешняя Метка")
S.db.watchlist["Внешняя Метка"]=true;P:UpdateNoteStatus()
check(P.noteDraft.watched and P.noteDraft.baseWatched and P.noteWatch.label.text=="После сохранения: в чёрном списке","untouched mark and caption follow an external live change")
click(P.noteWatch)
check(not P.noteDraft.watched and P.noteDraft.watchTouched,"first click toggles actual visible mark, not stale editor state")
click(P.noteSave)
check(not S.db.watchlist["Внешняя Метка"],"saving explicit removal applies the displayed state")
P:ShowNote("Совпавшая Метка");click(P.noteWatch)
S.db.watchlist["Совпавшая Метка"]=true;P:UpdateNoteStatus();click(P.noteWatch)
check(not P.noteDraft.watched and P.noteDraft.watchTouched,"returning to original draft value is still explicit intent after outside change")
click(P.noteSave)
check(not S.db.watchlist["Совпавшая Метка"],"explicit undo cannot silently revert to an external mark")

-- The banner can shorten its visible summary while preserving authored
-- paragraphs in the full hover snapshot and its exact dossier identity.
local tooltip={}
GameTooltip={GetOwner=function(self) return self.owner end,SetOwner=function(self,owner) self.owner=owner end,
    SetText=function(_,value) tooltip={value} end,AddLine=function(_,value) tooltip[#tooltip+1]=value end,
    Show=function() end,Hide=function() end}
S.Memory={Get=function(name) return name=="Игрок С Записью" and {name=name} or nil end};S.Book={}
local fullNote=string.rep("Ж",195).."\n"..string.rep("Я",204)
local fullMemory="Ты записал 27.11.2026: Первая часть.\nВторая часть."
P:Banner("ЗНАКОМЫЙ РЯДОМ","Игрок С Записью",1,"Краткая справка",{name="Игрок С Записью",note=fullNote,recollectionText=fullMemory})
check(P.bannerContext.note==fullNote and P.bannerContext.recollectionText==fullMemory,"banner snapshot retains all400 Unicode note characters and authored paragraph breaks")
P:BannerTooltip()
local fullTooltip=table.concat(tooltip,"\n")
check(fullTooltip:find(fullNote,1,true) and fullTooltip:find(fullMemory,1,true) and P:BannerActionName()=="Игрок С Записью","full paragraph-preserving banner tooltip remains bound to the exact player's dossier")
check(S.CleanText("Первая\nВторая",100)=="Первая Вторая" and S.CleanText("Первая\r\nВторая|",100,true)=="Первая\nВторая","multiline display cleaning preserves paragraph mode while default single-line callers keep their existing behavior")

print("Notes/data: "..checks.." checks passed")
