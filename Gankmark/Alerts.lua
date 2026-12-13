local _, S = ...
local L=S.L or function(text) return text end
local A={recent={},recentCount=0};S.Alerts=A
local categories={"new","return","watch","target","stealth","friendly"}
local keys={new="soundNew",["return"]="soundReturn",watch="soundWatch",target="soundTarget",stealth="soundStealth",friendly="soundFriendly"}
local defaults={new="notice",["return"]="notice",watch="warning",target="alarm",stealth="alarm",friendly="notice"}
local choices={"off","notice","warning","alarm"}
local sounds={notice={"TELL_MESSAGE",3081},warning={"RAID_WARNING",8959},alarm={"READY_CHECK",8960}}
local soundLabels={off="Без звука",notice="Короткий",warning="Предупреждение",alarm="Тревожный"}
local categoryLabels={new="Новый противник",["return"]="Повторная встреча",watch="Метка или прежний убийца",target="Выбрал тебя целью",stealth="Замечена скрытность",friendly="Знакомый союзник"}
A.categories=categories

function A.NormalizeSettings(result,input)
    input=type(input)=="table" and input or {}
    for _,category in ipairs(categories) do
        local key=keys[category];local value=S.Text(input[key])
        result[key]=(value=="off" or sounds[value]) and value or defaults[category]
    end
    result.alertScale=math.max(0.6,math.min(1.6,S.Number(input.alertScale) or 1))
    result.alertX=math.max(-10000,math.min(10000,S.Number(input.alertX) or 0))
    result.alertY=math.max(-10000,math.min(10000,S.Number(input.alertY) or -140))
    result.alertLocked=input.alertLocked~=false
    local dock=S.Text(input.alertDock)
    if dock=="left" or dock=="right" or dock=="center" then result.alertDock=dock end
end
function A:Category(context,explicit,priority)
    if keys[explicit] then return explicit end
    context=type(context)=="table" and context or {}
    if context.kind=="closing" then return "closing" end
    if context.kind=="near" then return "near" end
    if context.kind=="friendly" then return "friendly" end
    if context.kind=="stealth" then return "stealth" end
    if context.kind=="target" or context.targetsMe then return "target" end
    if context.watched or context.knownKiller then return "watch" end
    if context.kind=="return" then return "return" end
    return (priority or 1)>=4 and "watch" or "new"
end
function A:CategoryLabel(category) return L(categoryLabels[category] or categoryLabels.new) end
function A:SoundChoice(category)
    -- A distinct delivery key permits a new distance fact during a
    -- sighting cooldown. The configured watch-list sound still applies.
    if category=="near" then category="watch" end
    if category=="closing" then category="target" end
    local value=S.db and S.db[keys[category] or keys.new]
    return (value=="off" or sounds[value]) and value or defaults[category] or "notice"
