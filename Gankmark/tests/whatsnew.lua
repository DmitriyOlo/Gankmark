-- Native frame API simulation; validates behavior, not client rendering.
local base=arg and arg[1] or "."
local checks,created=0,{}
local function check(value,message) assert(value,message);checks=checks+1 end
local methods={}
local function make(kind,name,parent,template)
    check(not template or not template:find("Secure"),"release notes use only unprotected widgets")
    local f=setmetatable({kind=kind,name=name,parent=parent,shown=true,scripts={},points={}},{__index=methods})
    created[#created+1]=f;return f
end
CreateFrame=make
function methods:CreateTexture(name,layer) return make("Texture",name,self) end
function methods:CreateFontString(name,layer) return make("FontString",name,self) end
function methods:SetText(value) self.text=value end
function methods:GetText() return self.text end
function methods:SetFont(path,size) self.fontSize=size end
function methods:SetSize(w,h) self.w,self.h=w,h end
function methods:SetWidth(w) self.w=w end
function methods:SetHeight(h) self.h=h end
function methods:GetWidth() return self.w end
function methods:GetHeight() return self.h end
function methods:GetStringHeight()
    -- Deliberately exercise overflow: a narrow reading viewport needs scrolling.
    return math.max(18,math.ceil(#(self.text or "")/60)*18)
end
function methods:SetPoint(point,relative,relativePoint,x,y) self.points[point]={relative=relative,point=relativePoint,x=x,y=y} end
function methods:ClearAllPoints() self.points={} end
function methods:SetScript(key,callback) self.scripts[key]=callback end
function methods:Show() local changed=not self.shown;self.shown=true;if changed and self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() local changed=self.shown;self.shown=false;if changed and self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:IsShown() return self.shown end
function methods:SetScale(value) self.scale=value end
function methods:SetScrollChild(value) self.child=value end
function methods:SetVerticalScroll(value) self.offset=value end
function methods:StartMoving() self.moving=true end
function methods:StopMovingOrSizing() self.moving=false end
for _,method in ipairs({"SetColorTexture","SetTextColor","SetBackdrop","SetBackdropColor","SetBackdropBorderColor","SetFrameStrata","SetClampedToScreen","EnableMouse","EnableMouseWheel","SetMovable","SetJustifyH","SetJustifyV","SetWordWrap","SetAllPoints","RegisterForDrag"}) do methods[method]=function() end end
UIParent=make("Frame","UIParent");UIParent:SetSize(1400,900);UISpecialFrames={};STANDARD_TEXT_FONT="Test"
local S={};assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
S.Locale={active="enUS"}
assert(loadfile(base.."/ReleaseNotes.lua"))("Gankmark",S)
local before=#created
assert(loadfile(base.."/WhatsNew.lua"))("Gankmark",S)
local N=S.WhatsNew
check(#created==before and not N.frame,"loading module neither constructs nor opens the news window")
check(not N:Unread(),"uninitialized database is not dereferenced")
local notes={A="Authored note"};local memory={profiles={A={encounters=2}}}
S.db={newsReadVersion="",notes=notes,memory=memory}
check(N:Unread(),"new installation displays a quiet unread marker")
N:MarkRead();check(S.db.newsReadVersion=="","mark-read cannot consume highlights before a visible window exists")
local settings=make("Frame","Settings",UIParent);settings.primaryPanel=true
local activated=0
S.Panels={windows={settings},ActivatePrimaryWindow=function(self,active)
    activated=activated+1
    for _,other in ipairs(self.windows) do if other.primaryPanel and other~=active then other:Hide() end end
end}
N:Build();check(not N.frame:IsShown() and N:Unread(),"lazy construction stays hidden and preserves unread state")
check(#S.Panels.windows==2 and N.frame.primaryPanel,"news participates in existing primary-panel policy")
local allocated=#created;N:Build();check(#created==allocated,"building twice reuses the same widgets")
check(UISpecialFrames[#UISpecialFrames]=="GankmarkWhatsNew","Escape closes the named news window")
N:Show()
check(N.frame:IsShown() and not settings:IsShown() and activated==1,"explicit opening closes another primary window")
check(S.db.newsReadVersion==S.ReleaseNotes.version and not N:Unread(),"opening the visible release marks that version read")
check(N.title.text=="What's new" and N.rows[1].body.text==S.ReleaseNotes.enUS[1],"English reads English generated highlights")
check(#N.rows==#S.ReleaseNotes.enUS,"every generated highlight is available")
-- Scrolling must remain covered when the current release has only short notes.
local currentEnglish=S.ReleaseNotes.enUS
S.ReleaseNotes.enUS={string.rep("A long release highlight. ",40),"A second release highlight."};N:Render()
check(N.maxScroll>0 and N.track:IsShown() and N.down:IsShown(),"overflow has both wheel and page-button navigation")
N:Scroll(99999);check(N.offset==N.maxScroll and N.scroller.offset==N.maxScroll,"scrolling is clamped at the final highlight")
N:Scroll(-10);check(N.offset==0,"scrolling is clamped at the start")
N.scroller.scripts.OnMouseWheel(N.scroller,-1);check(N.offset==math.min(42,N.maxScroll),"mouse wheel advances through the notes")
N.down.scripts.OnClick();check(N.offset>0 and N.offset<=N.maxScroll,"page-down stays in range")
N.up.scripts.OnClick();check(N.offset>=0,"page-up stays in range")
S.ReleaseNotes.enUS=currentEnglish;N:Render()
N:Hide();check(not N.frame:IsShown() and not N:Unread(),"closing keeps the read marker")
settings:Show();S.db.newsReadVersion="0.15.0";check(N:Unread(),"an older read version does not hide a new release marker")
N:MarkRead();check(S.db.newsReadVersion=="0.15.0","hidden window cannot mark the new version read")
S.Locale.active="ruRU";N:Show()
check(N.title.text=="Что нового" and N.rows[1].body.text==S.ReleaseNotes.ruRU[1],"Russian reads Russian generated highlights")
check(S.db.notes==notes and notes.A=="Authored note" and S.db.memory==memory and memory.profiles.A.encounters==2,"reading and language choice never mutate user records")
check(N.footer.text:find(S.ReleaseNotes.beta and "Beta" or "Изменения выпуска",1,true),"footer reflects the generated release channel")
UIParent:SetSize(640,480);N:Scale();check(N.frame.scale*660<=616 and N.frame.scale*500<=456,"whole reading window fits a small viewport")
N.frame:StartMoving();N.close.scripts.OnClick();check(not N.frame:IsShown() and not N.frame.moving,"close ends movement and hides the window")
S.Locale.active="deDE";N:Show();check(N.title.text=="What's new","unsupported UI locales use English")
local savedRussian=S.ReleaseNotes.ruRU;S.ReleaseNotes.ruRU=nil;S.Locale.active="ruRU";N:Render()
check(N.rows[1].body.text==S.ReleaseNotes.enUS[1],"missing Russian release highlights fall back to English")
S.ReleaseNotes.ruRU=savedRussian
local savedEnglish=S.ReleaseNotes.enUS;S.ReleaseNotes.enUS={"Short single highlight"};S.Locale.active="enUS";N:Render()
check(N.maxScroll==0 and not N.track:IsShown() and not N.down:IsShown(),"short releases need no inactive scroll controls")
check(not N.rows[2].body:IsShown() and not N.rows[2].number:IsShown(),"shorter releases hide stale extra rows")
S.ReleaseNotes.enUS=savedEnglish;N:Render();check(N.rows[2].body:IsShown(),"rerender restores hidden rows without new allocations")
local shownCount=#created;N:Hide();N:Show();check(#created==shownCount,"open/close cycles reuse all widgets")
if WHATSNEW_CAPTURE then WHATSNEW_CAPTURE(N,created,S) end
print("PASS whatsnew: "..checks.." assertions (simulated Lua 5.1; native visuals untested)")
