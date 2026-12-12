-- Personal ledger, opt-in reading only. A character's aggregate survives a
-- full detail archive. Never reconstruct individual deaths from that total.
local addonName,S=...
local L=S.L or function(text) return text end
local V={};S.Rivals=V
local WIDTH,PEOPLE,DEATHS=788,5,4
local sources={death_recap="Подтверждённый отчёт о смерти",party_kill="Событие убийства с точной жертвой"}

if S.RegisterLocale then S.RegisterLocale({
    ["СЧЁТЫ"]="RIVALS",
    ["ПРИ НОВОЙ ВСТРЕЧЕ"]="NEXT ENCOUNTER",
    ["Чтобы узнать этих игроков снова, включи предупреждения о прежних убийцах в разделе «Тревоги»."]="Turn on past killer warnings in Alerts to recognize these players again.",
    ["Gankmark может узнать этих игроков по имени, даже когда список свёрнут. Личная метка не нужна."]="Gankmark can recognize these players by name even with the list minimized. No manual tag needed.",
    ["В тихом режиме тревоги отключены. Записи остаются в журнале."]="Quiet mode mutes alerts. The journal keeps these records.",
    ["Кто убивал тебя в открытом мире"]="Who killed you in the open world",
    ["ПРОТИВНИКОВ"]="OPPONENTS",
    ["УБИВАЛИ ПОВТОРНО"]="REPEAT KILLERS",
    ["ВСЕГО СМЕРТЕЙ"]="TOTAL DEATHS",
    ["По числу смертей"]="Most deaths",
    ["Последняя смерть"]="Last death",
    ["ПОДРОБНЫЕ ЗАПИСИ"]="DEATH RECORDS",
    ["Сохранено %d из %d"]="%d of %d saved",
    ["Лимит записей меняется в настройках хранения."]="Change the record limit in Storage.",
    ["Сохранены счётчик и последняя смерть. Лимит подробных записей можно изменить в настройках хранения."]="The count and last death are saved. You can change the detail limit in Storage.",
    ["Пока никто не попал в этот список"]="No confirmed killers yet",
    ["Когда игра подтвердит, кто убил тебя в открытом мире, здесь появятся имя, время и место. Простая встреча или выбор тебя целью сюда не попадут."]="When the game identifies your killer in the open world, their name, time and location will appear here. Sightings and targeting alone do not count.",
    ["Персонаж пока не определён"]="Character identity unavailable",
    ["Игре нужно сообщить, за кого ты играешь. Записи других персонажей остаются в их списках."]="Waiting for the game to identify your character. Other characters keep their own records.",
    ["Твоё место при смерти. Время местное."]="Your location at death. Times are local.",
}) end

local function object(value)
    value=S.Public(value)
    if type(value)=="table" then return value end
end
local function character()
    local guid=S.Text(S.Read(UnitGUID,"player"))
    return guid and #guid<=128 and guid:match("^Player%-%w[%w%-]*$") or nil
end
local function validTime(t,now)
    return t and t==math.floor(t) and t>=946684800 and t<=4102444800 and (not now or t<=now)
end
local function sortRows(rows,order)
    table.sort(rows,function(a,b)
        if order=="count" and a.count~=b.count then return a.count>b.count end
        if a.at~=b.at then return a.at>b.at end
        return a.name<b.name
    end)
end

-- Read the same sanitized, GUID-bound evidence as the alerts. The journal
-- remains readable in instances and while observation or warnings are off.
function V.Snapshot(order)
    local me=character()
    local now=S.Memory and S.Memory.WallNow and S.Memory.WallNow() or S.Number(S.Read(GetServerTime)) or S.Number(S.Read(time))
    local data={guid=me,now=now,rows={},total=0,repeated=0,highest=0}
    local relations=S.db and object(S.db.relations)
    local people=relations and object(relations.people)
    if not me or not people then return data end
    for name,p in pairs(people) do
        p=object(p)
        local victims=p and object(p.victims)
        local v=victims and object(victims[me])
        if v and S.ValidName(name) then
            local at,count,source=S.Number(v.lastAt),S.Number(v.count),S.Text(v.source)
            if validTime(at,now) and count and count>=1 and count<=100000000 and count==math.floor(count) and sources[source] then
                local zone,sub=S.LocationParts(v.lastZone,v.lastSubZone)
                local profile=S.Memory and S.Memory.Get and object(S.Memory.Get(name))
                if not profile or S.Text(profile.name)~=name then profile=p end
                data.rows[#data.rows+1]={name=name,count=count,at=at,zone=zone,subZone=sub,source=source,
                    class=S.Text(profile.class),className=S.Text(S.CleanText(profile.className,48))}
                data.total=data.total+count
                data.highest=math.max(data.highest,count)
                if count>1 then data.repeated=data.repeated+1 end
            end
        end
    end
    sortRows(data.rows,order)
    return data