end
function A:SoundLabel(category) return L(soundLabels[self:SoundChoice(category)]) end
function A:CycleSound(category)
    if not keys[category] or not S.db then return end
    local current=self:SoundChoice(category)
    for i,value in ipairs(choices) do if value==current then S.db[keys[category]]=choices[i%#choices+1];return end end
end
function A:Play(category)
    if not S.db.sound then return false,"muted" end
    local choice=self:SoundChoice(category);local sound=sounds[choice]
    if not sound then return false,"off" end
    if type(PlaySound)~="function" then return false,"unavailable" end
    local id=SOUNDKIT and S.Number(SOUNDKIT[sound[1]]) or sound[2]
    local ok,played=pcall(PlaySound,id,S.db.soundChannel=="SFX" and "SFX" or "Master")
    return ok and played~=false,ok and played~=false and "played" or "unavailable"
end
function A:PreviewSound(category)
    if S.Context:Muted() then return false,"muted" end
    -- Explicit listening never consumes gameplay cooldowns or changes the banner.
    return self:Play(category)
end
function A:Prune(now)
    for key,item in pairs(self.recent) do
        if now<item.at or now-item.at>120 then self.recent[key]=nil;self.recentCount=self.recentCount-1 end
    end
end
-- Make space only for a newly accepted identity. An attempt while the cache
-- is full must not evict its own previous delivery before the duplicate check.
local function reserve(self)
    while self.recentCount>=256 do
        local oldest,at
        for key,item in pairs(self.recent) do if not at or item.at<at then oldest,at=key,item.at end end
        if not oldest then self.recentCount=0;break end
        self.recent[oldest]=nil;self.recentCount=self.recentCount-1
    end
end
-- Also used before adding secondary names to a card. Unlike delivery this
-- does not alter cooldowns, history, sounds or the visible warning.
function A:IsDuplicate(category,identity,priority,now,guid)
    if not identity then return false end
    local previous=self.recent[category..":"..identity]
    if not previous or (guid and previous.guid and guid~=previous.guid) then return false end
    local age=(now or S.Now())-previous.at
    return age>=0 and age<math.max(3,S.Number(S.db.soundGap) or 3) and (priority or 1)<=previous.priority
end
-- One audible episode spans a six-second card. A returning name may arrive
-- through another category while that card is still visible. Keep the visual
-- update and its history, but only replay audio for an escalation. A confirmed
-- stealth cast and a friendly reminder are independent of a sighting.
local episodeKeys={"new:","return:","watch:","near:","target:","closing:"}
local function sounded(self,identity,guid,priority,now)
    for _,prefix in ipairs(episodeKeys) do
        local event=self.recent[prefix..identity]
        local sound=event and event.sound
        if sound and now>=sound.at and now-sound.at<6
            and (not guid or not sound.guid or guid==sound.guid)
            and (priority<4 or priority<=sound.priority) then
            return true
        end
    end
    return false
end
function A:Deliver(force,heading,name,priority,detail,context,category)
    if not S.db or S.Context:Muted() then return false,"muted" end
    if S.db.profile=="silent" and not force then return false,"silent" end
    local now=S.Now();priority=math.max(1,math.min(5,S.Number(priority) or 1))
    context=S.Public(context);context=type(context)=="table" and context or nil
    category=self:Category(context,category,priority)
    local identity=context and (S.Text(context.name) or S.Text(context.id)) or S.Text(name) or "preview"
    local guid=context and S.Text(context.leadGUID)
    local key=category..":"..identity
    self:Prune(now)
    local previous=self.recent[key]
    local gap=math.max(1.5,S.Number(S.db.soundGap) or 3)
    -- Repeated notices from the same source cannot restart the banner/sound.
    -- A stronger fact about that identity is still a new warning.
    if not force and self:IsDuplicate(category,identity,priority,now,guid) then return false,"duplicate" end
    local panels=S.Panels
    local visible=panels and panels.banner and panels.banner:IsShown()
    if not force and visible and (panels.bannerUntil or 0)>now and priority<(panels.bannerPriority or 0) then
        return false,"priority"
    end
    if heading and S.db.banners and panels then
        local accepted=panels:Banner(heading,name,priority,detail,context)
        if accepted==false then return false,"priority" end
        panels.bannerPreview=nil
    end
    if force then
        -- Explicit listening does not reserve a real player's alert or
        -- change the cooldown of the next gameplay sound.
        self:Play(category)
        return true,"preview"
    end
    S.alertUntil=now+3
    if not previous then reserve(self);self.recentCount=self.recentCount+1 end
    local event={at=now,priority=priority,guid=guid,sound=previous and previous.sound}
    self.recent[key]=event
    local elapsed=not S.lastSound or now<S.lastSound or now-S.lastSound>=gap
    -- Crossing the threshold while targeted is a new fact, not a repeat
    -- targeting cue. Keep the global gap even for a rapid crossing. The
    -- detector enforces a separate 30s per-name gap for this transition.
    local closing=category=="closing"
    local escalation=not closing and priority>=4 and priority>(self.lastSoundPriority or 0)
    local grouped=category~="stealth" and category~="friendly" and context and S.ValidName(context.name)
    if (elapsed or escalation) and (closing or not grouped or not sounded(self,identity,guid,priority,now)) then
        local played=self:Play(category)
        if played then
            S.lastSound=now;self.lastSoundPriority=priority
            if grouped then event.sound={at=now,priority=priority,guid=guid} end
        end
    end
    if context and S.Replay then
        if S.Runtime then S.Runtime.Call("replay-alert",S.Replay.OnAlert,S.Replay,context,category)
        else S.Replay:OnAlert(context,category) end
    end
    if context and S.AlertHistory then
        -- Session history is optional. Its failure must not undo accepted
        -- delivery and let a later transition replay the sound.
        if S.Runtime then S.Runtime.Call("alert-history",S.AlertHistory.Record,S.AlertHistory,context,category)
        else S.AlertHistory:Record(context,category) end
    end
    return true,"delivered"
end

function A:BannerBounds(h)
    local width=S.Number(S.Read(UIParent.GetWidth,UIParent)) or 1200
    local height=S.Number(S.Read(UIParent.GetHeight,UIParent)) or 900
    local desired=math.max(0.6,math.min(1.6,S.Number(S.db.alertScale) or 1))
    h=S.Number(h) or 98
    local scale=math.max(0.1,math.min(desired,(width-16)/420,(height-16)/h))
    local x=S.Number(S.db.alertX) or 0;local y=S.Number(S.db.alertY) or -140
    local margin=math.max(0,(width-420*scale)/2-8)
    -- Docks follow viewport changes. A manual drag switches back to absolute offsets.
    if S.db.alertDock then
        x=S.db.alertDock=="left" and -margin or S.db.alertDock=="right" and margin or 0
        y=-64
    end
    x=math.max(-margin,math.min(margin,x))
    y=math.max(math.min(-8,-height+h*scale+8),math.min(-8,y))
    return width,height,scale,x,y
end
function A:LayoutBanner(frame)
    if not frame or not S.db or frame.alertDragging then return end
    local _,_,scale,x,y=self:BannerBounds(S.Read(frame.GetHeight,frame))
    frame:SetScale(scale);frame:ClearAllPoints();frame:SetPoint("TOP",UIParent,"TOP",x/scale,y/scale)
    frame:EnableMouse(S.db.alertLocked==false)
    frame.alertAppliedScale=scale
end
function A:SaveBannerPosition(frame)
    if not frame or not S.db then return false end
    local x=S.Number(S.Read(frame.GetCenter,frame));local top=S.Number(S.Read(frame.GetTop,frame))
    local parentX=S.Number(S.Read(UIParent.GetCenter,UIParent));local parentTop=S.Number(S.Read(UIParent.GetTop,UIParent))
    local scale=S.Number(S.Read(frame.GetEffectiveScale,frame));local parentScale=S.Number(S.Read(UIParent.GetEffectiveScale,UIParent))
    if not x or not top or not parentX or not parentTop or not scale or not parentScale or parentScale<=0 then return false end
    S.db.alertDock=nil
    S.db.alertX=x*scale/parentScale-parentX;S.db.alertY=top*scale/parentScale-parentTop
    return true
end
function A:SetScale(value)
    S.db.alertScale=math.max(0.6,math.min(1.6,S.Number(value) or 1))
    self:LayoutBanner(S.Panels.banner)
end
function A:Dock(side)
    if side~="left" and side~="center" and side~="right" then return end
    S.db.alertDock=side
    self:LayoutBanner(S.Panels.banner)
end
function A:ResetPlacement()
    S.db.alertDock=nil
    S.db.alertX,S.db.alertY,S.db.alertScale,S.db.alertLocked=0,-140,1,true
    self:LayoutBanner(S.Panels.banner)
end
function A:PreviewBanner()
    if S.Context:Muted() then return false,"muted" end
    local panels=S.Panels
    if panels.banner and panels.banner:IsShown() and not panels.bannerPreview and (panels.bannerUntil or 0)>S.Now() then return false,"priority" end
    if panels:Banner(L("ПРИМЕР ПРЕДУПРЕЖДЕНИЯ"),"Gankmark",1,L("Размер и положение сохраняются. Пример не записывается."))==false then return false,"priority" end
    panels.bannerPreview=true;panels.bannerUntil=S.Now()+30
    return true,"preview"
end
