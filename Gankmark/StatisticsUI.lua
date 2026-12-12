local addonName,S=...
local L=S.L or function(text) return text end
local T={page="overview",period="7d",locationMode="zones",zonePage=1,drawerPage=1,WIDTH=940,HEIGHT=650}
S.StatisticsUI=T
local white="Interface\\Buttons\\WHITE8X8"
local C={ink={0.20,0.16,0.11},muted={0.34,0.28,0.20},rust={0.49,0.20,0.12},gold={0.68,0.50,0.24},paper={0.91,0.85,0.72},light={0.96,0.91,0.80},leather={0.16,0.12,0.085},teal={0.18,0.40,0.40},track={0.79,0.71,0.56}}
local classColors={WARRIOR={0.61,0.43,0.27},PALADIN={0.73,0.40,0.53},HUNTER={0.39,0.57,0.27},ROGUE={0.70,0.58,0.15},PRIEST={0.62,0.61,0.57},SHAMAN={0.19,0.40,0.72},MAGE={0.24,0.58,0.68},WARLOCK={0.48,0.38,0.65},DRUID={0.80,0.40,0.13},UNKNOWN={0.49,0.46,0.39}}
local pages={{"overview","Обзор"},{"population","Классы и уровни"},{"locations","Локации"},{"activity","Активность"}}
local periods={{"today","Сегодня"},{"7d","7 дней"},{"30d","30 дней"},{"all","Весь архив"}}
local function number(value) return S.Number(value) or 0 end
local function whole(value) return tostring(math.floor(number(value))) end
local function pct(value)
    local n=number(value)
    if n>0 and n<0.1 then return "<0.1%" end
    if n>99.9 and n<100 then return ">99.9%" end
    return string.format((n>0 and n<1 or n>99 and n<100) and "%.1f%%" or "%.0f%%",n)
end
local function shown(frame,yes) if yes then frame:Show() else frame:Hide() end end
local function rect(parent,x,y,w,h,color,layer)
    local t=parent:CreateTexture(nil,layer or "BACKGROUND");t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);t:SetSize(w,h)
    t:SetColorTexture(color[1],color[2],color[3],color[4] or 1);return t
end
local function label(parent,value,x,y,w,h,size,color,wrap)
    local t=parent:CreateFontString(nil,"OVERLAY");S.Font(t,size or 12);t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);t:SetSize(w,h)
    t:SetJustifyH("LEFT");if t.SetJustifyV then t:SetJustifyV("TOP") end;t:SetWordWrap(wrap==true)
    color=color or C.ink;t:SetTextColor(color[1],color[2],color[3],1);t:SetText(value or "");return t
end
local function fit(widget,value,width,size)
    value=value or "";size=size or 12
    if not T.measure then
        T.measure=T.root:CreateFontString(nil,"OVERLAY");T.measure:Hide();T.measure:SetWordWrap(false);T.measure:SetWidth(0)
    end
    local measure=T.measure;S.Font(measure,size)
    local function length(text)
        measure:SetText(text)
        local measured=S.Number(S.Read(measure.GetStringWidth,measure))
        if measured then return measured end
        local n=0;for _ in text:gmatch("[^\128-\191][\128-\191]*") do n=n+1 end
        return n*size*0.64
    end
    if length(value)<=width then widget:SetText(value);return end
    local chars={};for c in value:gmatch("[^\128-\191][\128-\191]*") do chars[#chars+1]=c end
    local lo,hi=0,#chars
    while lo<hi do
        local mid=math.ceil((lo+hi)/2)
        if length(table.concat(chars,"",1,mid).."...")<=width then lo=mid else hi=mid-1 end
    end
    widget:SetText(table.concat(chars,"",1,lo).."...")
end
local function frame(parent,x,y,w,h)
    local f=CreateFrame("Frame",nil,parent);f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);f:SetSize(w,h);return f
end
local function card(parent,x,y,w,h)
    local f=frame(parent,x,y,w,h);rect(f,0,0,w,h,C.light);rect(f,0,h-1,w,1,{0.62,0.48,0.29,0.45},"ARTWORK");return f
end
function T:HideTooltip()
    if GameTooltip and self.tooltipOwner and S.Read(GameTooltip.GetOwner,GameTooltip)==self.tooltipOwner then GameTooltip:Hide() end
    self.tooltipOwner=nil;self.hovered=nil
end
function T:Tooltip(owner,title,body)
    if not GameTooltip then return end
    self.tooltipOwner=owner;GameTooltip:SetOwner(owner,"ANCHOR_RIGHT");GameTooltip:SetText(title or L("Статистика"),1,0.87,0.59)
    if body and body~="" then GameTooltip:AddLine(body,0.92,0.89,0.82,true) end
    GameTooltip:Show()
end
local function hover(widget)
    widget:EnableMouse(true)
    widget:SetScript("OnEnter",function() T.hovered=widget;if widget.tipTitle then T:Tooltip(widget,widget.tipTitle,widget.tipBody) end end)
    widget:SetScript("OnLeave",function() if T.hovered==widget then T:HideTooltip() end end)