end
function V.Details(data,item)
    local rows={}
    if not item or not data.guid or data.guid~=character() then return rows end
    for _,d in ipairs(S.Relations.Deaths(item.name)) do
        if d.victimGUID==data.guid and sources[d.source] and validTime(d.at,data.now) and d.at<=item.at then
            rows[#rows+1]=d
        end
    end
    return rows -- Relations maintains reverse chronology, including same-second ties.
end

local ink={0.19,0.14,0.09};local muted={0.33,0.25,0.17};local rust={0.47,0.17,0.10}
local gold={0.69,0.51,0.27};local leather={0.16,0.12,0.08};local bronze={0.27,0.19,0.12}
local paper={0.94,0.89,0.77};local shade={0.86,0.78,0.62};local ivory={1,0.94,0.80}
local teal={0.12,0.35,0.34}
local function show(f,value) if value then f:Show() else f:Hide() end end
local function rect(f,x,y,w,h,c,layer)
    local t=f:CreateTexture(nil,layer or "BACKGROUND")
    t:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y);t:SetSize(w,h);t:SetColorTexture(unpack(c))
    return t
end
local function block(f,x,y,w,h,kind)
    local b=CreateFrame(kind or "Frame",nil,f)
    b:SetSize(w,h);b:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
    return b
end
local function label(f,x,y,w,size,c,text,align,height)
    local t=f:CreateFontString(nil,"OVERLAY");S.Font(t,size)
    t:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y);t:SetSize(w,height or size+5)
    t:SetTextColor(unpack(c));t:SetWordWrap(height~=nil);t:SetJustifyH(align or "LEFT")
    t:SetJustifyV("TOP");t:SetText(text or "")
    return t
