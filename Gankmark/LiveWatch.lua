-- A current observation, separate from the six-second alert snapshot. This
-- unprotected, mouse-transparent view never retains records or emits alerts.
local _,S=...
local W={}
S.LiveWatch=W
local L=S.L or function(text) return text end
if S.RegisterLocale then S.RegisterLocale({
    ["СЕЙЧАС В ПОЛЕ ЗРЕНИЯ"]="IN SIGHT NOW",
    ["Целятся в тебя   %d"]="Targeting you   %d",
    ["Другие риски   %d"]="Other risks   %d",
    ["Целится в тебя"]="Targeting you",
    ["Шёпот Тени"]="Shade Whisper",["Медный Ворон"]="Copper Raven",
}) end

local width,header,line,limit=420,24,28,3
local targetInk={1,0.54,0.43}
local killerInk={1,0.69,0.40}
local watchInk={1,0.81,0.50}
local muted={0.75,0.69,0.60}
local cream={0.99,0.92,0.78}
local approach={1,0.77,0.41}
local recede={0.54,0.86,0.80}

-- Use only the model's public, compatible interval. Motion describes a
-- distance change, not the opponent's intent or direction on the map.
local function bounds(r)
    if S.Public(r.rangeConflict) then return end
    local lo=S.Number(r.rangeLo)
    if not lo or lo<0 then return end
    if S.Public(r.rangeExact)==true then return lo,lo,true end
    local hi=S.Public(r.rangeHi)
    if (hi==math.huge or S.Number(hi)) and hi>lo then return lo,hi,false end
end
local function candidate(r,risks,now)
    if not S.Features.IsFresh(r,now) then return end
    local target=S.Public(r.targetsMe)==true
    if not target and not risks then return end
    local name=S.Text(r.name)
    if not S.ValidName(name) then return end
    local watched=S.Features.IsWatched(r)
    local killer=S.db.warnKnownKillers==true and S.Features.IsKnownKiller(r)
    if not target and not watched and not killer then return end
    local lo,hi,exact=bounds(r)
    local class=S.Text(r.class)
    return {
        name=name,guid=S.Text(r.guid),class=class and #class<17 and class:match("^[A-Z]+$") and class or nil,
        target=target, killer=killer, watched=watched,
        rank=(target and 4 or 0)+(killer and 2 or 0)+(watched and 1 or 0),
        band=not hi and 4 or hi<=10 and 1 or hi<=40 and 2 or 3,
        order=S.Number(r.order) or math.huge,
        rangeLo=lo,rangeHi=hi,rangeExact=exact,
        motion=lo and (S.Number(r.motionUntil) or 0)>now and S.Text(r.motion) or nil,
    }
end
local function precedes(a,b)
    if a.rank~=b.rank then return a.rank>b.rank end
    -- Stable inside a range band, even if exact distances trade places.
    if a.band~=b.band then return a.band<b.band end
    if a.order~=b.order then return a.order<b.order end
    return a.name<b.name
end
local function selectRows(list,risks,now)
    local unique={}
    for _,raw in ipairs(list) do
        local item=candidate(S.Public(raw),risks,now)
        if item then
            local old=unique[item.name]
            if not old or precedes(item,old) then unique[item.name]=item end
        end
    end
    local rows,total,targets={},0,0
    for _,item in pairs(unique) do
        total=total+1
        if item.target then targets=targets+1 end
        for i=1,limit do
            if not rows[i] or precedes(item,rows[i]) then
                table.insert(rows,i,item)
                rows[limit+1]=nil
                break
            end
        end
    end
    return rows,total,targets
end

local function rect(parent,x,y,w,h,r,g,b,a)
    local tex=parent:CreateTexture(nil,"BACKGROUND")
    tex:SetSize(w,h);tex:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    tex:SetColorTexture(r,g,b,a or 1)
    return tex
end
local function text(parent,x,y,w,size,align)
    local label=parent:CreateFontString(nil,"OVERLAY")
    S.Font(label,size)
    label:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);label:SetSize(w,size+4)
    label:SetJustifyH(align or "LEFT");label:SetWordWrap(false)
    return label
end
local function label(widget,value,ink)
    widget:SetText(value);widget:SetTextColor(unpack(ink))
