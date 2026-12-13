-- Compact, unprotected alert view. Only the dossier button can receive a
-- click while locked. Group labels never take the place of a player identity.
local _,S=...
local L=S.L or function(text) return text end
local Card={}
S.AlertCard=Card

local tones={
    target={1,0.42,0.33},killer={1,0.56,0.29},watch={1,0.71,0.29},
    stealth={0.82,0.71,1},friendly={0.46,0.89,0.78},ordinary={0.97,0.80,0.48}
}
local function tone(context,priority)
    if priority==5 or context and context.targetsMe then return tones.target end
    if context and context.kind=="stealth" then return tones.stealth end
    if context and context.knownKiller then return tones.killer end
    if context and context.watched then return tones.watch end
    if context and context.kind=="friendly" then return tones.friendly end
    return tones.ordinary
end
local function groupReason(item)
    if item.kind=="friendly" then return L("Знакомый союзник") end
    if item.kind=="closing" then return L("Ты в цели, дистанция сократилась") end
    if item.targetsMe or item.kind=="target" then return L("Выбрал тебя целью") end
    if item.kind=="near" then return L("Сократилась дистанция") end
    if item.knownKiller then return L("Убивал тебя") end
    if item.watched then return L("Чёрный список") end
    return item.kind=="return" and L("Повторная встреча") or L("Новый противник")
