-- MM2 / Calamity | Place 142823291
-- Menu P  |  Auto farm F4  |  Stop from the session card
-- Install the bundled 256 UI file under Workspace/MM2_256/. No web loader.
-- Based on the supplied Matcha farm variants and RaymondThePlayer's MM2 reference.
local Players = game:GetService("Players")
local me = Players and Players.LocalPlayer
assert(game.PlaceId == 142823291 and me, "Join Murder Mystery 2 first.")
local bytes = readfile("MM2_256/ui-compact.lua")
assert(bytes and crypt.hash(bytes,"sha256") == "a3616f41e8a2e4f9957913e4d4968ed06c21b016a9a6b77d34a8db5da76d8b5f",
    "Restore MM2_256/ui-compact.lua from the installation.")
local token = tostring(os.clock()) .. "-" .. tostring(math.random(100000,999999))
shared.MM2Round256 = token
task.wait(0.12)
local function current() return shared.MM2Round256 == token and game.PlaceId == 142823291 end
if not current() then return end

local UI = assert(loadstring(bytes))()
bytes = nil
local V2,V3,rgb = Vector2.new,Vector3.new,Color3.fromRGB
local up = V3(0,1,0)
local opt = {
    farm=false, elite=false, reach=90, hud=true,fly=false,speed=22,clip=true,avoid=true,radius=28,
    players=true,myRole=false,priority=true,onlyNames=false,badgeFont=12,rolesOnly=false,roleTint=true,lobby=true,range=175,
    bones=true,head=false,boxes=false,corners=true,fill=false,tags=true,display=false,
    studs=false,tools=false,health=false,hpText=false,rays=false,shadows=true,plate=true,fade=true,
    hudSize=85,font=13,small=11,boneWidth=1.25,boxWidth=1,rayWidth=1,headSize=95,
    boxSize=100,hpWidth=3,alpha=90,fillAlpha=12,fps=30,
    murderer=true, sheriff=true, gun=true, names=true, distance=true, edge=true, lines=false,
}
local running, closed = true, false
local previewEnd,scale,pendingScale = 0,0.78,nil
local state = {status="Off",map="Lobby", count=nil, full=false, currency="Coin", targets={}, inRound=false}
local function limit() return opt.elite and 50 or 40 end
local function atCapacity(n,flag) return flag or (n and n>=limit()) or false end
local function ch(o,n) return o and o:FindFirstChild(n) end
local function parts(p)
    local c = p and p.Character
    local h = ch(c,"Humanoid")
    local r = ch(c,"HumanoidRootPart")
    if h and r and h.Health > 0 and c.Parent then return c,h,r end
end
local function distanceXZ(a,b)
    local dx,dz=a.X-b.X,a.Z-b.Z
    return math.sqrt(dx*dx+dz*dz)
end
local function short(s) return #s>17 and s:sub(1,16):gsub("[\194-\244][\128-\191]*$","").."." or s end
local function bagLine()
    return state.currency .. "   " .. (state.count or "-") .. " / " .. limit()
end
local kinds = {
    {key="murderer", title="Murderer", color=rgb(255,96,112)},
    {key="sheriff", title="Sheriff", color=rgb(84,186,255)},
    {key="gun", title="Gun drop", color=rgb(255,197,74)}
}
local win = UI:CreateWindow({
    title="MM2", subtitle="Round tracker", size=V2(670,535),
    configFolder="MM2_256", configName="round", autoSave=false,
    menuKey="p", startOpen=true, gameInput=true, smartFps=true, spotlight=false,
    checkboxStyle=true,opacity=98,
    accentA=rgb(255,0,46), accentB=rgb(217,130,110), rounding=1.15
})
UI:SetLayout("top")
UI:SetPerformance(true)
win:Center()
win:AddSettingsTab("gear")
local tab=win:Tab("Round","home")
local farm=tab:Section("Coin bag","Left")
local controls={}
-- Names only is a reversible preset. Keep the checkboxes in sync with what is drawn.
local layers={bones=true,boxes=true,head=true,fill=true,studs=true,tools=true,
    health=true,hpText=true,rays=true,plate=true,murderer=true,sheriff=true,gun=true,lines=true}
local playerLayers={bones=true,boxes=true,head=true,fill=true,studs=true,tools=true,
    health=true,hpText=true,rays=true,tags=true}
local previousLayers
local function setFlag(key,on)
    opt[key]=on
    if controls[key] then controls[key].Value=on end
end
local function namesPreset(on)
    if on==opt.onlyNames then return end
    if on then
        previousLayers={tags=opt.tags}
        for key in pairs(layers) do
            previousLayers[key]=opt[key]
            setFlag(key,false)
        end
        setFlag("tags",true)
        setFlag("players",true)
    elseif previousLayers then
        for key,v in pairs(previousLayers) do setFlag(key,v) end
        previousLayers=nil
    end
    setFlag("onlyNames",on)
end
local function switch(sec,key,label)
    local row=sec:Toggle(label,opt[key],function(on)
        if key=="onlyNames" then
            namesPreset(on)
        else
            if opt.onlyNames and ((on and layers[key]) or (not on and (key=="tags" or key=="players"))) then
                namesPreset(false)
            end
            if on and playerLayers[key] then setFlag("players",true) end
            setFlag(key,on)
        end
        if playerLayers[key] or key=="lobby" or key=="onlyNames" or key=="players" or key=="rolesOnly" or key=="display" or key=="tools" or key=="myRole" then
            state.refresh=true
        end
    end)
    controls[key]=row
    return row
end
switch(farm,"farm","Auto farm"):AddKeybind("f4","Toggle")
switch(farm,"elite","Elite bag  /  50"):Tooltip("Standard capacity is 40. A full bag always stops movement.")
controls.method=farm:Dropdown("Method",{"Walk"},{"Walk","Fly"},false,function(values) opt.fly=(values[1]=="Fly") end)
controls.speed=farm:Slider("Fly speed",22,1,6,36," st/s",function(n) opt.speed=n end)
farm:Slider("Search radius",opt.reach,5,25,350," st",function(n) opt.reach=n end)
local progress=farm:Progressbar(bagLine(),0)
local statusRow=farm:Label("Off")
local session=tab:Section("Session","Left")
local mapRow=session:Label("Lobby")
switch(session,"hud","Show bag while farming")
session:Button("Stop farm",function() controls.farm:Set(false) end):AddButton("Unload",function() running=false end)

