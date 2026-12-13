-- Two consecutive inside readings must follow a confirmed outside reading.
-- No extra probes. A first sighting, a missing sample or a new identity
-- cannot tell us whether the distance has changed.
local _,S=...
local P={tracks={}}
S.Perimeter=P

function P:Reset()
    self.tracks={}
    self.radius=nil
    self.lastScan=nil
end

local function sample(r,radius,now)
    if not S.Features.IsFresh(r,now)
        or S.Public(r.rangeConflict) or not S.ValidName(r.name)
        or S.Text(r.id)~="name:"..r.name then return end
    local lo=S.Number(r.rangeLo)
    if not lo or lo<0 then return end
    if S.Public(r.rangeExact)==true then return lo>radius and "out" or "in" end
    local hi=S.Public(r.rangeHi)
    -- Estimated bands are (lo, hi], including (lo, infinity).
    if hi~=math.huge and (not S.Number(hi) or hi<=lo) then return end
    if lo>=radius then return "out" end
    if hi<=radius then return "in" end
    return "uncertain"
end

function P:Scan(list)
    local radius=S.db.watchRadius
    if not list or not radius or radius<=0 or not S.db.enabled or S.db.profile=="silent"
        or S.Context:Muted() or S.Read(UnitIsDeadOrGhost,"player")==true then
        if self.lastScan then self:Reset() end
        return
    end
    local now=S.Now()
    if self.radius~=radius or not self.lastScan or now<self.lastScan or now-self.lastScan>1 then
        self:Reset()
    end
    self.radius,self.lastScan=radius,now
    local crossings
    for _,r in ipairs(list) do
        -- Avoid unit and clock queries for the common case of an ordinary player.
        local name=S.Text(r.name)
        local targeting=S.Public(r.targetsMe)==true
        if name and (targeting or S.Features.IsWatched(r) or S.Features.IsKnownKiller(r)) then
            local state=sample(r,radius,now)
            local track=self.tracks[name]
            local guid=S.Text(r.guid)
            -- A targeting escalation must be one continuous episode. Do
            -- not promote an earlier watch-only sample or bridge a loss
            -- of target, even when the opponent remains on the watch list.
            if track and (track.guid~=guid or track.targeting~=targeting or now-track.outside>4) then
                self.tracks[name]=nil;track=nil
            end
            if state=="out" then
                track=track or {guid=guid,targeting=targeting}
                track.outside,track.inside,track.fresh=now,nil,true
                self.tracks[name]=track
            elseif track and state=="uncertain" and not targeting then
                track.inside,track.fresh=nil,true
            elseif track and state=="in" then
                track.fresh=true
                if not track.inside then track.inside=now
                elseif now-track.inside>=0.08 then
                    -- Consume this edge even if delivery loses priority.
                    crossings=crossings or {}
                    crossings[#crossings+1]=r
                    self.tracks[name]=nil
                end
            end
        end
    end
    for name,track in pairs(self.tracks) do
        if not track.fresh then self.tracks[name]=nil else track.fresh=nil end
    end
    return crossings
end
