-- Public map-art layout contracts; this does not render a native client map.
local base=arg and arg[1] or "."
local checks=0
local function check(value,message) assert(value,message);checks=checks+1 end
local function near(a,b) return math.abs(a-b)<0.000001 end
local hidden=setmetatable({},{__index=function() error("hidden index") end})
issecretvalue=function(value) return rawequal(value,hidden) end
local S={};assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
assert(loadfile(base.."/MapArt.lua"))("Gankmark",S)
local A=S.MapArt
local layers,ids,overlays,requests
local function setup()
    layers={{layerWidth=1000,layerHeight=668,tileWidth=256,tileHeight=256}}
    ids={};for i=1,12 do ids[i]=100+i end
    overlays={};requests={}
    C_Map={GetMapArtLayers=function(id) requests[#requests+1]={"layers",id};return layers end,
        GetMapArtLayerTextures=function(id,layer) requests[#requests+1]={"base",id,layer};return ids end}
    C_MapExplorationInfo={GetExploredMapTextures=function(id) requests[#requests+1]={"explored",id};return overlays end}
end
local function region(w,h,x,y,first)
    local t={textureWidth=w,textureHeight=h,offsetX=x,offsetY=y,fileDataIDs={}}
    for i=1,math.ceil(w/256)*math.ceil(h/256) do t.fileDataIDs[i]=(first or 200)+i end
    return t
end
setup();overlays={region(300,280,20,30)}
local art,status=A.Build(1447)
check(status=="ready" and #art.tiles==12 and #art.overlays==4,"base and explored textures both project")
check(requests[1][2]==1447 and requests[2][2]==1447 and requests[2][3]==1 and requests[3][2]==1447,"all public calls use the requested saved map ID")
check(art.tiles[5].id==105 and near(art.tiles[5].x,0) and near(art.tiles[5].y,256/668),"base textures remain row-major")
check(near(art.tiles[4].u,232/256) and near(art.tiles[9].v,156/256),"base edge cropping preserves its existing layer contract")
local corner=art.overlays[4]
check(corner.id==204 and near(corner.x,276/1000) and near(corner.y,286/668),"explored final tile uses row-major ID and pixel offsets")
check(near(corner.u,44/64) and near(corner.v,24/32),"explored edge backing sizes use powers of two rather than full tile dimensions")
check(art.overlayStatus=="ready" and not art.baseOnly and art.overlayCount==4,"detailed-map diagnostic reports rendered overlay count")
setup();layers[1].tileWidth=512;layers[1].tileHeight=128
overlays={{textureWidth=600,textureHeight=150,offsetX=10,offsetY=20,fileDataIDs={301,302,303,304}}};art=A.Build(1)
check(#art.overlays==4 and art.overlays[4].id==304 and near(art.overlays[4].x,522/1000) and near(art.overlays[4].y,148/668),"asymmetric512x128 client tiles define overlay grid and row-major indexing")
check(near(art.overlays[4].u,88/128) and near(art.overlays[4].v,22/32),"asymmetric tile edges independently choose backing file dimensions")
setup();layers[1].layerWidth=900;layers[1].layerHeight=600;layers[1].tileWidth=300;layers[1].tileHeight=200
overlays={{textureWidth=300,textureHeight=200,offsetX=0,offsetY=0,fileDataIDs={301}}};art=A.Build(1)
check(#art.overlays==1 and near(art.overlays[1].u,300/512) and near(art.overlays[1].v,200/256),"nonpower-of-two final tiles use power-of-two backing even for exact multiples")
setup();overlays={region(256,256,0,0)};art=A.Build(1)
check(art.overlays[1].u==1 and art.overlays[1].v==1,"exact multiple dimensions retain full edge textures")
setup();overlays={region(1,3,0,0)};art=A.Build(1)
check(near(art.overlays[1].u,1/16) and near(art.overlays[1].v,3/16),"tiny edge files use minimum16 backing dimensions")
setup();overlays={region(100,100,-20,-30)};art=A.Build(1);local clipped=art.overlays[1]
check(clipped.x==0 and clipped.y==0 and near(clipped.w,80/1000) and near(clipped.h,70/668),"negative offsets crop geometry to the map")
check(near(clipped.u1,20/128) and near(clipped.v1,30/128) and near(clipped.u,100/128),"negative offsets crop UV origin without stretching")
setup();overlays={region(100,100,970,650)};art=A.Build(1);clipped=art.overlays[1]
check(near(clipped.w,30/1000) and near(clipped.h,18/668) and near(clipped.u,30/128) and near(clipped.v,18/128),"right and bottom overflow clip geometry and UV together")
setup();overlays={region(100,100,1100,900)};art=A.Build(1)
check(#art.overlays==0 and art.baseOnly and art.overlayStatus=="none","off-map region does not create out-of-window textures")
setup();overlays={region(100,100,0,0),region(100,100,0,0)}
overlays[1].isShownByMouseOver=true;overlays[2].isDrawOnTopLayer=true;art=A.Build(1)
check(#art.overlays==1 and art.overlays[1].subLevel==1 and art.overlayHoverSkipped==1,"optional hover-only labels stay hidden and top layer is explicit")
setup();C_MapExplorationInfo=nil;art,status=A.Build(1)
check(status=="ready" and #art.tiles==12 and art.baseOnly and art.overlayStatus=="unsupported","absent explored API keeps the base map")
setup();C_MapExplorationInfo.GetExploredMapTextures=function() error("not available") end;art=A.Build(1)
check(art.overlayStatus=="unavailable" and #art.tiles==12,"exploration API errors cannot remove valid base imagery")
setup();C_MapExplorationInfo.GetExploredMapTextures=function() return nil end;art=A.Build(1)
check(art.overlayStatus=="none" and art.baseOnly,"no explored records is a valid base-only map")
setup();overlays={region(300,280,20,30),region(100,100,1,1)};overlays[1].fileDataIDs[4]=nil;art=A.Build(1)
check(#art.overlays==1 and art.overlaySkipped==1 and art.overlayStatus=="partial","malformed region is skipped atomically while valid regions remain")
setup();overlays={region(100,100,0,0),region(100,100,10,10)};overlays[1].textureWidth=hidden;art=A.Build(1)
check(#art.overlays==1 and art.overlaySkipped==1,"secret overlay dimensions are never used in geometry")
setup();overlays={region(100,100,0,0)};overlays[1].isShownByMouseOver=hidden;art=A.Build(1)
check(art.baseOnly and art.overlaySkipped==1,"secret hover flag cannot become a permanent visible detail")
setup();overlays={region(100,100,0,0)};overlays[1].isDrawOnTopLayer=hidden;art=A.Build(1)
check(art.baseOnly and art.overlaySkipped==1,"secret top-layer flag cannot become an inferred ordering")
setup();overlays={hidden,region(100,100,0,0)};art=A.Build(1)
check(#art.overlays==1,"a hidden region never prevents reading an independent public one")
setup();C_MapExplorationInfo.GetExploredMapTextures=function() return hidden end;art=A.Build(1)
check(art.baseOnly and #art.tiles==12,"hidden exploration table is not indexed")
setup();overlays={region(100,100,0,0)};overlays[1].fileDataIDs[1]=hidden;art=A.Build(1)
check(art.baseOnly and art.overlaySkipped==1,"secret file IDs are not returned for rendering")
setup();overlays={};for i=1,129 do overlays[i]=region(100,100,0,0,i*10) end;art=A.Build(1)
check(art.overlayRegions==128 and #art.overlays==128 and art.overlayTruncated,"region input scan is bounded and truncation is explicit")
setup();overlays={};for i=1,128 do overlays[i]=region(300,280,0,0,i*10) end;art=A.Build(1)
check(#art.overlays==256 and art.overlayTruncated and art.overlaySkipped==64,"overlay texture cap applies across regions")
setup();overlays={{textureWidth=65536,textureHeight=65536,offsetX=0,offsetY=0,fileDataIDs={}},region(100,100,0,0)};art=A.Build(1)
check(#art.overlays==1 and art.overlayTruncated and art.overlaySkipped==1,"oversized region is rejected before large texture loops")
setup();layers[1].tileWidth=0;check(A.Build(1)==nil,"zero tile dimensions never divide")
setup();layers[1].layerWidth=hidden;check(A.Build(1)==nil,"hidden base dimensions are rejected")
setup();ids[8]=-1;check(A.Build(1)==nil,"invalid base IDs do not produce a misleading partial map")
setup();check(A.Build(hidden)==nil and A.Build(1.5)==nil and A.Build(math.huge)==nil,"invalid requested map identity is rejected")
setup();layers[1].layerWidth=65536;check(A.Build(1)==nil,"base tile count is bounded")
setup();C_Map.GetMapArtLayers=function() error("unavailable") end;check(A.Build(1)==nil,"base API failure remains a readable fallback signal")
setup();local source=region(300,280,0,0);overlays={source};art=A.Build(1)
check(source.textureWidth==300 and source.fileDataIDs[4]==204 and source.offsetX==0,"layout never rewrites client texture records")
for _,t in ipairs(art.overlays) do
    check(t.x>=0 and t.y>=0 and t.w>0 and t.h>0 and t.x+t.w<=1 and t.y+t.h<=1,"overlay geometry fits normalized map bounds")
    check(t.u1>=0 and t.v1>=0 and t.u<=1 and t.v<=1 and t.u>t.u1 and t.v>t.v1,"overlay sampling remains in normalized UV bounds")
end
print("PASS map_art: "..checks.." layout assertions; native texture availability and rendering remain untested.")