local esp=tab:Section("ESP","Right")
for _,kind in ipairs(kinds) do
    switch(esp,kind.key,kind.title):AddColorpicker(kind.title,kind.color,function(col) kind.color=col end)
end
local display=tab:Section("Markers","Right")
switch(display,"names","Name on role badges")
switch(display,"distance","Distance")
switch(display,"edge","Off-screen indicators")
switch(display,"lines","Tracer lines")
local track=tab:Section("Round roles","Right")
local roleRow1=track:Label("Murderer   -")
local roleRow2=track:Label("Sheriff   -")
switch(track,"priority","Ignore range for roles"):Tooltip("Keep enabled body and label layers on the murderer and sheriff beyond the normal player range.")
local farmTab=win:Tab("Farm","compass")
local avoid=farmTab:Section("Murderer","Left")
switch(avoid,"avoid","Avoid murderer")
controls.radius=avoid:Slider("Keep away",opt.radius,1,8,85," st",function(v) opt.radius=v end)
local threatRow=avoid:Label("No knife detected")
avoid:Info("Checks the coin and the path to it. If the murderer moves closer, the farm picks a new route.")
local flight=farmTab:Section("Flight","Right")
switch(flight,"clip","Noclip in Fly mode")
flight:Info("Select Fly in Round. Collision turns back on for the last step, when you move manually, and when farming stops.")
local palette={bones=rgb(207,232,248),boxes=rgb(165,205,247),tags=rgb(240,246,255),
    rays=rgb(166,190,228),head=rgb(145,216,252),health=rgb(83,232,169)}
local playersTab=win:Tab("Players","eye")
local body=playersTab:Section("Player ESP","Left")
switch(body,"players","Enabled")
switch(body,"onlyNames","Names only"):Tooltip("Enable any body overlay to leave this mode. Switch off to restore your settings.")
switch(body,"rolesOnly","Roles only")
switch(body,"myRole","Show my role"):Tooltip("Include your own character while you have a role in third person.")
switch(body,"roleTint","Use role colors"):Tooltip("Use murderer and sheriff colors for body lines, boxes and tracers.")
switch(body,"lobby","Show lobby players")
local function slider(section,key,title,lo,hi,step,suffix)
    controls[key]=section:Slider(title,opt[key],step,lo,hi,suffix,function(v) opt[key]=v end)
end
slider(body,"range","Max distance",25,500,5," st")
local function tint(sec,key,title)
    switch(sec,key,title):AddColorpicker(title,palette[key],function(c) palette[key]=c end)
end
local geo=playersTab:Section("Body","Left")
tint(geo,"bones","Skeleton")
tint(geo,"head","Head circle")
tint(geo,"boxes","Box")
switch(geo,"corners","Corners only")
switch(geo,"fill","Box fill")
local labels=playersTab:Section("Labels","Right")
tint(labels,"tags","Name")
switch(labels,"display","Display names")
switch(labels,"studs","Distance")
switch(labels,"tools","Weapon or tool")
tint(labels,"health","Health bar")
switch(labels,"hpText","Health number")
local detail=playersTab:Section("Details","Right")
tint(detail,"rays","Player tracers")
switch(detail,"shadows","Line outlines")
switch(detail,"plate","Text background")
switch(detail,"fade","Fade at range")
local sizeTab=win:Tab("Sizes","settings")
local sz=sizeTab:Section("Interface","Left")
controls.menu=sz:Slider("Menu",85,5,60,125,"%",function(n) pendingScale=n/100 end)
controls.marker=sz:Slider("Role tag size",78,2,40,140,"%",function(n) scale=n/100 end)
slider(sz,"badgeFont","Name in tag",8,22,1," px")
slider(sz,"hudSize","Farm status",55,140,5,"%")
slider(sz,"font","Player names",8,22,1," px")
slider(sz,"small","Details",8,20,1," px")
sz:Button("Preview markers",function() previewEnd=os.clock()+5 win:SetOpen(false) end)
local styles=sizeTab:Section("Lines","Right")
slider(styles,"boneWidth","Skeleton",1,4,0.25," px")
slider(styles,"boxWidth","Boxes",1,4,0.25," px")
slider(styles,"rayWidth","Tracers",1,4,0.25," px")
slider(styles,"headSize","Head circle",50,160,5,"%")
slider(styles,"boxSize","Box padding",80,140,5,"%")
slider(styles,"hpWidth","Health bar",1,6,1," px")
slider(styles,"alpha","Line opacity",20,100,5,"%")
slider(styles,"fillAlpha","Fill opacity",5,60,5,"%")
sz:Button("Compact", function()
    for key,v in pairs({menu=75,marker=62,badgeFont=10,hudSize=70,font=11,small=10,boneWidth=1,boxWidth=1,rayWidth=1,hpWidth=2}) do controls[key]:Set(v) end
end):AddButton("Reset sizes",function()
    for key,v in pairs({menu=85,marker=78,badgeFont=12,hudSize=85,font=13,small=11,boneWidth=1.25,boxWidth=1,rayWidth=1,hpWidth=3,headSize=95,boxSize=100,alpha=90,fillAlpha=12}) do controls[key]:Set(v) end
end)
slider(sz,"fps","ESP refresh",15,60,5," Hz")
local function readBag()
    local gui=ch(ch(me,"PlayerGui"),"MainGUI")
    local bags=ch(ch(gui,"Game"),"CoinBags")
    local container=ch(bags,"Container")
    if not container or bags.Visible==false or container.Visible==false then return end
    local selected,rank
    for _,row in ipairs(container:GetChildren()) do
        if row.Visible==true then
            local count=ch(ch(ch(row,"CurrencyFrame"),"Icon"),"Coins")
            local n=count and tonumber(tostring(count.Text):match("%d+"))
            if n then
                local full=ch(row,"Full")
                local icon=ch(row,"FullBagIcon")
                local score=row.Name=="Coin" and 2 or 1
                if not rank or score>rank then
                    selected={n=n, full=(full and full.Visible==true) or (icon and icon.Visible==true) or false,
                        name=row.Name}
                    rank=score
                end
            end
        end
    end
    return selected