end
local function button(parent,value,x,y,w,action,dark)
    local b=CreateFrame("Button",nil,parent);b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);b:SetSize(w,28);b.dark=dark
    b.bg=rect(b,0,0,w,28,dark and {0.25,0.18,0.11} or {0.78,0.68,0.49,0.45});b.rule=rect(b,0,27,w,1,C.gold,"ARTWORK")
    b.label=label(b,value,6,6,w-12,17,12,dark and C.light or C.ink);b.label:SetJustifyH("CENTER")
    b:SetScript("OnClick",action);hover(b)
    return b
end
local function selectButton(b,active)
    b.selected=active
    local c=active and C.rust or b.dark and {0.25,0.18,0.11} or {0.78,0.68,0.49}
    b.bg:SetColorTexture(c[1],c[2],c[3],active and 1 or 0.45)
    local text=active and C.light or b.dark and C.light or C.ink;b.label:SetTextColor(text[1],text[2],text[3],1)
end
local function barRow(parent,x,y,w,h,labelWidth)
    local b=CreateFrame("Button",nil,parent);b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);b:SetSize(w,h)
    b.name=label(b,"",0,1,labelWidth,h-2,12,C.ink);b.track=rect(b,labelWidth+8,6,w-labelWidth-98,8,C.track)
    b.fill=rect(b,labelWidth+8,6,1,8,C.teal,"ARTWORK");b.value=label(b,"",w-83,0,83,h-2,12,C.ink);b.value:SetJustifyH("RIGHT")
    b.place=label(b,"",0,15,labelWidth,12,10,C.muted);b.place:Hide()
    b.trackWidth=w-labelWidth-98;b.labelWidth=labelWidth;hover(b)
    b:SetScript("OnClick",function() if b.record and b.record.count>0 then T:OpenGroup(b.group,b.record) end end)
    return b
end
local function paintBar(b,row,total,color,group)
    b.record=row;b.group=group;shown(b,row~=nil)
    if not row then return end
    local detailed=group=="subzones"
    b.name:SetHeight(detailed and 14 or b:GetHeight()-2)
    S.Font(b.name,detailed and 11 or 12)
    fit(b.name,detailed and (row.subZone or L("Подзона не записана")) or row.label,b.labelWidth,detailed and 11 or 12)
    fit(b.place,row.zone or L("Локация неизвестна"),b.labelWidth,10);shown(b.place,detailed)
    b.value:SetText(whole(row.count).." / "..pct(row.percent));local ratio=total>0 and math.min(1,row.count/total) or 0
    b.fill:SetWidth(math.max(1,b.trackWidth*ratio));shown(b.fill,ratio>0);color=color or C.teal;b.fill:SetColorTexture(color[1],color[2],color[3],1)
    b.tipTitle=row.label
    b.tipBody=((group=="zones" or group=="subzones") and (whole(row.count)..L(" сохранённых встреч / ")..whole(row.players)..L(" уникальных имён.")) or (whole(row.count)..L(" уникальных имён / ")..pct(row.percent)..L(" выборки.")))
        ..(row.count>0 and L("\nНажми, чтобы посмотреть имена.") or L("\nВ этой группе нет записанных имён."))
    if detailed then b.tipBody=b.tipBody..L("\nТвоя подзона при начале встречи; точное положение другого игрока неизвестно.") end
    b:SetAlpha(row.count>0 and 1 or 0.60)
end
local function timeClick(b,kind)
    b:SetScript("OnClick",function()
        if b.record and b.inPeriod~=false and b.record.count>0 then T:OpenGroup(kind,b.record) end
    end)
end
local function dayChart(parent,x,y,w,h)
    local f=frame(parent,x,y,w,h);f.bars={};f.plotHeight=h-46;f.chartWidth=w
    f.maxLabel=label(f,"",0,0,36,15,10,C.muted);rect(f,37,8,w-37,1,{0.56,0.45,0.28,0.18},"ARTWORK");rect(f,37,f.plotHeight,w-37,1,{0.56,0.45,0.28,0.45},"ARTWORK")
    local step=(w-42)/14
    for i=1,14 do
        local b=CreateFrame("Button",nil,f);b:SetPoint("TOPLEFT",f,"TOPLEFT",40+(i-1)*step,0);b:SetSize(step-4,h)
        b.fill=rect(b,2,f.plotHeight-1,step-8,1,C.teal,"ARTWORK")
        b.value=label(b,"",0,0,step-4,14,10,C.muted);b.value:SetJustifyH("CENTER")
        b.day=label(b,"",0,f.plotHeight+9,step-4,18,10,C.muted);b.day:SetJustifyH("CENTER");hover(b);timeClick(b,"days");f.bars[i]=b
    end
    return f