end
-- Preserve complete identities and locations in tooltips. Shorten only the
-- line on the sheet, cutting at glyph boundaries and using the frame font.
local function fit(widget,value,size)
    local limit=widget:GetWidth()-2
    local measure=V.measure
    S.Font(measure,size)
    local function width(s)
        measure:SetText(s)
        local w=S.Number(S.Read(measure.GetStringWidth,measure))
        if w and w>0 then return w end
        local _,length=s:gsub("[^\128-\191]","")
        local _,wide=s:gsub("[A-Z]","")
        return (length*0.62+wide*0.38)*size
    end
    if width(value)<=limit then widget:SetText(value);return end
    local glyphs={}
    for c in value:gmatch("[^\128-\191][\128-\191]*") do glyphs[#glyphs+1]=c end
    local lo,hi=0,#glyphs
    while lo<hi do
        local mid=math.ceil((lo+hi)/2)
        if width(table.concat(glyphs,"",1,mid).."...")<=limit then lo=mid else hi=mid-1 end
    end
    widget:SetText(table.concat(glyphs,"",1,lo).."...")
end
local function button(f,x,y,w,text,action)
    local b=block(f,x,y,w,27,"Button")
    b.fill=rect(b,0,0,w,27,bronze);rect(b,0,26,w,1,gold,"ARTWORK")
    b.caption=label(b,3,6,w-6,12,ivory,text,"CENTER")
    function b:Paint(hover)
        self.fill:SetColorTexture(unpack(hover and teal or self.selected and rust or bronze))
    end
    b:SetScript("OnEnter",function(self) self:Paint(true) end)
    b:SetScript("OnLeave",function(self) self:Paint(false) end)
    b:SetScript("OnHide",function(self) self:Paint(false) end)
    b:SetScript("OnClick",action)
    return b
end
local function clock(at,format)
    return S.Text(S.Read(date,format or "%d.%m.%Y  %H:%M",at)) or L("дата недоступна")
end
local function place(item)
    return S.LocationText(item.zone,item.subZone) or L("место не записано")
end
local function summary(item)
    local n=item.count
    local few=n%10>=2 and n%10<=4 and (n%100<12 or n%100>14)
    local history=n==1 and L("Убивал тебя 1 раз") or string.format(L(few and "Убивал тебя %d раза" or "Убивал тебя %d раз"),n)
    return S.ClassName(item.class,item.className).."  /  "..history
end
local function leave(f)
    if GameTooltip and S.Read(GameTooltip.GetOwner,GameTooltip)==f then GameTooltip:Hide() end
    if V.hover==f then V.hover=nil end
    if f.fill then f.fill:SetColorTexture(unpack(f.selected and ivory or paper)) end
end
local function hover(f)
    f:EnableMouse(true)
    f:SetScript("OnEnter",function(self)
        local d=self.record
        if not d then return end
        V.hover=self
        if self.fill then self.fill:SetColorTexture(unpack(ivory)) end
        if not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(d.name or clock(d.at,"%d.%m.%Y  %H:%M:%S"),1,0.86,0.54)
        if d.name then
            GameTooltip:AddLine(summary(d),1,0.94,0.83,true)
            GameTooltip:AddLine(L("Последняя смерть").."  /  "..clock(d.at,"%d.%m.%Y  %H:%M:%S"),1,0.89,0.75,true)
        end
        GameTooltip:AddLine(place(d),1,0.92,0.78,true)
        if d.spell then GameTooltip:AddLine(d.spell,1,0.77,0.53,true) end
        GameTooltip:AddLine(L(sources[d.source]),0.79,0.91,0.85,true)
        GameTooltip:AddLine(L("Твоё место при смерти. Время местное."),0.84,0.79,0.67,true)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave",leave);f:SetScript("OnHide",leave)
end
local function pager(f,x,w,action)
    local p=block(f,x,0,w,27)
    p.prev=button(p,0,0,33,"<",function() action(-1) end)
    p.page=label(p,35,6,w-70,12,muted,"","CENTER")
    p.next=button(p,w-33,0,33,">",function() action(1) end)
    function p:Update(page,pages)
        show(self,pages>1);show(self.prev,page>1);show(self.next,page<pages)
        self.page:SetText(page.." / "..pages)
    end
    return p
end
local function wheel(f,action)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function(_,delta) action(delta>0 and -1 or 1) end)
end
local function classBadge(f,x,y,w)
    rect(f,x,y,w,w,bronze,"BORDER")
    f.icon=rect(f,x+1,y+1,w-2,w-2,leather,"ARTWORK")
    f.classFallback=label(f,x,y+math.floor((w-16)/2),w,13,ivory,"?","CENTER")
end
local function refreshBadge(f,item)
    if S.UI and S.UI.ClassIcon then S.UI:ClassIcon(f,item.class,true) end
end
local function turnList(delta) V:Turn(delta,false) end
local function turnDetails(delta) V:Turn(delta,true) end
function V:Build()
    if self.frame then return end
    local id=addonName.."Rivals"
    local f=CreateFrame("Frame",id,UIParent,"BackdropTemplate");self.frame=f;f:Hide()
    local white="Interface\\Buttons\\WHITE8X8"
    f:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=2})
    f:SetBackdropColor(unpack(leather));f:SetBackdropBorderColor(unpack(gold))
    f:SetSize(WIDTH,460);f:SetPoint("CENTER",UIParent,"CENTER",0,0);f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true);f:EnableMouse(true);f:SetMovable(true)
    f.primaryPanel=true;f.panelWidth=WIDTH;f.panelHeight=460
    S.Panels.windows=S.Panels.windows or {};table.insert(S.Panels.windows,f)
    if S.Panels.RegisterPrimaryWindow then S.Panels:RegisterPrimaryWindow(f) end
    if type(UISpecialFrames)=="table" then table.insert(UISpecialFrames,id) end
    f:SetScript("OnShow",function() S.Panels:ActivatePrimaryWindow(f) end)
    f:SetScript("OnHide",function()
        f:StopMovingOrSizing()
        if V.hover then leave(V.hover) end
        V.data,V.item,V.details,V.bookOrigin=nil,nil,nil,nil
        V.hero.record=nil
        for _,list in ipairs({V.people,V.lines}) do for _,row in ipairs(list) do row.record=nil end end
    end)
    f:SetScript("OnUpdate",function()
        if not V.data or S.Now()<(V.checkAt or 0) then return end
        V.checkAt=S.Now()+0.5
        if V.data.guid~=character() or (V.revision~=S.Relations.revision and not V.hover) then
            if S.Runtime then S.Runtime.Call("rivals",V.Refresh,V,V:Path()) else V:Refresh(V:Path()) end
        end
    end)
    self.measure=f:CreateFontString(nil,"OVERLAY");self.measure:SetWordWrap(false);self.measure:Hide()
    local grip=block(f,0,0,608,52);grip:EnableMouse(true);grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart",function() f:StartMoving() end)
    grip:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
    rect(f,8,7,WIDTH-16,1,gold,"ARTWORK")
    label(f,28,18,144,18,ivory,"GANKMARK")
    label(f,175,21,108,14,{0.94,0.69,0.35},L("СЧЁТЫ"))
    self.character=label(f,289,22,307,12,paper,"","RIGHT")
    self.back=button(f,610,15,114,L("К журналу"),function() S.Book:ResumeOrigin(V.bookOrigin) end)
    self.close=button(f,738,15,32,"x",function() f:Hide() end)
    self.sheet=rect(f,12,54,WIDTH-24,394,paper,"BORDER")
    self.empty=block(f,12,54,WIDTH-24,186)
    label(self.empty,20,20,724,13,rust,L("Кто убивал тебя в открытом мире"),"CENTER")
    self.headline=label(self.empty,20,54,724,20,ink,"","CENTER")
    self.help=label(self.empty,109,91,546,13,muted,"","CENTER",62)
    self.status=label(self.empty,20,156,724,12,rust,"","CENTER")
    self.body=block(f,12,54,WIDTH-24,394)
    local b=self.body
    self.metrics={}
    for i,k in ipairs({"ПРОТИВНИКОВ","УБИВАЛИ ПОВТОРНО","ВСЕГО СМЕРТЕЙ"}) do
        local x=16+(i-1)*247
        if i>1 then rect(b,x-10,9,1,31,gold) end
        label(b,x,16,146,11,muted,L(k))
        self.metrics[i]=label(b,x+148,10,75,21,i==3 and rust or teal,"","RIGHT")
    end
    rect(b,16,46,732,1,gold)
    self.left=block(b,0,47,291,341);wheel(self.left,turnList)
    self.leftPaper=rect(self.left,0,0,291,341,shade)
    self.recent=button(self.left,14,12,129,L("Последняя смерть"),function() V:Sort("recent") end)
    self.byCount=button(self.left,148,12,129,L("По числу смертей"),function() V:Sort("count") end)
    S.Font(self.recent.caption,11);S.Font(self.byCount.caption,11)
    self.people={}
    for i=1,PEOPLE do
        local r=block(self.left,14,49+(i-1)*49,263,45,"Button");self.people[i]=r
        r.fill=rect(r,0,0,263,45,paper)
        r.accent=rect(r,0,0,3,45,rust,"BORDER")
        r.meter=rect(r,49,42,1,2,teal,"ARTWORK")
        classBadge(r,9,7,30)
        r.title=label(r,49,5,163,13,ink)
        r.value=label(r,213,5,42,13,rust,"","RIGHT")
        r.classText=label(r,49,24,116,11,muted)
        r.when=label(r,171,24,83,11,muted,"","RIGHT")
        hover(r)
        r:SetScript("OnClick",function(row)
            if row.record and row.record~=V.item then V:Select(row.record) end
        end)
    end
    self.tip=block(self.left,16,155,259,78)
    rect(self.tip,0,0,259,1,gold)
    label(self.tip,0,10,259,11,rust,L("ПРИ НОВОЙ ВСТРЕЧЕ"))
    self.tipBody=label(self.tip,0,29,259,12,muted,"","LEFT",49)
    self.right=block(b,291,47,473,341);wheel(self.right,turnDetails)
    local right=self.right
    local h=block(right,16,12,441,94);self.hero=h;hover(h)
    rect(h,0,0,441,94,leather)
    rect(h,0,0,3,94,gold,"ARTWORK")
    classBadge(h,13,10,39)
    h.title=label(h,62,9,240,17,ivory)
    h.info=label(h,62,36,364,12,{0.95,0.78,0.52})
    rect(h,14,55,411,1,bronze,"ARTWORK")
    label(h,14,60,139,10,{0.95,0.78,0.52},L("Последняя смерть"))
    h.stamp=label(h,14,75,139,11,ivory)
    h.place=label(h,158,65,269,12,ivory)
    self.dossier=button(h,308,7,121,L("Открыть досье"),function() V:OpenDossier() end)
    label(right,16,118,213,11,muted,L("ПОДРОБНЫЕ ЗАПИСИ"))
    self.coverage=label(right,230,118,227,11,rust,"","RIGHT")
    self.noDetails=label(right,24,149,422,12,muted,"","LEFT",52)
    self.lines={}
    for i=1,DEATHS do
        local r=block(right,16,139+(i-1)*40,441,39);self.lines[i]=r;hover(r)
        rect(r,110,0,1,39,gold);rect(r,107,14,7,7,rust,"ARTWORK")
        r.day=label(r,0,2,96,12,ink)
        r.time=label(r,0,19,96,11,muted)
        r.place=label(r,124,2,315,12,ink)
        r.spell=label(r,124,19,315,11,teal)
    end
    self.footer=block(b,0,310,764,28)
    self.listPager=pager(self.footer,14,263,turnList)
    self.detailPager=pager(self.footer,593,155,turnDetails)
    self.hint=label(self.footer,307,7,434,11,muted)