end
local function hasTool(p,c,name)
    local equipped=ch(c,name)
    if equipped and equipped.ClassName=="Tool" then return true end
    local stored=ch(ch(p,"Backpack"),name)
    return stored and stored.ClassName=="Tool" or false
end
local function findMap()
    if state.cc and state.model and state.model.Parent==workspace and state.cc.Parent and
        (state.cc.Parent==state.model or state.cc.Parent.Parent==state.model) then
        return state.model,state.cc
    end
    local fallback
    for _,model in ipairs(workspace:GetChildren()) do
        if (model.ClassName=="Model" or model.ClassName=="Folder") and
            model.Name~="Lobby" and model.Name~="RegularLobby" then
            local cc=ch(model,"CoinContainer")
            if cc and ch(model,"Spawns") then return model,cc end
            if cc then fallback=model end
            if ch(model,"Spawns") then
                local inner=ch(model,"Map") or ch(model,"Base")
                local nested=ch(inner,"CoinContainer")
                if nested then return model,nested end
            end
        end
    end
    if fallback then return fallback,ch(fallback,"CoinContainer") end
end
local function gunPart(model)
    local gun=ch(model,"GunDrop") or ch(workspace,"GunDrop")
    if not gun then return end
    if gun:IsA("BasePart") then return gun end
    return ch(gun,"Handle") or gun:FindFirstChildWhichIsA("BasePart",true)
end
local function roleLabel(key)
    local t=state.targets[key]
    return opt[key] and t and (t.self and "You" or short(t.name)) or "-"
end
local function nearMap(pos,origin)
    if not origin then return true end
    local d=(pos-origin).Magnitude
    if d>520 then return false end
    if state.lobbyOrigin then
        local lobby=(pos-state.lobbyOrigin).Magnitude
        if lobby<140 and lobby<d then return false end
    end
    return true
end
local function inMap(r,origin)
    return r and nearMap(r.Position,origin)