end
local function paintDays(chart,days,period)
    local maximum=0;for _,d in ipairs(days or {}) do maximum=math.max(maximum,number(d.count)) end
    chart.maxLabel:SetText(whole(maximum))
    for i,b in ipairs(chart.bars) do
        local d=days and days[i];b.record=d;shown(b,d~=nil)
        b.inPeriod=d and d.inPeriod
        if b.inPeriod==nil then b.inPeriod=period~="today" and period~="7d" or (period=="today" and i==14) or (period=="7d" and i>7) end
        b:SetAlpha(b.inPeriod and 1 or 0.32)
        if d then
            local amount=number(d.count);local height=maximum>0 and amount/maximum*(chart.plotHeight-22) or 0
            b.fill:ClearAllPoints();b.fill:SetPoint("TOPLEFT",b,"TOPLEFT",2,-(chart.plotHeight-math.max(1,height)));b.fill:SetHeight(math.max(1,height));shown(b.fill,amount>0)
            b.value:ClearAllPoints();b.value:SetPoint("TOPLEFT",b,"TOPLEFT",0,-math.max(0,chart.plotHeight-height-17));b.value:SetText(not b.inPeriod and "-" or amount>0 and whole(amount) or "")
            b.day:SetText(d.label or "");b.tipTitle=d.key or d.label;b.tipBody=b.inPeriod and (whole(amount)..L(" сохранённых встреч\n")..whole(d.players)..L(" уникальных имён\nТолько записи выбранного периода.")) or L("Дата вне выбранного периода. Это не ноль наблюдений: данные этой даты здесь не учитываются.")
            if b.inPeriod and amount>0 then b.tipBody=b.tipBody..L("\nНажми, чтобы посмотреть имена.") end
        end
    end
end
function T:Scale()
    if not self.root then return end
    local w=number(S.Read(UIParent.GetWidth,UIParent));local h=number(S.Read(UIParent.GetHeight,UIParent))
    if w<=0 then w=1024 end;if h<=0 then h=768 end
    self.root:SetScale(math.max(0.1,math.min(1,(w-24)/self.WIDTH,(h-24)/self.HEIGHT)))
