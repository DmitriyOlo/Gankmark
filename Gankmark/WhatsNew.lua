local addonName,S=...
local N={WIDTH=660,HEIGHT=500,VIEW_HEIGHT=330}
S.WhatsNew=N
local white="Interface\\Buttons\\WHITE8X8"
local labels={
    enUS={title="What's new",beta="Beta: in-game verification is still needed.",stable="Release highlights",scroll="Scroll to read all highlights",empty="No release highlights are available."},
    ruRU={title="Что нового",beta="Beta: ещё требуется проверка в игровом клиенте.",stable="Изменения выпуска",scroll="Прокрути, чтобы прочитать все изменения",empty="Новости этого выпуска пока недоступны."},
}
local function locale()
    return S.Locale and S.Locale.active=="ruRU" and "ruRU" or "enUS"
end
local function text(parent,value,x,y,width,size,color)
    local t=parent:CreateFontString(nil,"OVERLAY");S.Font(t,size)
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);t:SetWidth(width)
    t:SetJustifyH("LEFT");if t.SetJustifyV then t:SetJustifyV("TOP") end;t:SetWordWrap(true)
    t:SetTextColor(unpack(color or {0.20,0.16,0.11}));t:SetText(value or "");return t
end
local function button(parent,value,x,y,width,action)
    local b=CreateFrame("Button",nil,parent);b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);b:SetSize(width,28)
    local bg=b:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints(b);bg:SetColorTexture(0.35,0.25,0.14,1)
    b.label=text(b,value,3,6,width-6,13,{0.96,0.91,0.80});b.label:SetJustifyH("CENTER")
    b:SetScript("OnClick",action);return b
end
function N:Unread()
    local release=S.ReleaseNotes
    return S.db~=nil and release~=nil and type(release.version)=="string" and S.db.newsReadVersion~=release.version
end
function N:MarkRead()
    if self.frame and self.frame:IsShown() and S.db and S.ReleaseNotes then
        S.db.newsReadVersion=S.ReleaseNotes.version
    end
end
function N:Scroll(offset)
    self.offset=math.max(0,math.min(self.maxScroll or 0,offset or 0))
    if self.scroller then self.scroller:SetVerticalScroll(self.offset) end
    if self.thumb then
        self.thumb:ClearAllPoints()
        local available=self.VIEW_HEIGHT-self.thumbHeight
        local y=self.maxScroll>0 and available*self.offset/self.maxScroll or 0
        self.thumb:SetPoint("TOPLEFT",self.track,"TOPLEFT",0,-y)
    end
end
function N:Scale()
    if not self.frame then return end
    local width=S.Number(S.Read(UIParent.GetWidth,UIParent)) or 1024
    local height=S.Number(S.Read(UIParent.GetHeight,UIParent)) or 768
    self.frame:SetScale(math.max(0.1,math.min(1,(width-24)/self.WIDTH,(height-24)/self.HEIGHT)))