end
local function sheet(parent)
    local f=CreateFrame("Frame",nil,parent)
    f:Hide();f:EnableMouse(false);f:SetSize(width,80)
    f.summary=CreateFrame("Frame",nil,f)
    f.summary:SetSize(width,header);f.summary:SetPoint("TOPLEFT",f,"TOPLEFT",0,0)
    rect(f.summary,0,0,width,header,0.09,0.07,0.045,0.96)
    f.count=text(f.summary,12,3,155,13)
    f.other=text(f.summary,172,4,150,11)
    f.extra=text(f.summary,325,4,84,11,"RIGHT")
    f.rows={}
    for i=1,limit do
        local row=CreateFrame("Frame",nil,f)
        f.rows[i]=row
        row:SetSize(width,line)
        row.bg=rect(row,3,0,width-3,line-1,0.09,0.07,0.05,0.95)
        row.rail=rect(row,0,0,3,line-1,1,1,1)
        row.icon=row:CreateTexture(nil,"ARTWORK")
        row.icon:SetPoint("TOPLEFT",row,"TOPLEFT",9,-4);row.icon:SetSize(19,19)
        row.classFallback=text(row,7,6,23,10,"CENTER")
        row.classFallback:SetTextColor(unpack(cream))
        row.name=text(row,35,6,139,12)
        row.attached=text(row,11,6,163,11)
        row.reason=text(row,180,6,99,11)
        row.target=text(row,180,0,99,10)
        row.history=text(row,180,12,99,10)
        row.motion=text(row,282,7,54,10,"RIGHT")
        row.range=text(row,339,6,72,11,"RIGHT")
    end
    return f
end
local function drawIdentity(row,item,attached)
    local ink=item.target and targetInk or item.killer and killerInk or watchInk
    local history=item.killer and "Убивал тебя" or item.watched and "Чёрный список"
    row.rail:SetColorTexture(ink[1],ink[2],ink[3],1)
    row.bg:SetColorTexture(item.target and 0.17 or 0.09,0.065,0.05,0.95)
    if attached then
        row.icon:SetAlpha(0);row.classFallback:SetAlpha(0);row.name:Hide()
        label(row.attached,L("СЕЙЧАС В ПОЛЕ ЗРЕНИЯ"),cream);row.attached:Show()
    else
        row.attached:Hide()
        S.UI:ClassIcon(row,item.class,true)
        local r,g,b=S.ClassColor(item.class)
        row.name:SetText(item.name);row.name:SetTextColor(r*0.66+0.34,g*0.66+0.34,b*0.66+0.34);row.name:Show()
    end
    if item.target and history then
        row.reason:Hide();row.target:Show();row.history:Show()
        label(row.target,L("Целится в тебя"),targetInk)
        label(row.history,L(history),item.killer and killerInk or watchInk)
    else
        row.target:Hide();row.history:Hide();row.reason:Show()
        label(row.reason,L(item.target and "Целится в тебя" or history),ink)
    end
end
local function drawRow(row,item,attached,locale)
    -- Avoid font/atlas/texture writes at scan frequency. The display cache
    -- keeps only rendered labels and flags, never tokens or model records.
    local languageChanged=row.language~=locale
    if languageChanged or row.displayedName~=item.name or row.displayedClass~=item.class
        or row.targeting~=item.target or row.killed~=item.killer or row.watched~=item.watched or row.joined~=attached then
        drawIdentity(row,item,attached)
        row.displayedName,row.displayedClass=item.name,item.class
        row.targeting,row.killed,row.watched,row.joined=item.target,item.killer,item.watched,attached
    end
    local motion=item.motion
    if languageChanged or row.direction~=motion then
        label(row.motion,motion=="in" and L("БЛИЖЕ") or motion=="out" and L("ДАЛЬШЕ") or "",
            motion=="in" and approach or recede)
        row.direction=motion
    end
    local range=S.Range.Text(item)
    if item.rangeLo and item.rangeLo>0 and not item.rangeExact and item.rangeHi~=math.huge then
        range=range..L(" ярд")
    end
    if range~=row.distance then
        label(row.range,range,item.rangeLo and cream or muted)
        row.distance=range
    end
    row.language=locale