end
function T:Build()
    if self.root then return end
    local root=CreateFrame("Frame",addonName.."Statistics",UIParent,"BackdropTemplate");self.root=root;root:Hide()
    root:SetSize(self.WIDTH,self.HEIGHT);root:SetPoint("CENTER",UIParent,"CENTER",0,0);root:SetFrameStrata("DIALOG")
    root:SetClampedToScreen(true);root:EnableMouse(true);root:SetMovable(true);root.primaryPanel=true;root.panelWidth=self.WIDTH;root.panelHeight=self.HEIGHT
    root:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=2});root:SetBackdropColor(unpack(C.leather));root:SetBackdropBorderColor(unpack(C.gold))
    if S.Panels then S.Panels.windows=S.Panels.windows or {};S.Panels.windows[#S.Panels.windows+1]=root end
    if type(UISpecialFrames)=="table" then table.insert(UISpecialFrames,addonName.."Statistics") end
    root:SetScript("OnShow",function() if S.Panels and S.Panels.ActivatePrimaryWindow then S.Panels:ActivatePrimaryWindow(root) end end)
    root:SetScript("OnHide",function() T:HideTooltip();T.bookOrigin=nil;T.group=nil;if T.drawer then T.drawer:Hide() end;root:StopMovingOrSizing() end)
    local grip=frame(root,0,0,690,61);grip:EnableMouse(true);grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart",function() root:StartMoving() end);grip:SetScript("OnDragStop",function() root:StopMovingOrSizing() end)
    rect(root,8,8,924,1,{0.53,0.39,0.20,0.65},"ARTWORK");rect(root,16,64,908,578,C.paper,"BORDER")
    label(root,"GANKMARK",34,17,210,24,19,C.light);label(root,L("АТЛАС ВСТРЕЧ"),252,23,250,18,12,C.gold)
    self.back=button(root,L("К журналу"),752,18,112,function()
        if not S.Book then return end
        if S.Book.ResumeOrigin then S.Book:ResumeOrigin(T.bookOrigin)
        elseif S.Book.Toggle then S.Book:Toggle() else S.Book:Open(nil,false) end
    end,true)
    self.close=button(root,"x",880,18,34,function() T:Hide() end,true)
    self.tabs={};self.periodButtons={};self.pages={};self.cards={}
    for i,p in ipairs(pages) do local key=p[1];self.tabs[key]=button(root,L(p[2]),34+(i-1)*222,78,208,function() T:SelectPage(key) end) end
    label(root,L("ПЕРИОД"),34,124,75,16,10,C.muted)
    for i,p in ipairs(periods) do local key=p[1];self.periodButtons[key]=button(root,L(p[2]),106+(i-1)*114,114,104,function() T:SetPeriod(key) end) end
    self.periodNote=label(root,"",584,120,318,24,11,C.muted);self.periodNote:SetJustifyH("RIGHT")
    local cardNames={L("УНИКАЛЬНЫЕ ИМЕНА"),L("СОХРАНЁННЫЕ ВСТРЕЧИ"),L("СНОВА ЗА ПЕРИОД"),L("ЛОКАЦИИ")}
    for i,name in ipairs(cardNames) do
        local f=card(root,34+(i-1)*222,156,208,77);self.cards[i]=f
        rect(f,0,0,3,77,i==3 and C.rust or C.gold,"ARTWORK");label(f,name,13,10,184,15,10,C.muted)
        f.value=label(f,"0",13,29,112,31,27,C.ink);f.detail=label(f,"",13,61,182,14,10,C.muted);hover(f)
    end
    for _,p in ipairs(pages) do self.pages[p[1]]=frame(root,34,252,872,337) end
    local p=self.pages.overview
    label(p,L("РИТМ ВСТРЕЧ"),0,0,520,23,15,C.ink);label(p,L("Нажми день, чтобы увидеть имена. Бледные даты вне периода."),0,29,540,17,11,C.muted)
    self.overviewDays=dayChart(p,0,55,548,176)
    label(p,L("ЗНАКОМЫЕ ИМЕНА"),580,0,288,23,15,C.ink);label(p,L("Повторные встречи / нажми имя"),580,29,288,17,11,C.muted)
    self.repeatRows={}
    for i=1,5 do
        local b=button(p,"",580,56+(i-1)*33,292,function() end);b.label:SetJustifyH("LEFT");b.label:SetWidth(228)
        b.count=label(b,"",238,6,46,17,12,C.rust);b.count:SetJustifyH("RIGHT")
        b:SetScript("OnClick",function() if b.person and S.Book then T:OpenDossier(b.person.name) end end);self.repeatRows[i]=b
    end
    self.repeatEmpty=label(p,L("Повторных встреч пока нет.\nЗдесь появятся знакомые имена."),580,66,284,80,13,C.muted,true)
    self.insights={}
    for i,title in ipairs({L("ЧАЩЕ ДРУГИХ"),L("МЕСТО ВСТРЕЧ"),L("СРЕДНИЙ УРОВЕНЬ")}) do
        local f=card(p,(i-1)*296,248,280,79);self.insights[i]=f;label(f,title,12,10,256,14,10,C.muted)
        f.value=label(f,"",12,29,256,24,17,C.ink);f.detail=label(f,"",12,57,256,15,10,C.muted);hover(f)
    end
    p=self.pages.population
    label(p,L("КЛАССЫ"),0,0,430,23,15,C.ink);label(p,L("Уникальные имена, а не число встреч"),0,28,430,17,11,C.muted)
    self.classRows={};for i=1,10 do self.classRows[i]=barRow(p,0,55+(i-1)*23,420,23,117) end
    label(p,L("УРОВНИ"),466,0,406,23,15,C.ink);label(p,L("Последний известный снимок за период"),466,28,406,17,11,C.muted)
    self.levelBars={};local step=44
    for i=1,9 do
        local b=CreateFrame("Button",nil,p);b:SetPoint("TOPLEFT",p,"TOPLEFT",466+(i-1)*step,-57);b:SetSize(40,222)
        b.fill=rect(b,3,160,34,1,C.gold,"ARTWORK");b.value=label(b,"",0,143,40,17,11,C.ink);b.value:SetJustifyH("CENTER")
        b.caption=label(b,"",0,184,40,28,10,C.muted,true);b.caption:SetJustifyH("CENTER");hover(b)
        b:SetScript("OnClick",function() if b.record and b.record.count>0 then T:OpenGroup("levels",b.record) end end);self.levelBars[i]=b
    end
    rect(p,466,230,396,1,{0.56,0.45,0.28,0.45},"ARTWORK")
    self.populationHint=label(p,L("Нажми класс или столбец уровня, чтобы увидеть имена."),0,286,872,16,11,C.ink)
    self.populationFoot=label(p,"",0,307,872,29,10,C.muted,true)
    p=self.pages.locations
    label(p,L("ГДЕ ПЕРЕСЕКАЛИСЬ ПУТИ"),0,0,305,23,15,C.ink)
    self.locationModes={}
    self.locationModes.zones=button(p,L("Зоны"),320,0,108,function() T:SetLocationMode("zones") end)
    self.locationModes.subzones=button(p,L("Подзоны"),440,0,110,function() T:SetLocationMode("subzones") end)
    label(p,L("Встречи / доля от всех встреч периода"),0,33,558,17,11,C.muted)
    self.zoneRows={};for i=1,8 do self.zoneRows[i]=barRow(p,0,56+(i-1)*29,550,28,226) end
    self.zonePrev=button(p,"<",0,301,32,function() T.zonePage=math.max(1,T.zonePage-1);T:Render() end)
    self.zoneNext=button(p,">",518,301,32,function() T.zonePage=T.zonePage+1;T:Render() end)
    self.zonePager=label(p,"",42,307,468,18,11,C.muted);self.zonePager:SetJustifyH("CENTER")
    local z=card(p,582,0,290,330);label(z,L("САМОЕ ЧАСТОЕ МЕСТО"),16,18,258,17,11,C.muted)
    self.zoneLead=label(z,"",16,49,258,60,21,C.ink,true);self.zoneLeadCount=label(z,"",16,122,258,37,25,C.rust)
    self.zoneLeadPeople=label(z,"",16,163,258,39,12,C.muted,true)
    rect(z,16,219,258,1,{0.56,0.45,0.28,0.30},"ARTWORK")
    label(z,L("Твоё место при начале встречи. Переходы не добавляют встреч. Старые записи без подзоны не дополняются."),16,237,258,75,12,C.muted,true)
    self.zoneLeadHint=z;hover(z)
    p=self.pages.activity
    label(p,L("КАЛЕНДАРЬ ВСТРЕЧ"),0,0,872,23,15,C.ink);self.activityCaption=label(p,"",0,29,872,18,11,C.muted)
    self.activityDays=dayChart(p,0,57,872,154)
    label(p,L("В КАКОЕ ВРЕМЯ ВСТРЕЧАЛИСЬ"),0,226,872,19,13,C.ink)
    self.hourCells={}
    for i=1,24 do
        local b=CreateFrame("Button",nil,p);b:SetPoint("TOPLEFT",p,"TOPLEFT",(i-1)*36,-260);b:SetSize(32,52)
        b.bg=rect(b,0,0,32,29,C.track);b.value=label(b,"",0,7,32,16,11,C.ink);b.value:SetJustifyH("CENTER")
        b.hour=label(b,string.format("%02d",i-1),0,35,32,15,10,C.muted);b.hour:SetJustifyH("CENTER");hover(b);timeClick(b,"hours");self.hourCells[i]=b
    end
    self.activityFoot=label(p,"",0,319,872,18,10,C.muted)
    self.empty=frame(root,34,252,872,337);rect(self.empty,0,0,872,337,C.light)
    rect(self.empty,410,40,52,2,C.gold,"ARTWORK");rect(self.empty,435,15,2,52,C.gold,"ARTWORK")
    self.emptyTitle=label(self.empty,"",80,108,712,36,23,C.ink);self.emptyTitle:SetJustifyH("CENTER")
    self.emptyText=label(self.empty,"",128,165,616,89,14,C.muted,true);self.emptyText:SetJustifyH("CENTER")
    self.emptyAll=button(self.empty,L("Показать весь архив"),326,270,220,function() T:SetPeriod("all") end)
    self.footer=label(root,"",34,603,828,17,11,C.muted);self.footerHelp=button(root,"?",878,596,28,function() end)
    self.footerHelp.tipTitle=L("Как читать статистику")

    self.storageNote=label(root,"",34,624,872,14,10,C.muted)
    self:BuildDrawer();self:Scale()
end
function T:BuildDrawer()
    local d=frame(self.root,34,252,872,337);self.drawer=d;d:Hide();d:EnableMouse(true)
    if d.SetFrameLevel and self.root.GetFrameLevel then d:SetFrameLevel(self.root:GetFrameLevel()+20) end
    rect(d,0,0,872,337,C.light);rect(d,0,0,872,3,C.gold,"ARTWORK")
    self.drawerBack=button(d,L("< К диаграммам"),18,13,132,function() T:CloseGroup() end)
    self.drawerTitle=label(d,"",166,17,642,26,19,C.ink);self.drawerInfo=label(d,"",18,49,790,34,12,C.muted,true)
    -- A long zone/subzone pair can exceed the title line. Keep the complete
    -- label available in a wrapped tooltip instead of relying on truncation.
    self.drawerTitleHover=frame(d,166,13,642,32);hover(self.drawerTitleHover)
    self.drawerClose=button(d,"x",824,13,30,function() T:CloseGroup() end)
    self.drawerRows={}
    for i=1,8 do
        local column=i>4 and 1 or 0;local row=(i-1)%4
        local b=button(d,"",18+column*426,94+row*43,410,function() end);b:SetHeight(37);b.bg:SetHeight(37);b.rule:SetHeight(1);b.rule:ClearAllPoints();b.rule:SetPoint("TOPLEFT",b,"TOPLEFT",0,-36)
        b.label:SetJustifyH("LEFT");b.label:SetWidth(350);b.meta=label(b,"",7,23,390,13,10,C.muted)
        label(b,">",386,6,16,17,12,C.muted)
        b:SetScript("OnClick",function() if b.personName and S.Book then T:OpenDossier(b.personName) end end);self.drawerRows[i]=b
    end
    self.drawerPrev=button(d,"<",18,296,32,function() T.drawerPage=math.max(1,T.drawerPage-1);T:RenderDrawer() end)
    self.drawerNext=button(d,">",822,296,32,function() T.drawerPage=T.drawerPage+1;T:RenderDrawer() end)
    self.drawerPager=label(d,"",62,303,748,17,11,C.muted);self.drawerPager:SetJustifyH("CENTER")
end
function T:SelectPage(page)
    if not self.pages or not self.pages[page] then return end
    self.page=page;self:CloseGroup();self:Render()
end
function T:SetPeriod(period)
    if not self.periodButtons or not self.periodButtons[period] then return end
    self.period=period;self.zonePage=1;self:CloseGroup();self.data=nil;self:Render()
end
function T:SetLocationMode(mode)
    if mode~="zones" and mode~="subzones" then return end
    self.locationMode=mode;self.zonePage=1;self:CloseGroup();self:Render()
end
function T:OpenGroup(kind,row)
    if not row or not row.names or #row.names==0 then return end
    self:HideTooltip();self.group={kind=kind,key=row.key};self.drawerPage=1;self:RenderDrawer()
end
function T:CloseGroup()
    self.group=nil;self:HideTooltip();if self.drawer then self.drawer:Hide() end
end
function T:RenderDrawer(path)
    if not self.group or not self.data then return end
    local row
    for _,item in ipairs(self.data[self.group.kind] or {}) do if item.key==self.group.key then row=item;break end end
    if not row or not row.names or #row.names==0 then self:CloseGroup();return end
    if path then
        for i,name in ipairs(row.names) do
            if name==path.name then self.drawerPage=math.ceil(i/8);break end
        end
    end
    local kind=self.group.kind
    local heading=row.label
    if kind=="days" then heading=row.key
    elseif kind=="hours" then heading=string.format("%02d:00–%02d:59",row.key,row.key) end
    fit(self.drawerTitle,heading,642,19)
    self.drawerInfo:SetText(whole(#row.names)..L(" уникальных имён / ")..(self.data.periodLabel or "")..L(". Нажми имя, чтобы открыть досье."))
    self.drawerTitleHover.tipTitle=(self.group.kind=="zones" or self.group.kind=="subzones") and L("Локации") or L("Статистика")
    self.drawerTitleHover.tipBody=heading.."\n"..whole(#row.names)..L(" уникальных имён / ")..(self.data.periodLabel or "")
    local pagesCount=math.max(1,math.ceil(#row.names/8));self.drawerPage=math.max(1,math.min(self.drawerPage,pagesCount))
    local byName={};for _,p in ipairs(self.data.people or {}) do byName[p.name]=p end
    for i,b in ipairs(self.drawerRows) do
        local name=row.names[(self.drawerPage-1)*8+i];b.personName=name;shown(b,name~=nil)
        if name then
            local p=byName[name] or {}
            local here=(kind=="zones" or kind=="subzones" or kind=="hours" or kind=="days") and row.encountersByName and row.encountersByName[name]
            local unit=kind=="hours" and L(" за этот час / ур. ") or kind=="days" and L(" за этот день / ур. ")
                or (here and L(" встреч здесь / ур. ") or L(" встреч за период / ур. "))
            fit(b.label,name,350,12);b.meta:SetText(whole(here or p.count)..unit..(p.level and whole(p.level) or L("неизвестен")))
            b.tipTitle=name;b.tipBody=L("Открыть досье. Уровень — последний известный за выбранный период; в досье сведения могут быть новее.")
        end
    end
    self.drawerPager:SetText(whole(self.drawerPage).." / "..whole(pagesCount));self.drawerPrev:SetAlpha(self.drawerPage>1 and 1 or 0.35);self.drawerNext:SetAlpha(self.drawerPage<pagesCount and 1 or 0.35);self.drawer:Show()
end
function T:Render(path)
    if not self.root or not S.Statistics then return end
    self.data=S.Statistics.Get(self.period);local data=self.data;local sum=data.summary;local cov=data.coverage
    for key,b in pairs(self.tabs) do selectButton(b,key==self.page) end
    for key,b in pairs(self.periodButtons) do selectButton(b,key==self.period) end
    for key,p in pairs(self.pages) do shown(p,key==self.page and sum.encounters>0) end
    self.periodNote:SetText(data.periodLabel or "")
    self.cards[1].value:SetText(whole(sum.players));self.cards[1].detail:SetText(L("Без повторного подсчёта имени"))
    self.cards[2].value:SetText(whole(sum.encounters));self.cards[2].detail:SetText(L("Только события встреч"))
    self.cards[3].value:SetText(pct(sum.repeatPercent));self.cards[3].detail:SetText(whole(sum.repeatPlayers)..L(" имён встречались повторно"))
    self.cards[4].value:SetText(whole(sum.zones));self.cards[4].detail:SetText(L("С известным названием"))
    self.cards[1].tipTitle=L("Уникальные имена");self.cards[1].tipBody=L("Каждое точное имя считается один раз в выбранном периоде. Данные берутся из событий встреч, а не из ручных заметок.")
    self.cards[2].tipTitle=L("Сохранённые встречи");self.cards[2].tipBody=L("Число сохранившихся событий встречи за период. Непрерывное наблюдение не создаёт событие на каждом обновлении.")
    self.cards[3].tipTitle=L("Повторно за период");self.cards[3].tipBody=whole(sum.repeatPlayers)..L(" из ")..whole(sum.players)..L(" имён встречались не менее двух раз.\n")..whole(sum.repeatEncounters)..L(" встреч сверх первой для каждого имени.")
    self.cards[4].tipTitle=L("Локации встреч");self.cards[4].tipBody=whole(cov.unknownZone)..L(" встреч без известной локации. Неизвестное не считается отдельной локацией.")
    shown(self.empty,sum.encounters==0)
    local missingClock=not data.clockAvailable and self.period~="all"
    local filteredEmpty=self.period~="all" and number(cov.archiveEvents)>0
    self.emptyTitle:SetText(missingClock and L("Календарное время недоступно") or filteredEmpty and L("За выбранный период встреч нет") or L("Здесь появится твоя история встреч"))
    self.emptyText:SetText(missingClock and L("Клиент не предоставил календарное время. Открой «Весь архив»: записи без даты доступны там.")
        or filteredEmpty and L("В выбранном периоде нет сохранённых встреч. Попробуй «Весь архив» или продолжи наблюдение в мире.")
        or number(cov.archiveEvents)>0 and L("В архиве пока нет событий встреч. Пометки и другие события в эту статистику не входят.")
        or L("Наблюдай игроков в мире. Здесь появятся классы, уровни, места и время встреч."))
    shown(self.emptyAll,sum.encounters==0 and (missingClock or filteredEmpty))
    self.footer:SetText(L("По сохранившимся записям. Архив: ")..whole(cov.archivePeople).."/"..(number(cov.maxPeople)>0 and whole(cov.maxPeople) or L("без ограничения"))..L(" имён, ")..whole(cov.archiveEvents).."/"..(number(cov.maxEvents)>0 and whole(cov.maxEvents) or L("без ограничения"))..L(" событий."))
    self.footerHelp.tipBody=L("Считаются только сохранившиеся события встреч. Непрерывное наблюдение одного игрока не создаёт новую встречу на каждом обновлении.\nКлассы и уровни: уникальные имена, последний известный снимок внутри выбранного периода. Неизвестное показано отдельно.\nЛокации: место записи новой встречи. Переходы внутри одной встречи не создают новый счётчик; это не рейтинг опасности. Время — по локальным часам клиента.").."\n"..L("Лимиты архива: ")
        ..(number(cov.maxPeople)>0 and whole(cov.maxPeople) or L("без ограничения"))..L(" имён, ")
        ..(number(cov.maxEvents)>0 and whole(cov.maxEvents) or L("без ограничения"))..L(" событий разных типов.").."\n"
        ..(number(cov.ttlDays)>0 and (L("Срок обычных наблюдений: ")..whole(cov.ttlDays)..L(" дней.")) or L("Без удаления по возрасту."))
        .."\n"..L("Хранение настраивается в меню. Увеличение лимита не восстанавливает удалённые записи.")
    self.storageNote:SetText(cov.rememberJournal==false and L("Сохранение наблюдений выключено: статистика текущего сеанса исчезнет после выхода.") or (cov.atCapacity and L("Архив достиг лимита: часть более ранних наблюдений могла быть вытеснена.") or L("Это твои сохранённые наблюдения, а не статистика всего сервера.")))
    if sum.encounters>0 then
        self:RenderOverview(data);self:RenderPopulation(data);self:RenderLocations(data,path);self:RenderActivity(data)
    else self:CloseGroup() end
    if self.group then self:RenderDrawer(path) end
    self.lastTick=S.Now()
end
function T:RenderOverview(data)
    paintDays(self.overviewDays,data.days,self.period)
    local repeated={};for _,p in ipairs(data.people or {}) do if p.count>1 then repeated[#repeated+1]=p end end
    shown(self.repeatEmpty,#repeated==0)
    for i,b in ipairs(self.repeatRows) do
        local p=repeated[i];b.person=p;shown(b,p~=nil)
        if p then fit(b.label,p.name,228,12);b.count:SetText(whole(p.count));b.tipTitle=p.name;b.tipBody=whole(p.count)..L(" сохранённых встреч за выбранный период.\nНажми, чтобы открыть досье.") end
    end
    local topClass,topZone
    for _,r in ipairs(data.classes or {}) do if r.key~="UNKNOWN" and r.count>0 and (not topClass or r.count>topClass.count) then topClass=r end end
    for _,r in ipairs(data.zones or {}) do if not r.unknown then topZone=r;break end end
    local a,b,c=self.insights[1],self.insights[2],self.insights[3]
    fit(a.value,topClass and topClass.label or L("Класс неизвестен"),256,17);a.detail:SetText(topClass and whole(topClass.count)..L(" имён / ")..pct(topClass.percent)..L(" выборки") or L("Пока нет данных о классах"))
    a.tipTitle=L("Чаще других среди известных классов");a.tipBody=L("По одному последнему известному снимку на имя внутри периода. Неизвестные классы входят в общий знаменатель.")
    fit(b.value,topZone and topZone.label or L("Место неизвестно"),256,17);b.detail:SetText(topZone and whole(topZone.count)..L(" встреч / ")..whole(topZone.players)..L(" имён") or L("Пока нет данных о локациях"))
    b.tipTitle=topZone and topZone.label or L("Локации");b.tipBody=L("Место с наибольшим числом сохранённых встреч за период. Это не оценка опасности.")
    c.value:SetText(data.summary.averageLevel and string.format("%.1f",data.summary.averageLevel) or L("Нет данных"));c.detail:SetText(whole(data.summary.knownLevels)..L(" имён с известным уровнем"))
    c.tipTitle=L("Средний известный уровень");c.tipBody=L("Одно значение на имя: последний известный уровень в событиях выбранного периода. Неизвестные уровни исключены из среднего.")
end
function T:RenderPopulation(data)
    for i,b in ipairs(self.classRows) do local r=data.classes[i];paintBar(b,r,data.summary.players,r and classColors[r.key],"classes") end
    local maximum=0;for _,r in ipairs(data.levels or {}) do maximum=math.max(maximum,r.count) end
    for i,b in ipairs(self.levelBars) do
        local r=data.levels[i];b.record=r;shown(b,r~=nil)
        if r then
            local height=maximum>0 and r.count/maximum*148 or 0;b.fill:ClearAllPoints();b.fill:SetPoint("TOPLEFT",b,"TOPLEFT",3,-(173-math.max(1,height)));b.fill:SetHeight(math.max(1,height));shown(b.fill,r.count>0)
            local color=r.key=="UNKNOWN" and C.track or C.gold;b.fill:SetColorTexture(color[1],color[2],color[3],1)
            b.value:ClearAllPoints();b.value:SetPoint("TOPLEFT",b,"TOPLEFT",0,-(173-height-18));b.value:SetText(whole(r.count));b.caption:SetText(r.key=="UNKNOWN" and L("Нет\nданных") or r.label)
            b.tipTitle=r.label;b.tipBody=whole(r.count)..L(" уникальных имён / ")..pct(r.percent)..L(" выборки.")
                ..(r.count>0 and L("\nНажми, чтобы посмотреть имена.") or L("\nВ этой группе нет записанных имён."))
        end
    end
    self.populationFoot:SetText(L("Неизвестный класс: ")..whole(data.coverage.unknownClass)..L(" имён / неизвестный уровень: ")..whole(data.coverage.unknownLevel)..L(". Доли включают неизвестное; среднее — только известные уровни."))
end
function T:RenderLocations(data,path)
    local mode=self.locationMode=="subzones" and "subzones" or "zones"
    local rows=data[mode] or {}
    if path and self.group and self.group.kind==mode then
        for i,row in ipairs(rows) do
            if row.key==self.group.key then self.zonePage=math.ceil(i/8);break end
        end
    end
    for key,b in pairs(self.locationModes) do selectButton(b,key==mode) end
    local pagesCount=math.max(1,math.ceil(#rows/8));self.zonePage=math.max(1,math.min(self.zonePage,pagesCount))
    for i,b in ipairs(self.zoneRows) do paintBar(b,rows[(self.zonePage-1)*8+i],data.summary.encounters,C.teal,mode) end
    self.zonePager:SetText(whole(self.zonePage).." / "..whole(pagesCount)..L(" — нажми локацию, чтобы увидеть имена"))
    self.zonePrev:SetAlpha(self.zonePage>1 and 1 or 0.35);self.zoneNext:SetAlpha(self.zonePage<pagesCount and 1 or 0.35)
    local top;for _,z in ipairs(rows) do if not z.unknown then top=z;break end end
    S.Font(self.zoneLead,mode=="subzones" and 16 or 21)
    self.zoneLead:SetText(top and top.label or (mode=="subzones" and L("Подзона не записана") or L("Локация неизвестна")))
    self.zoneLeadCount:SetText(top and whole(top.count)..L(" встреч") or L("Нет данных"))
    local missing=mode=="subzones" and data.coverage.unknownSubZone or data.coverage.unknownZone
    self.zoneLeadPeople:SetText(top and whole(top.players)..L(" уникальных имён\n")..pct(top.percent)..L(" всех встреч за период")
        or whole(missing)..(mode=="subzones" and L(" встреч без записанной подзоны") or L(" встреч без записанной локации")))
    self.zoneLeadHint.tipTitle=top and top.label or L("Место не записано")
    self.zoneLeadHint.tipBody=L("Одно имя может встречаться в нескольких локациях. Поэтому сумму уникальных имён по локациям нельзя считать общим числом игроков.")
        ..L("\nЭто твоё место при начале встречи, а не точное положение другого игрока. Частота не означает опасность.")
end
function T:RenderActivity(data)
    paintDays(self.activityDays,data.days,self.period)
    self.activityCaption:SetText(data.clockAvailable and (L("14 календарных дней / Дней со встречами за период: ")..whole(data.summary.activeDays)..L(". Бледные даты — вне периода.")) or L("Календарное время недоступно. Записи без даты не распределяются по дням и часам."))
    local maximum=0;for _,h in ipairs(data.hours or {}) do maximum=math.max(maximum,h.count) end
    for i,b in ipairs(self.hourCells) do
        local h=data.hours and data.hours[i];b.record=h;local count=h and h.count or 0;local ratio=maximum>0 and count/maximum or 0
        b.bg:SetColorTexture(0.79-ratio*0.61,0.71-ratio*0.31,0.56-ratio*0.16,1);b.value:SetText(count>0 and whole(count) or "-")
        local c=ratio>0.55 and C.light or C.ink;b.value:SetTextColor(c[1],c[2],c[3],1)
        b.tipTitle=string.format("%02d:00–%02d:59",i-1,i-1);b.tipBody=whole(count)..L(" сохранённых встреч за выбранный период.\nЛокальное время клиента; это не оценка онлайна.")
        if count>0 then b.tipBody=b.tipBody..L("\nНажми, чтобы посмотреть имена.") end
    end
    self.activityFoot:SetText(L("Нажми день или час, чтобы увидеть имена. Без даты: ")..whole(data.summary.undated)..L("; они не входят в графики времени. Часы клиента."))
end
function T:OpenDossier(name)
    self:HideTooltip()
    S.Book:Open(name,false,{
        key="stats",book=self.bookOrigin,period=self.period,page=self.page,name=name,
        locationMode=self.locationMode,zonePage=self.zonePage,drawerPage=self.drawerPage,
        group=self.group and {kind=self.group.kind,key=self.group.key},
    })
end
function T:Open(page,path)
    self:Build();self:CloseGroup()
    if path then
        self.bookOrigin=path.book;self.period=path.period;self.page=path.page
        self.locationMode=path.locationMode;self.zonePage=path.zonePage
        self.group=path.group;self.drawerPage=path.drawerPage
    else
        if not self.root:IsShown() then self.bookOrigin=S.Book and S.Book.CaptureOrigin and S.Book:CaptureOrigin() end
        if page and self.pages[page] then self.page=page end
    end
    self.back.label:SetText(self.bookOrigin and self.bookOrigin.mode=="dossier" and L("К досье") or L("К журналу"))
    self:Scale();self:Render(path);self.root:Show()
end
function T:Hide() if self.root then self.root:Hide() end end
function T:Tick()
    if not self.root or not self.root:IsShown() or not S.Statistics or self.hovered or S.Now()-(self.lastTick or 0)<1 then return end
    self.lastTick=S.Now();local data=S.Statistics.Get(self.period);if data~=self.data then self:Render() end
end
