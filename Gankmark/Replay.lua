-- Session-only history. The recorder consumes the roster and accepted alerts,
-- never a unit token, combat log or saved archive. A sample is an observation,
-- not evidence that the unit stayed visible until the next sample.
local _,S=...
local R={}
S.Replay=R
local WINDOW, RATE, ROWS, ALERTS=30, 2, 12, 180

local function object(v)
    v=S.Public(v)
    if type(v)=="table" then return v end
end
local function guid(v)
    v=S.Text(v)
    if v and #v<=128 and v:match("^Player%-%w[%w%-]*$") then return v end
end

-- Slots are replaced, never edited. An open replay can keep its own list of
-- frame references while the live buffer wraps, with no copying on the tick.
local function ring(size)
    return {size=size,head=1,count=0}
end
local function push(q,item)
    local slot=(q.head+q.count-1)%q.size+1
    if q.count==q.size then
        q.evicted=q[slot].at
        q.head=slot%q.size+1
    else q.count=q.count+1 end
    q[slot]=item
end
local function prune(q,now)
    while q.count>0 and q[q.head].at<now-WINDOW do
        q[q.head]=nil
        q.head=q.head%q.size+1
        q.count=q.count-1
    end
end
local function read(q,at)
    local out={}
    for i=0,q.count-1 do
        local item=q[(q.head+i-1)%q.size+1]
        if item.at>=at-WINDOW and item.at<=at then out[#out+1]=item end
    end
    return out
end

function R:Boundary()
    self.frames=ring(WINDOW*RATE+1)
    self.alerts=ring(ALERTS)
    self.bucket,self.frozen=nil,nil
    -- A verified recap may arrive after resurrection. Only the matching
    -- frozen death can be annotated, never observations in the new life.
end
function R:Clear()
    self:Boundary()
    self.death,self.pending,self.owner,self.last,self.remember=nil,nil,nil,nil,nil
    self.clip=nil
end
R:Clear()

local function clock(self)
    if not S.db or not S.db.enabled then
        if self.owner then self:Clear() end
        return
    end
    local now=S.Number(S.Read(GetTime))
    local owner=guid(S.Read(UnitGUID,"player"))
    local remember=S.db.rememberDeaths==true
    if not owner or not now or now<0 then
        if self.owner then self:Clear() end
        return
    end
    if self.owner and (owner~=self.owner or now<self.last or self.remember~=remember) then
        self:Clear()
    end
    self.owner,self.last,self.remember=owner,now,remember
    return now
end
local function sample(self,at)
    return {at=at,owner=self.owner,frames=read(self.frames,at),alerts=read(self.alerts,at),
        alertsTruncated=(self.alerts.evicted or -math.huge)>=at-WINDOW,dead=false}
end
function R:Snapshot()
    return sample(self,clock(self) or 0)
end

-- One deliberate, session-only bookmark can outlive the rolling buffer.
-- Never replace a useful clip with an empty window or open UI during play.
function R:Bookmark()
    local d=self:Snapshot()
    if not d.owner then return false,"off" end
    local populated=#d.alerts>0
    if not populated then
        for _,frame in ipairs(d.frames) do
            if #frame.rows>0 then populated=true;break end
        end
    end
    if not populated then return false,"empty" end
    d.wall=S.Memory and S.Memory.WallNow() or S.Number(S.Read(GetServerTime))
    self.clip=d
    return true
end

local function distance(r)
    if not S.Public(r.rangeConflict) then
        local lo=S.Number(r.rangeLo)
        if lo and lo>=0 then
            if S.Public(r.rangeExact)==true then return lo,lo end
            local hi=S.Public(r.rangeHi)
            if (hi==math.huge or S.Number(hi)) and hi>lo then return hi,lo end
        end
    end
    return math.huge,math.huge
end
local function ahead(rank,hi,lo,name,other)
    if rank~=other.rank then return rank>other.rank end
    if hi~=other.hi then return hi<other.hi end
    if lo~=other.lo then return lo<other.lo end
    return name<other.name
end
-- Model.Refresh has already reconciled aliases and rejected conflicting
-- identities. Keep a bounded, ordered shortlist even if the crowd is large.
local function collect(list,now,previous)
    local rows,truncated={},false
    -- Most names have no relation at all. Skip the more expensive evidence
    -- check only when its required source is absent. Never infer a kill here.
    local relations=S.db.warnKnownKillers and object(S.db.relations)
    local people=relations and object(relations.people)
    for _,raw in ipairs(list) do
        local r=object(raw)
        local name=r and S.Text(r.name)
        if name and S.ValidName(name) and S.Features.IsFresh(r,now) then
            local target=S.Public(r.targetsMe)==true
            local killer=people and object(people[name]) and S.Features.IsKnownKiller(r) or false
            local watched=S.Features.IsWatched(r)
            local rank=(target and 4 or 0)+(killer and 2 or 0)+(watched and 1 or 0)
            local hi,lo=distance(r)
            local pos=#rows+1
            if pos>ROWS then truncated=true end
            while pos>1 and ahead(rank,hi,lo,name,rows[pos-1]) do pos=pos-1 end
            if pos<=ROWS then
                local entry=rows[ROWS] or {}
                for i=math.min(ROWS,#rows+1),pos+1,-1 do rows[i]=rows[i-1] end
                entry.rank,entry.hi,entry.lo,entry.r=rank,hi,lo,r
                entry.name,entry.targetsMe,entry.killer,entry.watched=name,target,killer,watched
                rows[pos]=entry
            end
        end
    end
    for i,row in ipairs(rows) do
        local r=row.r
        row.rank,row.hi,row.lo,row.r=nil,nil,nil,nil
        row.guid=guid(r.guid)
        local class=S.Text(r.class)
        if class and #class<=16 and class:match("^[A-Z]+$") then row.class=class end
        row.range=S.Features.AlertRangeText(r,now)
        -- Share equal immutable rows across adjacent frames. Never carry a
        -- field, even the GUID, forward when this sample did not supply it.
        local old=previous and previous.rows[i]
        if old and row.name==old.name and row.guid==old.guid and row.class==old.class
            and row.range==old.range and row.targetsMe==old.targetsMe and row.watched==old.watched
            and row.killer==old.killer then rows[i]=old end
    end
    return {at=now,rows=rows,truncated=truncated}
end
function R:Scan(list)
    local now=clock(self)
    if not now or self.frozen or (S.SocialCapture and S.SocialCapture.dead) then return end
    local bucket=math.floor(now*RATE)
    if bucket==self.bucket then return end
    prune(self.frames,now)
    prune(self.alerts,now)
    list=object(list)
    if not list then return end -- A failed scan is a gap, not an empty field.
    local q=self.frames
    local previous=q[(q.head+q.count-2)%q.size+1]
    push(q,collect(list,now,previous))
    self.bucket=bucket
end

-- Called only after real delivery. A marker can fall between roster samples
-- and never stands in for a range reading or proof of continued visibility.
local kinds={new=true,["return"]=true,target=true,near=true,closing=true,stealth=true,watch=true}
function R:OnAlert(context,category)
    context=object(context)
    if not context or S.Public(context.demo) or category=="friendly" or S.Text(context.kind)=="friendly" then return end
    local now=clock(self)
    if not now or self.frozen or (S.SocialCapture and S.SocialCapture.dead) then return end
    if S.db.profile=="silent" then return end
    local seen={}
    local function add(c,kind)
        local name=S.Text(c.name)
        if not S.ValidName(name) or seen[name] or S.Public(c.demo) or S.Text(c.kind)=="friendly" or not kinds[kind] then return end
        seen[name]=true
        push(self.alerts,{at=now,name=name,guid=guid(c.leadGUID),kind=kind})
    end
    add(context,S.Text(context.kind) or S.Text(category))
    local others=object(context.others)
    if others then
        for i=1,5 do
            local other=object(others[i])
            local c=other and object(other.context)
            if c and S.Text(c.name)==S.Text(other.name) then add(c,S.Text(c.kind) or S.Text(other.kind)) end
        end
    end
end

local function matches(d,e)
    return e and S.Text(e.id)==d.id and S.Number(e.at)==d.wall and guid(e.victimGUID)==d.victimGUID
end
function R:OnOutcome(code,death)
    if code=="off" then
        -- With death memory already off, a later PLAYER_DEAD cannot erase
        -- a player's deliberate bookmark from this life.
        if self.remember==false and S.db and S.db.enabled then self:Boundary() else self:Clear() end
        return
    end
    local now=clock(self)
    if not now or not self.remember or code=="waiting" then return end
    death=object(death)
    if code=="pending" then
        if self.death and matches(self.death,death) then return end
        local start=death and S.Number(death.started)
        if not start or start<0 or start>now or guid(death.victimGUID)~=self.owner
            or not S.Text(death.id) or not S.Number(death.at) then return end
        local d=sample(self,start)
        d.dead,d.id,d.victimGUID,d.wall,d.code=true,death.id,self.owner,death.at,code
        d.zone,d.subZone=S.LocationParts(death.zone,death.subZone)
        self.death,self.pending=d,true
        self:Boundary()
        self.frozen=true
    elseif self.pending and (not death or matches(self.death,death)) then
        self.death.code=code
        if not death or code=="environment" or code=="non_player"
            or (S.Number(death.tries) or 0)>=S.SocialCapture.MAX_TRIES then self.pending=nil end
    end
end
function R:OnConfirmed(evidence)
    if not clock(self) or not self.pending then return end
    local d,e=self.death,object(evidence)
    if not matches(d,e) or S.Text(e.source)~="death_recap" or not S.ValidName(e.name) then return end
    local source=guid(e.sourceGUID)
    if not source or source==d.victimGUID then return end
    d.name,d.guid,d.code=e.name,source,"recorded"
    self.pending=nil
end