end
local function paint(f,items,total,targets,attached,shared)
    local offset=total>1 and not shared and header or 0
    local locale=S.LocaleCode and S.LocaleCode() or "ruRU"
    if offset>0 and (f.displayedCount~=total or f.targetCount~=targets or f.language~=locale or f.shared) then
        label(f.count,string.format(L("Целятся в тебя   %d"),targets),targets>0 and targetInk or muted)
        label(f.other,targets<total and string.format(L("Другие риски   %d"),total-targets) or "",watchInk)
        label(f.extra,total>#items and string.format(L("Ещё %d"),total-#items) or "",cream)
        f.summary:Show()
    elseif offset==0 and f.summary:IsShown() then f.summary:Hide() end
    f.displayedCount,f.targetCount,f.language,f.shared=total,targets,locale,shared
    for i,row in ipairs(f.rows) do
        local item=items[i]
        if item then
            local y=offset+(i-1)*line
            if row.offset~=y then
                row:ClearAllPoints();row:SetPoint("TOPLEFT",f,"TOPLEFT",0,-y);row.offset=y
            end
            drawRow(row,item,attached,locale)
            if not row:IsShown() then row:Show() end
        elseif row:IsShown() then row:Hide() end
    end
    local height=offset+#items*line
    if f.drawnHeight~=height then f:SetHeight(height);f.drawnHeight=height end
    return height
end
-- The independent settings illustration has no link to observation, alert
-- cooldowns or saved player data. Its labels follow the active locale.
function W:CreateExample(parent)
    return sheet(parent)
end
function W:PaintExample(frame,mode)
    if mode=="off" then frame:Hide();return end
    local risks=mode=="risks"
    paint(frame,{
        {name=L("Шёпот Тени"),class="ROGUE",target=true,rangeLo=5,rangeHi=10,motion="in"},
        {name=L("Медный Ворон"),class="MAGE",target=not risks,killer=risks,rangeLo=30,rangeHi=35},
    },2,risks and 1 or 2,false)
    frame:Show()
end

-- Keep the live strip at the banner anchor between alerts. When the card is
-- visible, use the space beneath it, flipping above at the bottom edge.
local function place(f,height,banner)
    local bh=banner and S.Number(S.Read(banner.GetHeight,banner))
    local _,screen,scale,x,y=S.Alerts:BannerBounds(bh or height)
    if bh then
        local below=screen+y-bh*scale-12
        local above=-y-12
        local flip=below<height*scale and above>below
        local usable=flip and above or below
        if usable<height*0.45 then return false end
        local bottom=y-bh*scale
        scale=math.min(scale,usable/height)
        y=flip and y+height*scale+4 or bottom-4
    end
    if f.appliedScale~=scale or f.appliedX~=x or f.appliedY~=y then
        f:SetScale(scale);f:ClearAllPoints();f:SetPoint("TOP",UIParent,"TOP",x/scale,y/scale)
        f.appliedScale,f.appliedX,f.appliedY=scale,x,y
    end
    return true
end
function W:Hide()
    if self.frame and self.frame:IsShown() then self.frame:Hide() end
end
function W:Update(list)
    local db=S.db
    list=S.Public(list)
    if type(list)~="table" or #list==0 or not db or not db.enabled or not db.banners
        or db.liveWatch=="off" or (db.profile~="all" and db.profile~="danger") or S.Context:Muted() then
        return self:Hide()
    end
    local panels=S.Panels
    local banner=panels and panels.banner
    if banner and not banner:IsShown() then banner=nil end
    if banner and banner.alertDragging then return self:Hide() end
    local items,total,targets=selectRows(list,db.liveWatch=="risks",S.Now())
    if total==0 or S.Read(UnitIsDeadOrGhost,"player")==true then return self:Hide() end
    local data=banner and not panels.bannerPreview and panels.bannerContext
    local item=items[1]
    local attached=total==1 and data and S.Text(data.name)==item.name
        and (not data.leadGUID or item.guid==data.leadGUID)
    -- The regular card already follows its own range and target status.
    -- Only add a live line when it contributes another fact or the card
    -- has become a snapshot. Hand back to the full row after it closes.
    if attached and data.tracking and data.targeted==item.target
        and (not item.motion or item.motion==data.lastMotion)
        and not (item.target and item.watched) then return self:Hide() end
    if not self.frame then
        self.frame=sheet(UIParent)
        self.frame:SetFrameStrata("HIGH")
    end
    -- If the card already counts every row, keep the names but skip
    -- the redundant header. Restore it as soon as the card goes away.
    local shared=data and data.tracking and data.targetCount==targets and targets>1
        and total==targets and total==#items
    local height=paint(self.frame,items,total,targets,attached,shared)
    if not place(self.frame,height,banner) then return self:Hide() end
    if not self.frame:IsShown() then self.frame:Show() end
end