end
function Card.Group(context)
    local names,lines={},{}
    local others=S.Public(context.others)
    if type(others)=="table" then
        for i=1,5 do
            local item=S.Public(others[i])
            local info=type(item)=="table" and S.Public(item.context)
            if type(info)=="table" and S.ValidName(item.name) and S.Text(info.name)==item.name then
                names[#names+1]=item.name
                lines[#lines+1]=item.name.." / "..groupReason(info)
            end
        end
    end
    return names,lines
end
local function counted(n,one,few,many)
    if S.LocaleCode and S.LocaleCode()=="enUS" then return string.format(L(n==1 and one or few),n) end
    local units=n%10
    local teen=n%100>=11 and n%100<=14
    local format=not teen and units==1 and one or not teen and units>=2 and units<=4 and few or many
    return string.format(L(format),n)
end
local function details(context,detail)
    local text=S.CleanText(detail,420)
    local previous=context and S.Text(context.previousEncounterText)
    local summary,location
    if previous==text then previous=nil end
    local killer=context and S.Public(context.knownKiller)
    if type(killer)=="table" and S.Number(killer.count) and killer.count>0 then
        -- Only Features.KnownKillerContext supplies this evidence. Never
        -- substitute the previous sighting for the recorded death.
        local at=S.Number(killer.lastAt)
        local wall=S.Memory and S.Memory.WallNow and S.Memory.WallNow()
        local when
        if at and wall and at<=wall and wall-at>=2*86400 and wall-at<31*86400 then
            when=counted(math.floor((wall-at)/86400),"%d день назад","%d дня назад","%d дней назад")
        elseif at and S.Memory and S.Memory.Age then when=S.Memory.Age(at)
        elseif at then when=S.Text(S.Read(date,"%d.%m.%Y",at)) end
        local place=S.LocationText(killer.zone,killer.subZone)
        text=killer.count==1 and L("Убивал тебя 1 раз")
            or counted(killer.count,"Убивал тебя %d раз","Убивал тебя %d раза","Убивал тебя %d раз")
        if when then text=text.."  /  "..when end
        if place then
            summary,location=text,place
            text=text.."  /  "..place
        end
        previous=context.kind=="stealth" and detail or context.note and L("Твоя заметка: ")..context.note or nil
    end
    return text,S.CleanText(previous,420),summary,location
end
local function paintMeta(p,class,level,range,motion)
    local fields={}
    range=S.Text(range)
    if range and range:match("^%d+%-%d+$") then range=range..L(" ярд") end
    if range then fields[#fields+1]=range end
    local className=S.Text(class) and S.ClassName and S.ClassName(class)
    level=S.Number(level)
    if level and level>0 then
        className=className and (className.." "..level) or string.format(L("Уровень %d"),level)
    end
    if className then fields[#fields+1]=className end
    local description=table.concat(fields,"  /  ")
    local cue=range and (motion=="in" and L("БЛИЖЕ") or motion=="out" and L("ДАЛЬШЕ"))
    p.bannerMotion:SetText(cue or "")
    if motion=="in" then p.bannerMotion:SetTextColor(1,0.77,0.41)
    else p.bannerMotion:SetTextColor(0.54,0.86,0.80) end
    p.bannerMeta:SetWidth(cue and 180 or 245)
    p.bannerMeta:SetText(description)
    p.bannerName:ClearAllPoints()
    p.bannerName:SetPoint("TOPLEFT",p.banner,"TOPLEFT",70,description=="" and -29 or -23)
end
local function accent(p,title,color)
    local r,g,b=unpack(color)
    p.bannerRing:SetColorTexture(r*0.78,g*0.78,b*0.78,1)
    p.bannerStripe:SetColorTexture(r,g,b,1)
    p.bannerProgress:SetColorTexture(r,g,b,1)
    p.bannerTitle:SetText(title);p.bannerTitle:SetTextColor(r,g,b)
end

-- Group size is an immutable alert snapshot. This badge instead answers
-- how many distinct names still have you targeted right now. Never use
-- the number of people on the alert or change the pinned dossier action.
local function focusBadge(p,count)
    if p.focusCount==count then return end
    p.focusCount=count
    local multi=count and count>1
    p.bannerTitle:ClearAllPoints()
    p.bannerTitle:SetPoint("TOPLEFT",p.banner,"TOPLEFT",multi and 110 or 70,-7)
    p.bannerTitle:SetWidth(multi and 185 or 245)
    p.bannerCount:ClearAllPoints()
    p.bannerCount:SetPoint("TOPLEFT",p.banner,"TOPLEFT",multi and 301 or 322,-7)
    p.bannerCount:SetWidth(multi and 106 or 85)
    if multi then
        p.bannerFocus:SetText(tostring(count))
        p.bannerFocus:Show();p.bannerFocusFill:Show()
    else
        p.bannerFocus:Hide();p.bannerFocusFill:Hide()
    end
end
local function targetHeader(p,data,count)
    local multi=count>1
    local radius=data.closing and data.radius or nil
    if count==data.targetCount and radius==data.displayedRadius then return end
    data.targetCount,data.displayedRadius=count,radius
    focusBadge(p,count)
    -- Only the lead crossed the threshold. In a crowd keep the radius
    -- off the plural headline and highlight this player's specific range.
    p.bannerTitle:SetText(radius and not multi and string.format(L("ТЫ В ЦЕЛИ  /  ДО %d ЯРДОВ"),radius)
        or L("ЦЕЛЯТСЯ В ТЕБЯ"))
    p.bannerCount:SetText(multi and radius and L("СБЛИЖЕНИЕ") or "")
    if radius then p.bannerMeta:SetTextColor(1,0.82,0.45)
    else p.bannerMeta:SetTextColor(0.86,0.81,0.71) end
end

function Card.Build(p,b,label)
    local function rect(layer,x,y,w,h,r,g,blue)
        local t=b:CreateTexture(nil,layer)
        t:SetPoint("TOPLEFT",b,"TOPLEFT",x,-y);t:SetSize(w,h)
        t:SetColorTexture(r,g,blue,1)
        return t
    end
    local function line(x,y,size,width,r,g,blue)
        local t=label(b,"",x,-y,size,width)
        t:SetHeight(size+5);t:SetWordWrap(false);t:SetTextColor(r,g,blue)
        return t
    end
    p.bannerStripe=rect("BORDER",1,1,3,68,1,0.61,0.32)
    p.bannerRing=rect("BORDER",14,13,44,44,0.63,0.44,0.23)
    rect("ARTWORK",15,14,42,42,0.16,0.12,0.09)
    p.bannerIcon=b:CreateTexture(nil,"OVERLAY")
    p.bannerIcon:SetPoint("TOPLEFT",b,"TOPLEFT",16,-15);p.bannerIcon:SetSize(40,40)
    p.bannerFallback=line(15,22,20,42,1,0.8,0.46);p.bannerFallback:SetJustifyH("CENTER")
    p.bannerTitle=line(70,7,11,245,0.94,0.72,0.41)
    p.bannerFocusFill=rect("ARTWORK",70,3,33,19,0.73,0.18,0.12)
    p.bannerFocus=line(70,2,16,33,1,0.98,0.89);p.bannerFocus:SetJustifyH("CENTER")
    p.bannerFocusFill:Hide();p.bannerFocus:Hide()
    p.bannerName=line(70,23,16,245,1,0.96,0.86)
    p.bannerMeta=line(70,45,11,245,0.86,0.81,0.71)
    p.bannerMotion=line(254,45,11,61,1,0.77,0.41);p.bannerMotion:SetJustifyH("RIGHT")
    p.bannerCount=line(322,7,11,85,1,0.84,0.6);p.bannerCount:SetJustifyH("RIGHT")
    p.bannerRule=rect("BORDER",15,65,392,1,0.33,0.25,0.15)
    p.bannerDetail=line(15,72,12,393,0.98,0.91,0.77)
    p.bannerPrevious=line(15,91,11,393,0.86,0.80,0.68)
    p.bannerProgress=b:CreateTexture(nil,"ARTWORK")
    p.bannerProgress:SetPoint("BOTTOMLEFT",b,"BOTTOMLEFT",4,1)
    p.bannerProgress:SetSize(415,2)
end
function Card.Paint(p,heading,name,priority,detail,context)
    focusBadge(p,nil)
    p.bannerMeta:SetTextColor(0.86,0.81,0.71)
    local color=tone(context,priority)
    local r,g,b=unpack(color)
    local class=context and S.Text(context.classFile)
    local atlas=class and "classicon-"..class:lower()
    local info=atlas and C_Texture and S.Read(C_Texture.GetAtlasInfo,atlas)
    local ok,result=false,nil
    if type(info)=="table" and type(p.bannerIcon.SetAtlas)=="function" then
        ok,result=pcall(p.bannerIcon.SetAtlas,p.bannerIcon,atlas,false)
    end
    if ok and result~=false then
        p.bannerIcon:Show();p.bannerFallback:Hide()
    else
        p.bannerIcon:Hide();p.bannerFallback:Show()
        p.bannerFallback:SetText(priority>=4 and "!" or "G")
        p.bannerFallback:SetTextColor(r,g,b)
    end
    accent(p,heading,color);p.bannerProgress:SetWidth(415)
    p.bannerName:SetText(context and S.Text(context.name) or name)
    local extra=context and (S.Number(context.cohortCount) or 1)-1 or 0
    p.bannerCount:SetText(extra>0 and string.format(L("Ещё %d"),extra) or "")
    local data=p.bannerContext
    local count=context and S.Number(context.targetCount)
    if data and data.tracking and data.targeted and count then
        targetHeader(p,data,count)
    end
    local motion=context and S.Text(context.motion)
    if p.bannerContext then p.bannerContext.lastMotion=motion end
    paintMeta(p,class,context and context.level,context and context.rangeText,motion)
    local first,second,summary,location=details(context,detail)
    local groupNames=p.bannerContext and p.bannerContext.groupNames
    if extra>0 and second=="" and groupNames and groupNames[1] then
        second=L("Также замечены: ")..table.concat(groupNames,", ")
    end
    if first=="" then first,second=second,"" end
    if context and context.knownKiller then p.bannerDetail:SetTextColor(1,0.78,0.56)
    else p.bannerDetail:SetTextColor(0.98,0.91,0.77) end
    p.bannerDetail:SetText(first);p.bannerPrevious:SetText(second)
    -- Give a long death location its own line. Notes and group names remain
    -- available in the dossier tooltip even when the location takes precedence.
    if location and context.kind~="stealth" then
        local clipped=S.Read(p.bannerDetail.IsTruncated,p.bannerDetail)
        if clipped==true or (clipped==nil and S.NoteLength(first)>59) then
            second=location
            p.bannerDetail:SetText(summary);p.bannerPrevious:SetText(location)
        end
    end
    if first~="" then p.bannerRule:Show() else p.bannerRule:Hide() end
    local height=second~="" and 114 or first~="" and 96 or 70
    p.bannerStripe:SetHeight(height-2)
    p.banner:SetHeight(height)
end
-- Snapshot details and the selected dossier never change underneath the
-- cursor. Live fields lose their urgency as soon as the client stops
-- confirming the target/range, even before the six-second card times out.
function Card.UpdateLive(p,list)
    local data=p and p.bannerContext
    if not data or not data.tracking or p.bannerPreview or not p.banner:IsShown() then return end
    local r,now=nil,S.Now()
    for _,raw in ipairs(list or {}) do
        local item=S.Public(raw)
        if type(item)=="table" and S.Text(item.name)==data.name and S.Features.IsFresh(item,now) then
            local guid=S.Text(item.guid)
            if not data.leadGUID or data.leadGUID==guid then
                data.leadGUID=data.leadGUID or guid
                r=item;break
            end
        end
    end
    local range,motion
    if r then range,motion=S.Features.AlertRangeText(r,now) end
    local title
    if not r then title=L("НЕТ СВЕЖИХ ДАННЫХ")
    elseif S.Public(r.targetsMe)==true then
        -- A fresh target transition can arrive during an existing name's
        -- cooldown. Update only the live header, never replay the event.
        if not data.targeted or (p.bannerPriority or 0)<5 then
            data.targeted=true
            p.bannerPriority=5
            p.bannerFallback:SetText("!");p.bannerFallback:SetTextColor(unpack(tones.target))
            accent(p,L("ЦЕЛЯТСЯ В ТЕБЯ"),tones.target)
        end
        if data.closing then
            local ceiling=S.Number(S.Public(r.rangeExact)==true and r.rangeLo or r.rangeHi)
            if not range or not ceiling or not data.radius or data.radius~=S.db.watchRadius or ceiling>data.radius then
                -- Losing the distance does not cancel a public target.
                data.closing,data.radius=nil,nil
            end
        end
        targetHeader(p,data,S.Features.TargetCount(list,now))
    elseif data.targeted then title=L("РАНЕЕ ВЫБИРАЛ ТЕБЯ")
    elseif data.radius then
        local ceiling=S.Number(S.Public(r.rangeExact)==true and r.rangeLo or r.rangeHi)
        if not range or not ceiling or ceiling>data.radius then title=L("БЫЛ РЯДОМ") end
    end
    if title then
        -- A historical card must not hold back a new warning. Never restore
        -- its priority on a timer or pretend a later sighting was this event.
        p.bannerPriority=1
        if data.targetCount then
            focusBadge(p,nil);data.targetCount=nil
            p.bannerCount:SetText("")
            p.bannerMeta:SetTextColor(0.86,0.81,0.71)
        end
        p.bannerFallback:SetText("G");p.bannerFallback:SetTextColor(0.82,0.78,0.68)
        p.bannerTitle:SetText(title);p.bannerTitle:SetTextColor(0.82,0.78,0.68)
        p.bannerStripe:SetColorTexture(0.49,0.45,0.39,1)
        p.bannerRing:SetColorTexture(0.49,0.45,0.39,1)
        p.bannerProgress:SetColorTexture(0.68,0.62,0.52,1)
        data.tracking,data.closing,data.radius=nil,nil,nil
        range,motion=nil,nil
    end
    if range~=data.lastRange or motion~=data.lastMotion then
        data.lastRange,data.lastMotion=range,motion
        paintMeta(p,data.classFile,data.level,range,motion)
    end
end
function Card.Progress(p,now)
    local first,last=p.bannerStarted,p.bannerUntil
    if not first or not last or last<=first then return end
    local fraction=math.min(1,math.max(0,(last-now)/(last-first)))
    p.bannerProgress:SetWidth(math.max(1,415*fraction))
end