end
function N:Build()
    if self.frame then return end
    local f=CreateFrame("Frame",addonName.."WhatsNew",UIParent,"BackdropTemplate");self.frame=f;f:Hide()
    f:SetSize(self.WIDTH,self.HEIGHT);f:SetPoint("CENTER",UIParent,"CENTER",0,0);f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true);f:EnableMouse(true);f:SetMovable(true)
    f.primaryPanel=true;f.panelWidth=self.WIDTH;f.panelHeight=self.HEIGHT
    f:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=2})
    f:SetBackdropColor(0.91,0.85,0.72,1);f:SetBackdropBorderColor(0.37,0.25,0.12,1)
    if S.Panels then S.Panels.windows=S.Panels.windows or {};S.Panels.windows[#S.Panels.windows+1]=f end
    if type(UISpecialFrames)=="table" then table.insert(UISpecialFrames,addonName.."WhatsNew") end
    f:SetScript("OnShow",function()
        if S.Panels and S.Panels.ActivatePrimaryWindow then S.Panels:ActivatePrimaryWindow(f) end
        N:MarkRead()
    end)
    f:SetScript("OnHide",function() f:StopMovingOrSizing() end)
    local grip=CreateFrame("Frame",nil,f);grip:SetPoint("TOPLEFT",f,"TOPLEFT",0,0);grip:SetSize(590,74)
    grip:EnableMouse(true);grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart",function() f:StartMoving() end);grip:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
    self.title=text(f,"",26,22,520,21);self.version=text(f,"",27,53,530,12,{0.40,0.30,0.19})
    self.close=button(f,"x",608,18,28,function() f:Hide() end)
    local rule=f:CreateTexture(nil,"ARTWORK");rule:SetPoint("TOPLEFT",f,"TOPLEFT",26,-81);rule:SetSize(608,1);rule:SetColorTexture(0.49,0.34,0.18,0.45)
    self.scroller=CreateFrame("ScrollFrame",nil,f);self.scroller:SetPoint("TOPLEFT",f,"TOPLEFT",26,-99);self.scroller:SetSize(586,self.VIEW_HEIGHT)
    self.body=CreateFrame("Frame",nil,self.scroller);self.body:SetSize(586,self.VIEW_HEIGHT);self.scroller:SetScrollChild(self.body)
    self.scroller:EnableMouseWheel(true);self.scroller:SetScript("OnMouseWheel",function(_,delta) N:Scroll((N.offset or 0)-delta*42) end)
    self.track=CreateFrame("Frame",nil,f);self.track:SetPoint("TOPLEFT",f,"TOPLEFT",621,-99);self.track:SetSize(4,self.VIEW_HEIGHT)
    local track=self.track:CreateTexture(nil,"BACKGROUND");track:SetAllPoints(self.track);track:SetColorTexture(0.64,0.53,0.35,0.22)
    self.thumb=self.track:CreateTexture(nil,"ARTWORK");self.thumb:SetWidth(4);self.thumb:SetColorTexture(0.49,0.32,0.15,1)
    self.up=button(f,"^",575,444,26,function() N:Scroll((N.offset or 0)-N.VIEW_HEIGHT+32) end)
    self.down=button(f,"v",608,444,26,function() N:Scroll((N.offset or 0)+N.VIEW_HEIGHT-32) end)
    self.footer=text(f,"",26,448,532,11,{0.40,0.30,0.19});self.rows={}
end
function N:Render()
    local language=locale();local wording=labels[language]
    local release=S.ReleaseNotes or {};local entries=release[language] or release.enUS or {wording.empty}
    self.title:SetText(wording.title)
    self.version:SetText("GANKMARK / "..(release.version or S.VERSION or "?")..(release.beta and " / Beta" or ""))
    local y=0
    for i,entry in ipairs(entries) do
        local row=self.rows[i]
        if not row then
            row={number=text(self.body,tostring(i),0,0,24,14,{0.49,0.20,0.12}),body=text(self.body,"",32,0,548,14)}
            self.rows[i]=row
        end
        row.number:ClearAllPoints();row.number:SetPoint("TOPLEFT",self.body,"TOPLEFT",0,-y);row.number:Show()
        row.body:ClearAllPoints();row.body:SetPoint("TOPLEFT",self.body,"TOPLEFT",32,-y);row.body:SetText(entry);row.body:Show()
        local height=S.Number(S.Read(row.body.GetStringHeight,row.body)) or 72
        height=math.max(18,height);row.body:SetHeight(height);y=y+height+20
    end
    for i=#entries+1,#self.rows do self.rows[i].number:Hide();self.rows[i].body:Hide() end
    local contentHeight=math.max(self.VIEW_HEIGHT,y-20);self.body:SetHeight(contentHeight)
    self.maxScroll=math.max(0,contentHeight-self.VIEW_HEIGHT);self.thumbHeight=math.max(24,self.VIEW_HEIGHT*self.VIEW_HEIGHT/contentHeight)
    self.thumb:SetHeight(self.thumbHeight)
    if self.maxScroll>0 then self.track:Show();self.up:Show();self.down:Show() else self.track:Hide();self.up:Hide();self.down:Hide() end
    self.footer:SetText((release.beta and wording.beta or wording.stable)..(self.maxScroll>0 and ("\n"..wording.scroll) or ""))
    self:Scroll(0)
end
function N:Show()
    self:Build();self:Render();self:Scale();self.frame:Show();self:MarkRead()
end
function N:Hide()
    if self.frame then self.frame:Hide() end
end