end
local function scan()
    local model,cc=findMap()
    local bag=readBag()
    if model~=state.model or not state.lobbyOrigin then
        local lobby=ch(workspace,"RegularLobby") or ch(workspace,"Lobby")
        local spawns=ch(lobby,"Spawns")
        local sample=spawns and spawns:GetChildren()[1]
        state.lobbyOrigin=sample and sample:IsA("BasePart") and sample.Position or nil
    end
    local targets,roster={},{} 
    local origin
    if model then
        local anchor=ch(model,"Spawns")
        anchor=anchor and anchor:GetChildren()[1]
        if anchor and anchor:IsA("BasePart") then origin=anchor.Position end
    end
    local old=state.cache or {}
    local cache={}
    for _,p in ipairs(Players:GetPlayers()) do
        local c,h,r=parts(p)
        if c then
            local nearLobby=state.lobbyOrigin and (r.Position-state.lobbyOrigin).Magnitude<140
            local onMap=(origin and inMap(r,origin)) or (not origin and not nearLobby)
            local role=onMap and (hasTool(p,c,"Knife") and "murderer" or hasTool(p,c,"Gun") and "sheriff")
            local name=opt.display and p.DisplayName or p.Name
            if not name or name=="" then name=p.Name end
            local t={part=r,name=name,self=p==me,role=role,hum=h,char=c,round=onMap}
            if role then targets[role]=t end
            if opt.players and (p~=me or (opt.myRole and role)) and (opt.lobby or not nearLobby or onMap) and (not opt.rolesOnly or role) then
                if opt.tools and not opt.onlyNames then
                    local tool=c:FindFirstChildOfClass("Tool")
                    t.tool=role=="murderer" and "Knife" or role=="sheriff" and "Gun" or (tool and tool.Name)
                end
                if (opt.bones or opt.head) and not opt.onlyNames then
                    local rig=old[c]
                    if not rig or not rig.Head or not rig.Head.Parent or not (rig.UpperTorso or rig.Torso)
                        or not rig.complete or (rig.UpperTorso or rig.Torso).Parent~=c then
                        rig={}
                        for _,obj in ipairs(c:GetChildren()) do
                            if obj:IsA("BasePart") then rig[obj.Name]=obj end
                        end
                        rig.complete=(rig.LeftUpperArm and rig.RightUpperArm and rig.RightUpperLeg and rig.LeftUpperLeg)
                            or (rig["Left Arm"] and rig["Right Arm"] and rig["Left Leg"] and rig["Right Leg"])
                    end
                    t.rig=rig
                    cache[c]=rig
                end
                roster[#roster+1]=t
            end
        end
    end
    state.cache,state.roster=cache,roster
    if model then
        local gun=gunPart(model) or gunPart(cc.Parent)
        if gun then targets.gun={part=gun} end
    end
    state.origin=origin
    state.model,state.cc,state.map=model,cc,model and model.Name or "Lobby"
    state.targets=targets
    state.inRound=(cc~=nil and bag~=nil)
    state.count=bag and bag.n
    state.currency=bag and bag.name or "Coin"
    state.full=bag and atCapacity(bag.n,bag.full) or false
    progress:SetText(bagLine()):Set(state.full and 100 or math.min(100,(state.count or 0)*100/limit()))
    mapRow:SetText(state.map .. (model and not bag and "  /  Lobby" or ""))
    roleRow1:SetText("Murderer   "..roleLabel("murderer"))
    roleRow2:SetText("Sheriff   "..roleLabel("sheriff"))
    local threat=targets.murderer
    local _,_,root=parts(me)
    local msg="No knife detected"
    if threat and threat.self then msg="You have the knife"
    elseif threat and bag and root then
        msg="Murderer   "..math.floor((root.Position-threat.part.Position).Magnitude).." st"
    elseif threat then msg="Waiting for round" end
    threatRow:SetText(msg)
end
-- Draw only three reusable badges. Keep these below the menu's drawing layers.
local all={}
local function create(what,z)
    local o=Drawing.new(what)
    o.Visible=false
    o.ZIndex=z
    o.Transparency=1
    all[#all+1]=o
    return o
end
local function text(z,bold)
    local o=create("Text",z)
    o.Font=bold and (Drawing.Fonts.SystemBold or Drawing.Fonts.Plex) or Drawing.Fonts.UI
    o.Center=false
    o.Outline=false
    return o
end
local whitePixel=base64decode("iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAYAAADED76LAAAAD0lEQVR4nGP4TwAwjAwFAIS1/wF0QtmAAAAAAElFTkSuQmCC")
local function rect(z)
    local o=create("Image",z)
    o.Data=whitePixel
    return o
end
local function round(n) return math.floor(n+0.5) end
local function box(o,x,y,w,h,c,r,a)
    o.Position=V2(round(x),round(y))
    o.Size=V2(round(w),round(h))
    o.Color=c
    o.Rounding=r
    o.Transparency=a or 1
    o.Visible=true
end
local function stroke(o,a,b,color,width,alpha)
    o.From=a
    o.To=b
    o.Color=color
    o.Thickness=width
    o.Transparency=alpha or 1
    o.Visible=true
end
local function measure(o,value,size)
    o.Text=value
    o.Size=round(size)
    local dim=o.TextBounds
    return math.max(dim.X,#value*size*0.48)
end
local function put(o,x,midY,c)
    o.Color=c
    o.Position=V2(round(x),round(midY-o.Size*0.5))
    o.Visible=true
end
local ink,panel,paper,soft=rgb(8,13,23),rgb(17,23,36),rgb(248,250,255),rgb(187,201,221)
local function badge()
    local b={shadow=rect(2),rim=rect(3),base=rect(4),tile=rect(5),divider=rect(5),
        title=text(6,true),name=text(6,false),dist=text(6,true),trace=create("Line",1),
        tail=create("Line",2),arrow=create("Triangle",5), outline=create("Triangle",4), icon={}}
    b.arrow.Filled=true
    b.outline.Filled=true
    for i=1,8 do b.icon[i]=create("Line",6) end
    return b
end
for _,kind in ipairs(kinds) do kind.badge=badge() end
local hud={base=rect(2),track=rect(3),fill=rect(4),label=text(5,true)}
-- Glyphs drawn in 20 x 20 local units: blade, shield, supply diamond.
local glyph={
    murderer={{3,17,9,11},{5,8,12,15},{7,10,15,2},{15,2,17,2},{17,2,16,8},{16,8,11,13}},
    sheriff={{3,5,10,2},{10,2,17,5},{17,5,16,12},{16,12,10,18},{10,18,4,12},{4,12,3,5},{7,9,9,11},{9,11,13,7}},
    gun={{10,1,19,10},{19,10,10,19},{10,19,1,10},{1,10,10,1},{10,5,10,13},{6,9,10,13},{10,13,14,9}}
}
local function hide(b)
    for k,o in pairs(b) do
        if k=="icon" then for _,line in ipairs(o) do line.Visible=false end
        else o.Visible=false end
    end
end
local function tri(o,center,dir,size,color)
    local side=V2(-dir.Y,dir.X)
    o.PointA=center+dir*size
    o.PointB=center-dir*size*0.52+side*size*0.83
    o.PointC=center-dir*size*0.52-side*size*0.83
    o.Color=color
    o.Visible=true
end
local function positionBadge(used,view,x,y,w,h,pad)
    local function clip(a,b)
        return math.clamp(a,pad,math.max(pad,view.X-pad-w)),
            math.clamp(b,pad+32,math.max(pad+32,view.Y-pad-h))
    end
    local left,top=clip(x,y)
    for _,offset in ipairs({0,-1,1,-2,2,-3,3}) do
        local a,b=clip(x,y+offset*(h+7))
        local free=true
        for _,p in ipairs(used) do
            if a<p.x+p.w+5 and a+w+5>p.x and b<p.y+p.h+5 and b+h+5>p.y then free=false break end
        end
        if free then left,top=a,b break end
    end
    used[#used+1]={x=left,y=top,w=w,h=h}
    return round(left),round(top)
end
local function marker(k,t,cam,view,from,used,preview,index)
    local b=k.badge
    local enabled=preview or (opt[k.key] and t and t.part and t.part.Parent and
        (not t.self or (opt.myRole and (cam.CFrame.Position-t.part.Position).Magnitude>4)))
    if not enabled then
        if b.title.Visible then hide(b) end
        return
    end
    local s=scale*math.clamp(view.Y/1080,0.94,1.65)
    local cx,cy=view.X*0.5,view.Y*0.5
    local x,y,dist,name,edge,dir
    if preview then
        x,y=view.X*({0.28,0.72,0.50})[index],view.Y*({0.40,0.42,0.62})[index]
        name=({"Player_01","Player_02"})[index]
        dist=({24,51,12})[index]
    else
        local pos=t.part.Position
        local anchor=pos+up*(k.key=="gun" and 0.75 or 3.6)
        local screen,on=cam:WorldToViewportPoint(anchor)
        x,y=screen.X,screen.Y
        name=t.name
        dist=round((pos-from).Magnitude)
        edge=not on or x<10 or x>view.X-10 or y<32 or y>view.Y-10
        if edge then
            if not opt.edge then hide(b) return end
            local cf=cam.CFrame
            local delta=pos-cf.Position
            dir=V2(delta:Dot(cf.RightVector),-delta:Dot(cf.UpVector))
            if dir.Magnitude<0.01 then dir=V2(0,1) else dir=dir.Unit end
        end
    end
    local showName=not edge and opt.names and name
    local heading=measure(b.title,k.title,16*s)
    local sub=showName and measure(b.name,short(name),opt.badgeFont*s) or 0
    local meters=opt.distance and (preview or not t.self) and measure(b.dist,dist.." st",14*s) or 0
    local w=round(54*s+math.max(heading,sub)+(meters>0 and meters+19*s or 0))
    local h=round((showName and (34+opt.badgeFont) or 36)*s)
    local ax,ay=x,y
    if edge then
        local rx,ry=math.max(cx-w/2-30*s,1),math.max(cy-h/2-60*s,1)
        local d=math.min(rx/math.max(math.abs(dir.X),0.001),ry/math.max(math.abs(dir.Y),0.001))
        x,y=cx+dir.X*d,cy+dir.Y*d
    end
    local left,top=positionBadge(used,view,x-w/2,y-(edge and h/2 or h+14*s),w,h,22*s)
    local mid=V2(left+w/2,top+h/2)
    local accent=k.color
    local pointer
    if edge then
        local d=math.min(w*0.5/math.max(0.001,math.abs(dir.X)),h*0.5/math.max(0.001,math.abs(dir.Y)))
        pointer=mid+dir*(d+9*s)
    else
        local delta=V2(ax,ay)-mid
        dir=delta.Magnitude>0.01 and delta.Unit or V2(0,1)
        pointer=V2(ax,ay)-dir*(5*s)
    end
    b.tail.Visible=false
    if not edge and (pointer-mid).Magnitude>h/2+12*s then
        stroke(b.tail,mid,pointer,accent,1.25*s,0.8)
    end
    b.trace.Visible=false
    if opt.lines then stroke(b.trace,V2(cx,view.Y-28),pointer,accent,1.3*s,0.56) end
    box(b.shadow,left-2,top,w+4,h+4,ink,11*s,0.44)
    box(b.rim,left,top,w,h,accent,9*s,0.86)
    box(b.base,left+1,top+1,w-2,h-2,panel,8*s,0.985)
    box(b.tile,left+6*s,mid.Y-12*s,24*s,24*s,accent,6*s)
    local gx,gy=left+8*s,mid.Y-10*s
    for i,line in ipairs(glyph[k.key]) do
        stroke(b.icon[i],V2(gx+line[1]*s,gy+line[2]*s),V2(gx+line[3]*s,gy+line[4]*s),ink,1.8*s)
    end
    put(b.title,left+38*s,mid.Y-(showName and (opt.badgeFont+2)*s/2 or 0),paper)
    b.name.Visible=false
    if showName then put(b.name,left+38*s,mid.Y+8*s,soft) end
    b.divider.Visible=false
    b.dist.Visible=false
    if meters>0 then
        local dx=left+w-meters-10*s
        box(b.divider,dx-9*s,mid.Y-7*s,1,14*s,soft,0,0.38)
        put(b.dist,dx,mid.Y,soft)
    end
    tri(b.outline,pointer,dir,7*s,ink)
    tri(b.arrow,pointer,dir,5*s,accent)
end
-- One shared drawing pool, lazily allocated and trimmed by last active index.
-- Project the root first. Bones that are too small to see never need projecting.
local pools,usedCounts={},{ }
local function take(kind,z,roundPanel)
    local list=pools[kind]
    if not list then list={} pools[kind]=list end
    local n=(usedCounts[kind] or 0)+1
    usedCounts[kind]=n
    local o=list[n]
    if not o then
        if kind=="Text" then o=text(z,true) o.Center=true
        elseif roundPanel then o=rect(z)
        else o=create(kind,z) end
        list[n]=o
    end
    if kind=="Line" or kind=="Circle" then o.ZIndex=z end
    o.Visible=true
    return o
end
local function clearExtra()
    for kind,list in pairs(pools) do
        local n=usedCounts[kind] or 0
        for i=n+1,list.shown or 0 do list[i].Visible=false end
        list.shown=n
        usedCounts[kind]=0
    end
end
local function bodyLine(a,b,col,width,alpha)
    if not a or not b then return end
    if opt.shadows then stroke(take("Line",0),a,b,ink,width+1.6,alpha*0.8) end
    stroke(take("Line",1),a,b,col,width,alpha)
end
local function nameplate(value,x,y,px,col,opacity)
    local o=take("Text",2)
    local w=measure(o,value,px)
    if opt.plate and not opt.onlyNames then
        box(take("Plate",1,true),x-w/2-5,y-px/2-2,w+10,px+4,panel,4,0.91*opacity)
    end
    o.Outline=opt.onlyNames or not opt.plate
    o.Transparency=opacity
    put(o,x,y,col)
end
local function boundingBox(x1,y1,x2,y2,col,alpha)
    local sx,sy=x2-x1,y2-y1
    if opt.fill then
        box(take("Fill",0,true),x1,y1,sx,sy,col,1,alpha*opt.fillAlpha/100)
    end
    if not opt.boxes then return end
    local dx=math.max(2,sx*0.27)
    local dy=math.max(2,sy*0.18)
    for i=1,4 do
        local x=i<=2 and x1 or x2
        local y=i%2==1 and y1 or y2
        local p=V2(x,y)
        if opt.corners then
            bodyLine(p,V2(x+(i<=2 and dx or -dx),y),col,opt.boxWidth,alpha)
            bodyLine(p,V2(x,y+(i%2==1 and dy or -dy)),col,opt.boxWidth,alpha)
        else
            local q=(i==1 or i==4) and V2(x==x1 and x2 or x1,y) or V2(x,y==y1 and y2 or y1)
            bodyLine(p,q,col,opt.boxWidth,alpha)
        end
    end
end
local function project(cam,p)
    local v,visible=cam:WorldToViewportPoint(p)
    if visible then return V2(v.X,v.Y) end
end
local segments={
    {"LeftUpperArm","LeftLowerArm","LeftHand","Left Arm",1},
    {"RightUpperArm","RightLowerArm","RightHand","Right Arm",1},
    {"LeftUpperLeg","LeftLowerLeg","LeftFoot","Left Leg",2},
    {"RightUpperLeg","RightLowerLeg","RightFoot","Right Leg",2}
}
local function skeleton(cam,rig,center,height,c,alpha)
    local head=rig.Head and project(cam,rig.Head.Position)
    if opt.head and head then
        local circle=take("Circle",1)
        circle.Position=head
        circle.Radius=math.clamp(height*opt.headSize/1050,2,45)
        circle.Thickness=opt.boneWidth
        circle.Color=c or palette.head
        circle.Filled=false
        circle.Transparency=alpha
    end
    if not opt.bones then return end
    local col=c or palette.bones
    local function join(a,b) bodyLine(a,b,col,opt.boneWidth,alpha) end
    local chest=rig.UpperTorso or rig.Torso
    if not chest then return end
    local torso=chest.CFrame
    local shoulders=project(cam,torso.Position+torso.UpVector*(rig.UpperTorso and 0.38 or 0.62))
    local hips=rig.LowerTorso and project(cam,rig.LowerTorso.Position) or
        project(cam,torso.Position-torso.UpVector*0.82)
    join(head,shoulders)
    join(shoulders,hips)
    for _,s in ipairs(segments) do
        local upper,lower,last=rig[s[1]] or rig[s[4]],rig[s[2]],rig[s[3]]
        if upper then
            local cf=upper.CFrame
            local offset=cf.UpVector*(upper.Size.Y*0.45)
            local top=project(cam,cf.Position+offset)
            local elbow=project(cam,cf.Position-offset)
            join(s[5]==1 and shoulders or hips,top)
            join(top,elbow)
            if lower then
                local lc=lower.CFrame
                local wrist=project(cam,lc.Position-lc.UpVector*(lower.Size.Y*0.45))
                join(elbow,wrist)
                if last and height>75 then join(wrist,project(cam,last.Position)) end
            end
        end
    end
end
local function renderPlayers(cam,view,from,preview,nearRound)
    if opt.players and state.roster then
        local cf=cam.CFrame
        local focal=view.Y*0.5/math.tan(math.rad(cam.FieldOfView)*0.5)
        for _,t in ipairs(state.roster) do
            local pos=t.part.Position
            local distance=t.self and (pos-cf.Position).Magnitude or (pos-from).Magnitude
            local roleOn=t.role and opt[t.role] and nearRound and not opt.onlyNames
            local priority=roleOn and opt.priority
            if (priority or distance<=opt.range) and distance>(t.self and 4 or 0.1) and t.part.Parent then
                local point=project(cam,pos)
                if point then
                    local depth=(pos-cf.Position):Dot(cf.LookVector)
                    local height=math.clamp(5.8*focal/math.max(1,depth),8,view.Y*0.85)
                    local h=height*opt.boxSize/100
                    local x,y=point.X,point.Y
                    local x1,y1,x2,y2=x-h*0.29,y-h*0.49,x+h*0.29,y+h*0.51
                    local role=roleOn and not preview
                    local col=opt.roleTint and role and (t.role=="murderer" and kinds[1].color or kinds[2].color)
                    local fade=opt.fade and not priority and math.clamp((1-distance/opt.range)*3.7,0.34,1) or 1
                    local alpha=fade*opt.alpha/100
                    local above=math.clamp(y1-opt.font/2-6,opt.font/2+4,view.Y-opt.font/2-4)
                    if opt.onlyNames then
                        nameplate(t.name,x,above,opt.font,palette.tags,fade)
                    else
                    if opt.rays and not (opt.lines and role) then
                        bodyLine(V2(view.X/2,view.Y-15),V2(x,y2),col or palette.rays,opt.rayWidth,alpha*0.72)
                    end
                    if opt.boxes or opt.fill then boundingBox(x1,y1,x2,y2,col or palette.boxes,alpha) end
                    if (opt.bones or opt.head) and t.rig then skeleton(cam,t.rig,point,height,col,alpha) end
                    if opt.health or opt.hpText then
                        local hp=math.max(0,t.hum.Health)
                        local ratio=math.clamp(hp/math.max(t.hum.MaxHealth,1),0,1)
                        if opt.health then
                            local hx=x1-4-opt.hpWidth
                            box(take("Health",0,true),hx-1,y1-1,opt.hpWidth+2,h+2,ink,1,alpha)
                            box(take("Health",0,true),hx,y2-ratio*h,opt.hpWidth,math.max(1,ratio*h),
                                ratio<0.3 and rgb(253,95,94) or palette.health,1,alpha)
                        end
                        if opt.hpText then nameplate(tostring(round(hp)),x2+17,y1+4,opt.small,palette.health,fade) end
                    end
                    local detail=""
                    if opt.tags and not role then nameplate(short(t.name),x,above,opt.font,palette.tags,fade)
                    elseif opt.tags and not opt.names then detail=short(t.name) end
                    if opt.tools and t.tool then detail=detail.."  "..short(t.tool) end
                    if opt.studs and not (role and opt.distance) then detail=detail.."  "..round(distance).." st" end
                    if detail~="" then nameplate(detail:gsub("^ +",""),x,math.min(y2+opt.small/2+6,view.Y-opt.small/2-4),opt.small,palette.tags,fade) end
                    end
                end
            end
        end
    end
    clearExtra()
end

local function draw()
    local cam=workspace.CurrentCamera
    local view=cam.ViewportSize
    local preview=os.clock()<previewEnd
    local _,_,r=parts(me)
    local from=(r and state.inRound and r.Position) or cam.CFrame.Position
    local used={}
    local nearRound=nearMap(cam.CFrame.Position,state.origin)
    renderPlayers(cam,view,from,preview,nearRound)
    for i,k in ipairs(kinds) do
        marker(k,not opt.onlyNames and nearRound and state.targets[k.key],cam,view,from,used,preview and not opt.onlyNames,i)
    end
    if opt.hud and opt.farm and not preview and not win:IsOpen() then
        local s=opt.hudSize/100
        local w=math.max(252*s,measure(hud.label,bagLine().."    /    "..state.status,15*s)+32*s)
        local x,y=(view.X-w)*0.5,view.Y-105
        box(hud.base,x,y,w,37*s,panel,10*s,0.96)
        put(hud.label,x+14*s,y+15*s,paper)
        box(hud.track,x+12*s,y+28*s,w-24*s,3*s,soft,2,0.25)
        box(hud.fill,x+12*s,y+28*s,math.max(3,(w-24*s)*math.min(1,(state.count or 0)/limit())),3*s,rgb(88,226,203),2)
    elseif hud.base.Visible then hide(hud) end
end
-- Both modes use ordinary map collectibles and the live bag. No remote calls.
local route={skip={},trail={},nextPlan=0,manualUntil=0}
local function available(o,cc)
    return o and o.Parent==cc and ch(o,"TouchInterest") and ch(o,"CoinVisual")
end
-- Evaluate both ends and the closest point on the route. When already
-- inside the radius, allow only paths that move farther away.
local function threatPosition()
    if not opt.avoid then return end
    local t=state.targets.murderer
    if t and not t.self and t.part.Parent and t.hum.Health>0 then return t.part.Position end
end
local function safeLeg(a,b,m)
    if not m then return true end
    local radius=opt.radius
    if (b-m).Magnitude<radius then return false end
    local v=b-a
    local w=m-a
    local length2=v:Dot(v)
    if length2<0.001 then return w.Magnitude>=radius end
    local dot=w:Dot(v)
    if w.Magnitude<radius then return dot<=0 end
    local closest=a+v*math.clamp(dot/length2,0,1)
    return (closest-m).Magnitude>=radius
end
local function restoreCollision()
    local saved=route.collision
    if not saved then return end
    route.collision=nil
    for part,original in pairs(saved) do
        pcall(function() if part.Parent then part.CanCollide=original end end)
    end
end
local function flightCollision(c)
    if not opt.clip then restoreCollision() return end
    if not route.collision then
        route.collision={}
        for _,part in ipairs(c:GetChildren()) do
            if part:IsA("BasePart") and part.CanCollide==true then
                route.collision[part]=true
            end
        end
    end
    for part in pairs(route.collision) do
        if part.Parent==c and part.CanCollide then part.CanCollide=false end
    end
end
local function release()
    restoreCollision()
    local h,r=route.driver,route.root
    route.driver,route.root=nil,nil
    if h and r and h.Parent and r.Parent and h.Health>0 then
        h:MoveTo(r.Position)
    end
end
local function cancel()
    route.target,route.via,route.job,route.lastStep=nil,nil,nil,nil
    release()
end
local function manual()
    if not isrbxactive() then return false end
    for _,code in ipairs({0x57,0x41,0x53,0x44,0x26,0x25,0x28,0x27}) do
        if iskeydown(code) then return true end
    end
    return false
end
local function waypoints(a,c,cc,job)
    local budget=os.clock()
    local function checkpoint()
        if os.clock()-budget>0.0018 then
            task.wait()
            budget=os.clock()
        end
        if route.job~=job or not running or not opt.farm then error("Plan cancelled") end
    end
    local list={}
    local threat=threatPosition()
    local now=os.clock()
    for coin,untilTime in pairs(route.skip) do if untilTime<now then route.skip[coin]=nil end end
    for _,o in ipairs(cc:GetChildren()) do
        checkpoint()
        if not route.skip[o] and available(o,cc) then
            local b=o.Position+up*1.4
            local height=math.abs(b.Y-a.Y)
            local d=distanceXZ(a,b)
            if d<opt.reach and height<(opt.fly and opt.reach or 5) then
                if safeLeg(a,b,threat) then
                    list[#list+1]={coin=o,goal=b,cost=d+height*(opt.fly and 1.25 or 2)}
                else job.unsafe=true end
            end
        end
    end
    table.sort(list,function(x,y) return x.cost<y.cost end)
    if #list==0 then return end
    -- Flying follows the closest collectible directly. Short walks can start
    -- immediately as well. Only longer walks need obstacle queries.
    if opt.fly or list[1].cost<7 then return list[1] end
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Exclude
    local ignore={cc,c}
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=me and p.Character then ignore[#ignore+1]=p.Character end
    end
    params.FilterDescendantsInstances=ignore
    params.RespectCanCollide=true
    local function clear(p,q)
        checkpoint()
        return safeLeg(p,q,threat) and not workspace:Raycast(p,q-p,params)
    end
    local function floorAt(x)
        checkpoint()
        local hit=workspace:Raycast(x+up*2,-up*7,params)
        if not hit then return end
        local y=hit.Position.Y+2.3
        if math.abs(y-x.Y)<2.35 then return V3(x.X,y,x.Z) end
    end
    for i=1,math.min(#list,9) do
        local t=list[i]
        if clear(a,t.goal) then return t end
    end
    -- Try bends around a corner, validating the floor and both legs.
    for i=1,math.min(#list,2) do
        local t=list[i]
        local v=t.goal-a
        local flat=V3(v.X,0,v.Z)
        if flat.Magnitude>0.1 then
            local side=V3(-v.Z,0,v.X).Unit
            local forward=flat.Unit*math.min(6,flat.Magnitude*0.35)
            for _,offset in ipairs({5,-5,10,-10,16,-16}) do
                local bend=a+side*offset+forward
                if clear(a,bend) then
                    local walkable=floorAt(bend)
                    if walkable and clear(walkable,t.goal) then t.via=walkable return t end
                end
            end
        end
    end
    -- Longer routes need a new view of the room. Step toward a clear opening.
    if #list>0 then
        local best,bestScore
        for i=0,7 do
            local ang=i*math.pi/4
            local v=V3(math.cos(ang),0,math.sin(ang))
            local tip=a+v*13
            if clear(a,tip) then
                local bend=floorAt(tip)
                if bend then
                    local score=distanceXZ(bend,list[1].goal)
                    for _,v in ipairs(route.trail) do
                        if distanceXZ(v,bend)<9 then score=score+100 end
                    end
                    if not bestScore or score<bestScore then best,bestScore=bend,score end
                end
            end
        end
        if best and bestScore<100 then return {coin=list[1].coin,via=best,replan=true} end
        for i=1,math.min(5,#list) do route.skip[list[i].coin]=now+5 end
        if #route.trail>0 then table.remove(route.trail,1) end
    end
end
local function startLeg(now)
    route.best,route.moved,route.issue,route.arrived=math.huge,now,0,nil
end
local function farmStatus()
    local now=os.clock()
    local cc=state.cc
    local c,h,r=parts(me)
    if cc~=route.cc or c~=route.char or opt.fly~=route.fly then
        cancel()
        route.skip,route.cc,route.char,route.nextPlan,route.trail,route.fly={},cc,c,0,{},opt.fly
    end
    if not opt.farm then cancel() return "Off" end
    if not c then cancel() return "Respawning" end
    if not cc or not cc.Parent or not state.inRound or not inMap(r,state.origin) then
        cancel() return "Waiting for round"
    end
    if state.full or (state.count and state.count>=limit()) then cancel() return "Bag full" end
    if manual() then
        route.manualUntil=now+1.1
        if route.driver then route.driver,route.root=nil,nil end
        cancel()
        return "Manual control"
    end
    if now<route.manualUntil then return "Manual control" end
    if route.target and not available(route.target,cc) then cancel() end
    local a=r.Position
    if not route.target then
        if now<route.nextPlan then return route.waitReason or "Looking for coins" end
        local job=route.job
        if not job then
            job={}
            route.job=job
            task.spawn(function()
                local ok,result=pcall(waypoints,a,c,cc,job)
                if route.job~=job then return end
                if ok then job.path=result else job.failed=result end
                job.done=true
            end)
        end
        if not job.done then return "Planning" end
        route.job=nil
        if job.failed then error(job.failed) end
        local path=job.path
        now=os.clock()
        if not path then
            route.nextPlan=now+0.45
            route.waitReason=job.unsafe and "Waiting for safe coins" or "Looking for coins"
            return route.waitReason
        end
        if not running or not current() or not opt.farm or not available(path.coin,cc) or
            not r.Parent or h.Health<=0 or manual() or not cc.Parent then return "Waiting" end
        route.target,route.via,route.replan=path.coin,path.via,path.replan
        if path.replan then
            table.insert(route.trail,a)
            if #route.trail>5 then table.remove(route.trail,1) end
        end
        startLeg(now)
    end
    local pos=route.target.Position
    local goal=route.via or (opt.fly and pos+up*1.35 or V3(pos.X,a.Y,pos.Z))
    local m=threatPosition()
    if m and (not safeLeg(a,goal,m) or not safeLeg(route.via or a,pos+up*1.35,m)) then
        cancel()
        route.nextPlan=0
        return "Avoiding murderer"
    end
    local d=opt.fly and (goal-a).Magnitude or distanceXZ(a,goal)
    if d<route.best-0.45 then route.best,route.moved=d,now end
    if route.via and d<2 then
        if route.replan then cancel() else route.via=nil startLeg(now) end
        return "Turning"
    end
    if d<1.65 then route.arrived=route.arrived or now end
    if now-route.moved>1.15 or (route.arrived and now-route.arrived>0.48) then
        route.skip[route.target]=now+5
        cancel()
        return "Changing route"
    end
    -- Let the character finish the last step on foot when already at pickup height.
    if opt.fly and (route.via or d>2.25 or math.abs(goal.Y-a.Y)>1.2) then
        flightCollision(c)
        local dt=math.clamp(now-(route.lastStep or (now-0.016)),0,0.06)
        route.lastStep=now
        if d>0.12 then
            r.Position=a+(goal-a)*math.min(1,opt.speed*dt/d)
            r.Velocity=V3(0,0,0)
        end
        return "Flying"
    end
    restoreCollision()
    if now>=route.issue then
        route.driver,route.root=h,r
        h:MoveTo(goal)
        route.issue=now+0.38
    end
    return route.via and "Walking around" or "Collecting"
end
local function stop()
    if closed then return end
    closed=true
    running=false
    pcall(cancel)
    for _,o in ipairs(all) do pcall(function() o:Remove() end) end
    pcall(function() win:Destroy() end)
    if shared.MM2Round256==token then shared.MM2Round256=nil end
end
onscriptstop(stop)
local function loop()
    local nextScan,nextWalk,errors,nextDraw=0,0,0,0
    local wasOpen,viewport=false,nil
    while running and current() do
        local now=os.clock()
        if previewEnd~=0 and now>=previewEnd then
            previewEnd=0
            win:SetOpen(true)
        end
        local active=isrbxactive()
        local opened=win:IsOpen()
        if pendingScale and not ismouse1pressed() then
            win:SetMM2Scale(pendingScale)
            pendingScale=nil
        end
        if opened then
            local v=workspace.CurrentCamera.ViewportSize
            if not wasOpen or not viewport or viewport.X~=v.X or viewport.Y~=v.Y then win:Center() end
            viewport=v
        end
        wasOpen=opened
        if state.refresh or now>=nextScan then
            state.refresh=false
            local ok,err=pcall(scan)
            if not ok then
                state.inRound,state.roster,state.targets=false,{},{}
                pcall(cancel)
                if state.lastError~=err then print("[MM2] Scan",err) state.lastError=err end
            end
            nextScan=now+(opt.farm and 0.23 or active and 0.32 or 0.85)
        end
        if (opt.farm and now>=nextWalk) or (not opt.farm and (route.job or route.target or state.status~='Off')) then
            local ok,status=pcall(farmStatus)
            if not ok then
                pcall(cancel)
                controls.farm:Set(false)
                print("[MM2] Farm paused",status)
                status="Paused"
            end
            state.status=status
            statusRow:SetText(status)
            nextWalk=now+(opt.fly and route.target and 0.014 or 0.065)
        end
        if active and now>=nextDraw then
            local ok,err=pcall(draw)
            if ok then errors=0 else
                errors=errors+1
                if errors>4 then error(err) end
            end
            nextDraw=now+1/opt.fps-0.0015
        end
        if opt.farm and opt.fly and route.target then task.wait()
        elseif not active then task.wait(opt.farm and 0.04 or 0.12)
        else task.wait(math.clamp(nextDraw-os.clock()-0.001,0.002,0.032)) end
    end
end
local ok,err=pcall(loop)
stop()
if not ok then error(err) end