end

local function pages(n,size) return math.max(1,math.ceil(n/size)) end
local function clamp(i,n) return math.max(1,math.min(math.floor(S.Number(i) or 1),n)) end
function V:Size()
    local data=self.data
    if not data then return end
    local depth=math.max(#data.rows==2 and 204 or 190,49+49*math.min(PEOPLE,#data.rows),139+40*math.min(DEATHS,data.highest))
    local bottom=47+depth+5
    local height=#data.rows>0 and bottom+39 or 186
    self.body:SetHeight(height);self.sheet:SetHeight(height)
    show(self.tip,#data.rows<=2)
    if #data.rows<=2 then
        self.tip:ClearAllPoints();self.tip:SetPoint("TOPLEFT",self.left,"TOPLEFT",16,39-depth)
        self.tipBody:SetText(not S.db.enabled and L("Наблюдение выключено") or S.db.profile=="silent" and L("В тихом режиме тревоги отключены. Записи остаются в журнале.")
            or S.db.warnKnownKillers and L("Gankmark может узнать этих игроков по имени, даже когда список свёрнут. Личная метка не нужна.")
            or L("Чтобы узнать этих игроков снова, включи предупреждения о прежних убийцах в разделе «Тревоги»."))
    end
    self.left:SetHeight(depth+44);self.leftPaper:SetHeight(depth+44);self.right:SetHeight(depth+44)
    self.footer:ClearAllPoints();self.footer:SetPoint("TOPLEFT",self.body,"TOPLEFT",0,-bottom)
    local f=self.frame;f.panelHeight=height+66;f:SetHeight(f.panelHeight)
    local w=S.Number(S.Read(UIParent.GetWidth,UIParent)) or 1024
    local h=S.Number(S.Read(UIParent.GetHeight,UIParent)) or 768
    f:SetScale(math.max(0.1,math.min(1,(w-24)/WIDTH,(h-24)/f.panelHeight)))
end
function V:PaintDetails()
    local list,item=self.details,self.item
    local pagesCount=pages(#list,DEATHS)
    self.detailPage=clamp(self.detailPage,pagesCount)
    for i,r in ipairs(self.lines) do
        local d=list[(self.detailPage-1)*DEATHS+i]
        r.record=d;show(r,d)
        if d then
            r.day:SetText(clock(d.at,"%d.%m.%Y"));r.time:SetText(clock(d.at,"%H:%M:%S"))
            fit(r.place,place(d),12);fit(r.spell,d.spell or L(sources[d.source]),11)
        end
    end
    self.coverage:SetText(string.format(L("Сохранено %d из %d"),#list,item.count))
    self.detailPager:Update(self.detailPage,pagesCount)
    show(self.noDetails,#list==0)
    if #list==0 then self.noDetails:SetText(L("Сохранены счётчик и последняя смерть. Лимит подробных записей можно изменить в настройках хранения.")) end
    self.hint:SetWidth(pagesCount>1 and 278 or 430)
    self.hint:SetText((#list<item.count and #list>0) and L("Лимит записей меняется в настройках хранения.") or L("Твоё место при смерти. Время местное."))
end
function V:Select(item,path)
    if self.hover then leave(self.hover) end
    self.item=item
    local data=self.data
    self.listPager:Update(self.page,pages(#data.rows,PEOPLE))
    for i,r in ipairs(self.people) do
        local entry=data.rows[(self.page-1)*PEOPLE+i]
        r.record=entry;show(r,entry)
        if entry then
            r.selected=entry==item
            r.fill:SetColorTexture(unpack(r.selected and ivory or paper))
            show(r.accent,r.selected)
            fit(r.title,entry.name,13);r.value:SetText(tostring(entry.count))
            fit(r.classText,S.ClassName(entry.class,entry.className),11)
            r.when:SetText(clock(entry.at,"%d.%m.%Y"))
            r.meter:SetWidth(math.max(1,205*entry.count/data.highest))
            refreshBadge(r,entry)
        end
    end
    local h=self.hero;h.record=item
    fit(h.title,item.name,17);refreshBadge(h,item)
    fit(h.info,summary(item),12)
    h.stamp:SetText(clock(item.at));fit(h.place,place(item),12)
    self.details=V.Details(data,item)
    self.detailPage=1
    if path and path.selected==item.name then
        self.detailPage=path.detailPage or 1
        if path.anchor then
            for index,d in ipairs(self.details) do
                if d.id==path.anchor then self.detailPage=math.ceil(index/DEATHS);break end
            end
        end
    end
    self:PaintDetails()
end
function V:Turn(delta,details)
    if not self.item then return end
    if self.hover then leave(self.hover) end
    if details then
        self.detailPage=self.detailPage+delta;self:PaintDetails()
    else
        local page=clamp(self.page+delta,pages(#self.data.rows,PEOPLE))
        if page~=self.page then self.page=page;self:Select(self.data.rows[(page-1)*PEOPLE+1]) end
    end
end
function V:Sort(order)
    if not self.item or self.sort==order then return end
    self.sort=order;self.page=1;sortRows(self.data.rows,order)
    self:PaintOrder();self:Select(self.data.rows[1])
end
function V:PaintOrder()
    self.recent.selected=self.sort=="recent";self.recent:Paint(false)
    self.byCount.selected=self.sort=="count";self.byCount:Paint(false)
end
function V:Path()
    local anchor=self.details and self.details[(self.detailPage-1)*DEATHS+1]
    return {key="rivals",book=self.bookOrigin,sort=self.sort,page=self.page,selected=self.item and self.item.name,
        detailPage=self.detailPage,anchor=anchor and anchor.id}
end
function V:OpenDossier()
    if not self.item then return end
    if self.data.guid~=character() then self:Refresh();return end
    if self.revision~=S.Relations.revision then
        local name=self.item.name
        self:Refresh(self:Path())
        if not self.item or self.item.name~=name then return end
    end
    S.Book:Open(self.item.name,nil,self:Path())
end
function V:Refresh(path)
    if self.hover then leave(self.hover) end
    path=path or {}
    self.sort=path.sort=="count" and "count" or "recent"
    local data=V.Snapshot(self.sort)
    self.data=data;self.revision=S.Relations.revision
    self:Size()
    local me=data.guid and S.FullName("player")
    fit(self.character,S.ValidName(me) and me or "",12)
    show(self.body,#data.rows>0);show(self.empty,#data.rows==0)
    if #data.rows==0 then
        self.item,self.details,self.hero.record=nil,nil,nil
        for _,list in ipairs({self.people,self.lines}) do for _,row in ipairs(list) do row.record=nil end end
        self.headline:SetText(data.guid and L("Пока никто не попал в этот список") or L("Персонаж пока не определён"))
        self.help:SetText(data.guid and L("Когда игра подтвердит, кто убил тебя в открытом мире, здесь появятся имя, время и место. Простая встреча или выбор тебя целью сюда не попадут.") or L("Игре нужно сообщить, за кого ты играешь. Записи других персонажей остаются в их списках."))
        self.status:SetText(not S.db.enabled and L("Наблюдение выключено") or S.db.rememberDeaths==false and L("Память о смертях выключена") or "")
        return
    end
    self.metrics[1]:SetText(tostring(#data.rows))
    self.metrics[2]:SetText(tostring(data.repeated))
    self.metrics[3]:SetText(tostring(data.total))
    self:PaintOrder()
    self.page=clamp(path.page,pages(#data.rows,PEOPLE))
    local selected
    for i,item in ipairs(data.rows) do
        if item.name==path.selected then self.page=math.ceil(i/PEOPLE);selected=item;break end
    end
    self:Select(selected or data.rows[(self.page-1)*PEOPLE+1],path)
end
function V:Open(path)
    self:Build()
    if path then self.bookOrigin=path.book
    elseif not self.frame:IsShown() then self.bookOrigin=S.Book and S.Book.CaptureOrigin and S.Book:CaptureOrigin() end
    self.back.caption:SetText(self.bookOrigin and self.bookOrigin.mode=="dossier" and L("К досье") or L("К журналу"))
    self:Refresh(path)
    self.frame:Show()
end
function V:Hide() if self.frame then self.frame:Hide() end end
