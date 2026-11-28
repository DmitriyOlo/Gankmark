-- Language/settings UI contracts in simulated Lua 5.1; no native font or security claim.
-- Usage: lua tests/locale_panels.lua /path/to/Gankmark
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
local combat,reloads=false,0
InCombatLockdown=function() return combat end
ReloadUI=function() reloads=reloads+1 end
assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
assert(loadfile(base.."/Locale.lua"))("Gankmark",S)
assert(loadfile(base.."/LocalePanels.lua"))("Gankmark",S)
assert(loadfile(base.."/Panels.lua"))("Gankmark",S)
-- Modules load before the persisted language is initialized.
S.db=S.Settings({notes={["Игрок с Именем"]="Моя русская заметка"}})
S.db.language="enUS";S.Locale:Initialize(S.db)
local savedNotes=S.db.notes
local P=S.Panels
local seen=false
S.WhatsNew={frame=make("Frame"),Unread=function() return not seen end,Show=function(self)
    seen=true;P:ActivatePrimaryWindow(self.frame);self.frame:Show()
end}
S.Command=function() end
P:BuildSettings();P:SyncLanguage()
local function click(widget) widget.scripts.OnClick(widget) end
check(P.tabButtons.language.label.text=="Language & news *","unread release has a small settings-tab marker")
check(P.languageButtons.auto.label.text=="Automatic" and P.languageButtons.ruRU.label.text=="Русский" and P.languageButtons.enUS.label.text=="English","language options identify themselves")
check(P.languageButtons.enUS.selected and P.languageStatus.text=="Currently: English","persisted English choice is shown after module loading")
check(P.whatsNew.label.text=="What's new / new version" and not seen,"news is not opened by settings construction")
local sidebar={}
for _,b in pairs(P.tabButtons) do sidebar[#sidebar+1]=b end
table.sort(sidebar,function(a,b) return a.points.TOPLEFT.y>b.points.TOPLEFT.y end)
for i=2,#sidebar do
    check(-sidebar[i-1].points.TOPLEFT.y+sidebar[i-1].h<=-sidebar[i].points.TOPLEFT.y,"sidebar tabs do not overlap")
end
click(P.languageReload)
check(reloads==0,"active language does not reload unnecessarily")
click(P.languageButtons.ruRU)
check(S.db.language=="ruRU" and S.Locale.active=="enUS" and S.Locale:Pending(),"selection saves immediately but does not partially switch the interface")
check(P.languageButtons.ruRU.selected and P.languageStatus.text:find("reload",1,true),"pending selection explains the explicit reload")
combat=true;P:SyncLanguage();click(P.languageReload)
check(reloads==0 and P.languageReload.label.text=="Apply after combat","combat prevents a language reload and explains why")
combat=false;P:SyncLanguage();click(P.languageReload)
check(reloads==1,"user can explicitly apply outside combat")
check(S.db.notes==savedNotes and S.db.notes["Игрок с Именем"]=="Моя русская заметка","language selection leaves saved personal text intact")
click(P.languageButtons.enUS)
check(not S.Locale:Pending(),"selecting the current language cancels pending application")
P.settings:Show();click(P.whatsNew)
check(seen and S.WhatsNew.frame:IsShown() and not P.settings:IsShown(),"opening news replaces settings")
check(P.tabButtons.language.label.text=="Language & news" and P.whatsNew.label.text=="What's new","reading news removes both unread indicators")
P:ActivatePrimaryWindow(P.settings);P.settings:Show()
check(not S.WhatsNew.frame:IsShown(),"opening another main panel hides news")
S.Memory={StorageStats=function() return {people=11,events=14,unsavedActive=0,maxPeople=300,maxEvents=600} end}
P:UpdateArchiveStatus()
check(P.archiveStatus.text=="Archive: 11 names / 14 entries","English counts use plural names and entries rather than Russian endings")
P:ShowNote("Игрок с Именем")
check(P.noteName.text=="Игрок с Именем" and P.noteEdit.text=="Моя русская заметка","translated note editor preserves the player name and authored note")
check(P.noteSave.label.text=="Save" and P.noteCancel.label.text=="Discard changes","note controls use selected language")
click(P.languageButtons.auto)
check(S.db.language=="auto" and S.Locale:Pending(),"automatic choice resolves against the Russian client without live switching")
S.Locale:Initialize(S.db);P:SyncLanguage();P:UpdateArchiveStatus()
check(P.languageStatus.text=="Сейчас: Русский" and P.archiveStatus.text=="Архив: 11 имён / 14 записей","Russian display and plural forms remain available after initialization")
print("PASS locale panels: "..checks.." assertions (simulated Lua 5.1)")
