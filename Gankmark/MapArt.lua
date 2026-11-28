local _,S=...
-- Public map imagery only. This describes textures without creating frames,
-- changing the world map, reading unexplored areas or modifying saved events.
local A={BASE_TILE_LIMIT=64,OVERLAY_LIMIT=256,REGION_LIMIT=128}
S.MapArt=A
local function object(value) value=S.Public(value);return type(value)=="table" and value or nil end
local function field(value,key) value=object(value);return value and S.Public(rawget(value,key)) or nil end
local function integer(value,minimum,maximum)
    value=S.Number(value)
    return value and value>=minimum and value<=maximum and value==math.floor(value) and value or nil
end
local function call(fn,...)
    if type(fn)~="function" then return false end
    local ok,value=pcall(fn,...)
    return ok,ok and S.Public(value) or nil
end
local function fileSize(pixels)
    local size=16
    while size<pixels do size=size*2 end
    return size
end
local function booleanField(raw,key)
    local value=rawget(raw,key)
    local public=S.Public(value)
    -- Missing optional fields are compatible with older clients. A present
    -- secret or malformed flag must not silently become a visible default.
    if public==nil then return nil,type(value)=="nil" end
    return public,type(public)=="boolean"
end
local function overlayRegion(raw,art)
    raw=object(raw)
    if not raw then return nil,"invalid" end
    -- Mouse-over-only overlays need their own hit testing; a static history
    -- view must not turn those optional labels into permanent map details.
    local hover,hoverKnown=booleanField(raw,"isShownByMouseOver")
    local onTop,topKnown=booleanField(raw,"isDrawOnTopLayer")
    if not hoverKnown or not topKnown then return nil,"invalid" end
    if hover then return {},"hover" end
    local width=integer(field(raw,"textureWidth"),1,65536)
    local height=integer(field(raw,"textureHeight"),1,65536)
    local left=integer(field(raw,"offsetX"),-65536,65536)
    local top=integer(field(raw,"offsetY"),-65536,65536)
    local ids=object(field(raw,"fileDataIDs"))
    if not width or not height or not left or not top or not ids then return nil,"invalid" end
    local cols,rows=math.ceil(width/art.tileWidth),math.ceil(height/art.tileHeight)
    if cols*rows>A.OVERLAY_LIMIT then return nil,"limit" end
    local tiles={}
    local subLevel=onTop and 1 or 0
    for row=1,rows do for col=1,cols do
        local id=integer(field(ids,(row-1)*cols+col),1,2147483647)
        if not id then return nil,"invalid" end
        local pixelWidth=math.min(art.tileWidth,width-(col-1)*art.tileWidth)
        local pixelHeight=math.min(art.tileHeight,height-(row-1)*art.tileHeight)
        -- Final overlay files use power-of-two backing sizes, unlike full
        -- interior tiles. A 44px edge can live in a 64px file, not a 256px one.
        local backingWidth=col<cols and art.tileWidth or fileSize(pixelWidth)
        local backingHeight=row<rows and art.tileHeight or fileSize(pixelHeight)
        local x,y=left+(col-1)*art.tileWidth,top+(row-1)*art.tileHeight
        local x1,y1=math.max(0,x),math.max(0,y)
        local x2,y2=math.min(art.width,x+pixelWidth),math.min(art.height,y+pixelHeight)
        if x2>x1 and y2>y1 then
            tiles[#tiles+1]={id=id,x=x1/art.width,y=y1/art.height,w=(x2-x1)/art.width,h=(y2-y1)/art.height,
                u1=(x1-x)/backingWidth,v1=(y1-y)/backingHeight,u=(x2-x)/backingWidth,v=(y2-y)/backingHeight,
                subLevel=subLevel}
        end
    end end
    return tiles,#tiles==0 and "outside" or "ready"
end
local function addOverlays(art,mapID)
    local api=object(C_MapExplorationInfo)
    local getter=field(api,"GetExploredMapTextures")
    if type(getter)~="function" then art.overlayStatus="unsupported";return end
    local ok,raw=call(getter,mapID)
    if not ok then art.overlayStatus="unavailable";return end
    if raw==nil then art.overlayStatus="none";return end
    raw=object(raw)
    if not raw then art.overlayStatus="invalid";return end
    for i=1,A.REGION_LIMIT do
        local region=field(raw,i)
        if region~=nil then
            art.overlayRegions=art.overlayRegions+1
            local tiles,status=overlayRegion(region,art)
            if not tiles then
                art.overlaySkipped=art.overlaySkipped+1
                if status=="limit" then art.overlayTruncated=true end
            elseif #art.overlays+#tiles>A.OVERLAY_LIMIT then
                art.overlaySkipped=art.overlaySkipped+1;art.overlayTruncated=true
            else
                if status=="hover" then art.overlayHoverSkipped=art.overlayHoverSkipped+1 end
                for _,tile in ipairs(tiles) do art.overlays[#art.overlays+1]=tile end
            end
        end
    end
    if field(raw,A.REGION_LIMIT+1)~=nil then art.overlayTruncated=true end
    art.overlayCount=#art.overlays;art.baseOnly=art.overlayCount==0
    if art.overlaySkipped>0 or art.overlayTruncated then art.overlayStatus="partial"
    else art.overlayStatus=art.baseOnly and "none" or "ready" end
end
function A.Build(mapID)
    mapID=integer(mapID,1,2147483647)
    if not mapID then return nil,"no_coordinates" end
    local api=object(C_Map)
    local getLayers,getTextures=field(api,"GetMapArtLayers"),field(api,"GetMapArtLayerTextures")
    if type(getLayers)~="function" or type(getTextures)~="function" then return nil,"unsupported" end
    local ok,layers=call(getLayers,mapID)
    local layer=ok and object(field(layers,1))
    if not layer then return nil,"unavailable" end
    local width=integer(field(layer,"layerWidth"),1,65536)
    local height=integer(field(layer,"layerHeight"),1,65536)
    local tw=integer(field(layer,"tileWidth"),1,4096)
    local th=integer(field(layer,"tileHeight"),1,4096)
    if not width or not height or not tw or not th then return nil,"invalid_art" end
    local cols,rows=math.ceil(width/tw),math.ceil(height/th)
    if cols*rows>A.BASE_TILE_LIMIT then return nil,"invalid_art" end
    local textureOK,ids=call(getTextures,mapID,1);ids=object(ids)
    if not textureOK or not ids then return nil,"unavailable" end
    local art={width=width,height=height,tileWidth=tw,tileHeight=th,tiles={},overlays={},baseOnly=true,
        overlayStatus="none",overlayCount=0,overlayRegions=0,overlaySkipped=0,overlayHoverSkipped=0,overlayTruncated=false}
    for row=1,rows do for col=1,cols do
        local id=integer(field(ids,(row-1)*cols+col),1,2147483647)
        if not id then return nil,"invalid_art" end
        local x,y=(col-1)*tw,(row-1)*th
        local w,h=math.min(tw,width-x),math.min(th,height-y)
        art.tiles[#art.tiles+1]={id=id,x=x/width,y=y/height,w=w/width,h=h/height,u=w/tw,v=h/th}
    end end
    addOverlays(art,mapID)
    return art,"ready"
end
