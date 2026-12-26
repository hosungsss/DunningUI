local L = LibStub:GetLibrary("AceLocale-3.0"):GetLocale("DunningUI")
-- DunningUI. Preserve original numeric option keys. Leave other editions' data alone.
local f = CreateFrame("Frame")
local db, category, panel, ownedLog
local M=DunningUISeason3
local errors = {}
local function run(key, fn, ...)
    local ok, why = pcall(fn, ...)
    if not ok then M.record(key,why) end
    if not ok and not errors[key] then
        errors[key] = true
        print("DunningUI | "..key, why)
    end
end
local function readable(v)
    return not issecretvalue or not issecretvalue(v)
end
local function coords(parent, point, y, map)
    local key=map and "world-coordinates" or "mini-coordinates"
    local label = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint(point, parent, point, 0, y)
    local tick = CreateFrame("Frame", nil, parent)
    local t = 0
    local function refresh(self, dt)
        t = t + dt
        if t < 0.25 then return end
        t = 0
        label:SetText("")
        if InCombatLockdown() then return end
        local id
        if map then id=parent:GetMapID() else id=C_Map.GetBestMapForUnit("player") end
        if not readable(id) or not id then return end
        local p = C_Map.GetPlayerMapPosition(id, "player")
        local s = ""
        if readable(p) and p then
            local x,y = p:GetXY()
            if readable(x) and readable(y) then s = string.format("%.1f / %.1f",100*x,100*y) end
        end
        if map and parent.GetNormalizedCursorPosition then
            local x,y = parent:GetNormalizedCursorPosition()
            if readable(x) and readable(y) and x and y and x>=0 and x<=1 and y>=0 and y<=1 then
                s = s..string.format("    %s %.1f / %.1f",L.CURSOR,100*x,100*y)
            end
        end
        label:SetText(s)
    end
    tick:SetScript("OnUpdate",function(self,dt)
        if errors[key] then self:SetScript("OnUpdate",nil); return end
        run(key,refresh,self,dt)
    end)
end
local function classColor(unit, bar)
    if not bar or (bar.IsForbidden and bar:IsForbidden()) or not bar.SetStatusBarColor or InCombatLockdown() then return end
    local player = UnitIsPlayer(unit)
    if not readable(player) or not player then return end
    local _, class = UnitClass(unit)
    if not readable(class) then return end
    local c = RAID_CLASS_COLORS[class]
    if c then bar:SetStatusBarColor(c.r,c.g,c.b) end
end
local installed,missing={},{}
local function once(key,fn,...)
    if installed[key] then return end
    local ok,why=pcall(fn,...)
    if not ok then
        M.record(key,why)
        if not errors[key] then print("DunningUI | "..key,why) end
        errors[key]=true
    elseif why==false then missing[key]=true
    else installed[key]=true; missing[key]=nil; errors[key]=nil end
end
local function allowed(frame)
    return frame and not (frame.IsForbidden and frame:IsForbidden())
end
local function anchor(frame,point,target,other,x,y)
    if not allowed(frame) or not frame.SetPoint or not frame.ClearAllPoints or not target or InCombatLockdown() then return end
    frame:ClearAllPoints()
    frame:SetPoint(point,target,other,x,y)
end
local grid
local function align()
    if grid then grid:SetShown(not grid:IsShown()); return end
    grid=CreateFrame("Frame",nil,UIParent)
    grid:SetFrameStrata("DIALOG")
    grid:SetAllPoints(UIParent)
    grid:EnableMouse(false)
    local lines={}
    local function draw()
        local w,h=UIParent:GetWidth(),UIParent:GetHeight()
        for axis=1,2 do
            local n=axis==1 and 64 or 36
            for i=0,n do
                local k=100*axis+i
                local t=lines[k] or grid:CreateTexture(nil,"BACKGROUND")
                lines[k]=t
                t:ClearAllPoints()
                if i*2==n then t:SetColorTexture(1,.83,0,.75) else t:SetColorTexture(1,1,1,.22) end
                if axis==1 then
                    t:SetSize(1,h); t:SetPoint("TOP",grid,"TOPLEFT",w*i/n,0)
                else
                    t:SetSize(w,1); t:SetPoint("LEFT",grid,"TOPLEFT",0,-h*i/n)
                end
            end
        end
    end
    grid:SetScript("OnSizeChanged",draw)
    draw()
end
local function urls()
    local add=ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter or ChatFrame_AddMessageEventFilter
    if not (add and EventRegistry and StaticPopupDialogs) then return false end
    StaticPopupDialogs.DUNNINGUI_COPY={
        text=L.COPY_URL,button1=CLOSE,hasEditBox=true,editBoxWidth=340,
        timeout=0,whileDead=true,hideOnEscape=true,
        OnShow=function(d,url)
            local box=d.GetEditBox and d:GetEditBox() or d.editBox
            if box then box:SetMaxLetters(0); box:SetText(url); box:SetFocus(); box:HighlightText() end
        end,
        EditBoxOnEscapePressed=function(b) b:GetParent():Hide() end
    }
    EventRegistry:RegisterCallback("SetItemRef",function(_,link)
        if not readable(link) or type(link)~="string" then return end
        local url=link:match("^addon:DunningUI:copy:([^|%c%s]+)$")
        if url and #url<=1024 then StaticPopup_Show("DUNNINGUI_COPY",nil,nil,url) end
    end,f)
    local function filter(_,_,msg,...)
        if not readable(msg) or type(msg)~="string" or msg:find("|",1,true) then return false end
        local result=msg:gsub("%S+",function(word)
            local url,tail=word:match("^(.-)([.,!?;]*)$")
            if url:match("^https?://.+") or url:match("^www%..+") or url:match("^[%w._%-]+%.%a%a+$")
                or url:match("^%d+%.%d+%.%d+%.%d+[:%d/]*$") then
                return "|cff80cfff|Haddon:DunningUI:copy:"..url.."|h["..url.."]|h|r"..tail
            end
        end)
        if result~=msg then return false,result,... end
        return false
    end
    for suffix in ("SAY YELL WHISPER WHISPER_INFORM BN_WHISPER BN_WHISPER_INFORM GUILD OFFICER PARTY PARTY_LEADER RAID RAID_LEADER RAID_WARNING INSTANCE_CHAT INSTANCE_CHAT_LEADER CHANNEL"):gmatch("%S+") do
        run("url-"..suffix,add,"CHAT_MSG_"..suffix,filter)
    end
end
local function chat()
    if not ChatFrame1 then return false end
    for i=1,NUM_CHAT_WINDOWS or 0 do
        local c=_G["ChatFrame"..i]
        if allowed(c) then
            for _,suffix in ipairs({"Background","TopLeftTexture","TopRightTexture","BottomLeftTexture","BottomRightTexture","LeftTexture","RightTexture","TopTexture","BottomTexture"}) do
                local t=_G["ChatFrame"..i.."ButtonFrame"..suffix]
                if t then t:SetAlpha(0) end
            end
        end
    end
    if db[29] then
        anchor(ChatFrame1,"BOTTOMLEFT",UIParent,"BOTTOMLEFT",35,35)
        if ChatFrame1.SetUserPlaced then ChatFrame1:SetUserPlaced(true) end
    end
end
local function mini()
    if not Minimap then return false end
    if not Minimap:GetScript("OnMouseWheel") then
        Minimap:EnableMouseWheel(true)
        Minimap:HookScript("OnMouseWheel",function(m,d)
            local max=(m.GetZoomLevels and m:GetZoomLevels() or 6)-1
            m:SetZoom(math.max(0,math.min(max,m:GetZoom()+(d>0 and 1 or -1))))
        end)
    end
    Minimap:HookScript("OnMouseUp",function(_,b)
        if b~="RightButton" or InCombatLockdown() then return end
        local t=MinimapCluster and MinimapCluster.Tracking
        local btn=t and (t.Button or t) or MiniMapTrackingButton
        if btn and btn.OpenMenu then btn:OpenMenu()
        elseif btn and btn.Click then btn:Click()
        elseif MiniMapTrackingDropDown and ToggleDropDownMenu then ToggleDropDownMenu(1,nil,MiniMapTrackingDropDown,"cursor",0,0)
        else missing.tracking=true end
    end)
    local zone=MinimapZoneTextButton or (MinimapCluster and MinimapCluster.ZoneTextButton)
    if zone and zone.HasScript and zone:HasScript("OnClick") and not zone:GetScript("OnClick") and ToggleWorldMap then
        zone:HookScript("OnClick",function() ToggleWorldMap() end)
    end
    if db[29] then
        anchor(MinimapCluster,"TOPRIGHT",UIParent,"TOPRIGHT",-4,OrderHallCommandBar and OrderHallCommandBar:IsShown() and -25 or -4)
        anchor(zone,"TOPLEFT",Minimap,"TOPLEFT",0,18)
        anchor(TimeManagerClockButton,"TOPRIGHT",Minimap,"TOPRIGHT",0,18)
        for _,k in ipairs({"MinimapZoomIn","MinimapZoomOut","MiniMapWorldMapButton"}) do
            if _G[k] then _G[k]:Hide() end
        end
    end
end
local function arrange()
    if MainActionBar and MainActionBar.ClearAllPoints then
        DunningUISeason3.position(db)
        return
    end
    if not ActionButton1 then return false end
    local previous
    for _,prefix in ipairs({"ActionButton","MultiBarBottomLeftButton","MultiBarBottomRightButton"}) do
        local first=_G[prefix..1]
        if allowed(first) then
            for i=1,12 do
                local b=_G[prefix..i]
                if allowed(b) then
                    b:SetSize(38,38)
                    if i>1 then anchor(b,"LEFT",_G[prefix..(i-1)],"RIGHT",6,0)
                    elseif previous then anchor(b,"BOTTOMLEFT",previous,"TOPLEFT",0,6)
                    else anchor(b,"BOTTOMLEFT",UIParent,"BOTTOM",-261,4) end
                end
            end
            if first:IsShown() then previous=first end
        end
    end
    if previous then
        for _,name in ipairs({"StanceBar","PossessActionBar","StanceBarFrame"}) do
            anchor(_G[name],"BOTTOMLEFT",previous,"TOPLEFT",0,6)
        end
        anchor(PetActionBar,"BOTTOMRIGHT",_G[previous:GetName():gsub("1$","12")],"TOPRIGHT",0,6)
    end
    for _,key in ipairs({"MainMenuBarBackpackButton","CharacterBag0Slot","CharacterBag1Slot","CharacterBag2Slot","CharacterBag3Slot","CharacterReagentBag0Slot"}) do
        local b=_G[key]
        if allowed(b) then b:SetScale(.9); b:SetSize(30,30) end
    end
    for _,b in pairs({PetActionBar,StanceBar,PossessActionBar,MainMenuBarVehicleLeaveButton}) do
        if allowed(b) then b:SetScale(.7) end
    end
    anchor(StatusTrackingBarManager,"BOTTOMRIGHT",UIParent,"BOTTOMRIGHT",-6,40)
    anchor(BagsBar,"BOTTOMRIGHT",UIParent,"BOTTOMRIGHT",-6,62)
    anchor(MainMenuBarVehicleLeaveButton,"BOTTOMLEFT",previous or ActionButton1,"TOPLEFT",0,44)
end
local credit="DunningUI 3.0.1 · 제작자 아즈샤라 호드 더닝 · 구글에서 ‘더닝UI’ 검색"
local known=setmetatable({},{__mode="k"})
local capButton
local function hideCaps()
    return db and not db.stock and db.showGryphons~=true
end
local function cap(obj)
    if not allowed(obj) or not obj.SetAlpha or InCombatLockdown() then return false end
    local state=known[obj]
    if not state then
        if not hideCaps() then return true end
        state={}
        known[obj]=state
        if hooksecurefunc then
            local function refresh(self)
                if state.busy or not hideCaps() or InCombatLockdown() then return end
                run("gryphon-refresh",cap,obj)
            end
            if obj.Show then pcall(hooksecurefunc,obj,"Show",refresh) end
            pcall(hooksecurefunc,obj,"SetAlpha",refresh)
        end
    end
    local a=obj.GetAlpha and obj:GetAlpha()
    if not readable(a) then return false end
    if hideCaps() then
        if a==0 then return true end
        state.old=type(a)=="number" and a or 1
        state.busy=true
        local ok,err=pcall(obj.SetAlpha,obj,0)
        state.busy=false
        if not ok then error(err) end
    elseif state.old then
        obj:SetAlpha(state.old);state.old=nil
    end
    return true
end
local function gryphons()
    if InCombatLockdown() or not db or db.stock then return end
    local left,right=false,false
    local function pair(o)
        if not allowed(o) then return end
        if o.LeftEndCap then left=cap(o.LeftEndCap) or left end
        if o.RightEndCap then right=cap(o.RightEndCap) or right end
    end
    for _,name in ipairs({"MainActionBar","MainMenuBar","MainMenuBarArtFrame"}) do
        local bar=_G[name]
        if allowed(bar) then pair(bar.EndCaps);pair(bar) end
    end
    missing.gryphons=hideCaps() and not (left and right) or nil
    if capButton then
        local ko=GetLocale()=="koKR"
        capButton:SetText((ko and "좌우 독수리  " or "Gryphons  ")..(hideCaps() and (ko and "숨김" or "Hidden") or (ko and "표시" or "Shown")))
    end
end
local function toggleCaps(show)
    if InCombatLockdown() or db.stock then return end
    db.showGryphons=show
    run("gryphons",gryphons)
end
local function style()
    local main=MainActionBar or MainMenuBarArtFrame
    if main then
        for _,key in ipairs({"BorderArt","Background"}) do
            if main[key] then main[key]:SetAlpha(0) end
        end
    end
    for _,prefix in ipairs({"ActionButton","MultiBarBottomLeftButton","MultiBarBottomRightButton","MultiBarLeftButton","MultiBarRightButton","PetActionButton","StanceButton"}) do
        for i=1,12 do
            for _,suffix in ipairs({"FloatingBG","Name"}) do
                local tex=_G[prefix..i..suffix]
                if tex then tex:SetAlpha(0) end
            end
        end
    end
end
local function xp()
    local mgr=StatusTrackingBarManager
    if not mgr or not (mgr.GetBars or mgr.bars) then return false end
    local function show()
        if InCombatLockdown() then return end
        local bars=mgr.bars or mgr:GetBars() or {}
        local visible={}
        for _,bar in pairs(bars) do
            if db[28] and bar.ShouldBeVisible and bar:ShouldBeVisible() then visible[#visible+1]=bar end
            local label=bar.OverlayFrame and bar.OverlayFrame.Text or bar.Text
            if label then label:Show() end
        end
        if db[28] then
            local order={}
            for i,v in ipairs(visible) do
                local ok,num=pcall(v.GetPriority,v)
                if not ok or not readable(num) or type(num)~="number" or num~=num then num=math.huge end
                order[v]={num,i}
            end
            table.sort(visible,function(a,b)
                local x,y=order[a],order[b]
                return x[1]<y[1] or (x[1]==y[1] and x[2]<y[2])
            end)
            for i=1,math.min(2,#visible) do
                local b=visible[i]
                b:SetSize(285,15)
                if b.StatusBar then b.StatusBar:SetSize(285,15) end
                anchor(b,"BOTTOMRIGHT",UIParent,"BOTTOMRIGHT",-6,39+16*(i-1))
            end
            anchor(BagsBar,"BOTTOMRIGHT",UIParent,"BOTTOMRIGHT",-6,40+16*math.min(2,#visible))
        end
    end
    show()
    if mgr.UpdateBarsShown then hooksecurefunc(mgr,"UpdateBarsShown",function() run("xp",show) end) end
end
local function talk()
    local t=TalkingHeadFrame
    if not t then return false end
    local function move()
        if InCombatLockdown() then return end
        anchor(t,"TOP",UIParent,"TOP",0,-18)
        if t.SetMouseClickEnabled then t:SetMouseClickEnabled(false) end
    end
    t:HookScript("OnShow",function() run("talk",move) end)
    move()
end
local function deletion()
    local found=false
    for i=1,STATICPOPUP_NUMDIALOGS or 4 do
        local d=_G["StaticPopup"..i]
        if d then
            found=true
            d:HookScript("OnShow",function(dialog)
                if InCombatLockdown() or dialog.which~="DELETE_GOOD_ITEM" or not DELETE_ITEM_CONFIRM_STRING then return end
                local dialogName=dialog.GetName and dialog:GetName()
                local box=dialog.GetEditBox and dialog:GetEditBox() or dialog.editBox or (dialogName and _G[dialogName.."EditBox"])
                if not allowed(box) or not box.SetText then return end
                local key="delete"..i
                if not installed[key] then
                    local b=CreateFrame("Button",nil,box,"UIPanelButtonTemplate")
                    b:SetSize(78,22); b:SetPoint("LEFT",box,"RIGHT",6,0); b:SetText(DELETE_ITEM_CONFIRM_STRING)
                    b:SetScript("OnClick",function()
                        if dialog.which=="DELETE_GOOD_ITEM" and not InCombatLockdown() then box:SetText(DELETE_ITEM_CONFIRM_STRING) end
                    end)
                    dialog:HookScript("OnHide",function() b:Hide() end)
                    installed[key]=b
                end
                installed[key]:Show()
            end)
        end
    end
    return found
end
local function movie(frame)
    if not frame then return false end
    frame:HookScript("OnKeyUp",function(self,key)
        if key~="ESCAPE" or InCombatLockdown() then return end
        local d=self.CloseDialog or self.closeDialog or (self==CinematicFrame and CinematicFrameCloseDialog)
        local b=d and (d.ConfirmButton or (self==CinematicFrame and CinematicFrameCloseDialogConfirmButton))
        if b and b:IsShown() and d:IsShown() and b.Click then b:Click() end
    end)
end
local mailGold
local function showMail()
    if mailGold then
        local initial=mailGold
        mailGold=nil
        local current=GetMoney and GetMoney()
        if not readable(current) or type(current)~="number" then missing["mail-balance"]=true; return end
        missing["mail-balance"]=nil
        local delta=current-initial
        if delta>0 then print("DunningUI | "..L.OPTION_20,GetCoinTextureString and GetCoinTextureString(delta) or tostring(delta).." "..L.COPPER) end
    end
end
local function mail()
    local b=OpenAllMail or (InboxFrame and InboxFrame.OpenAllMail)
    if not b then return false end
    local function start()
        local amount=GetMoney and GetMoney()
        if not mailGold and readable(amount) and type(amount)=="number" then mailGold=amount end
    end
    if b.StartOpening then hooksecurefunc(b,"StartOpening",start)
    else b:HookScript("OnClick",start) end
    if b.StopOpening then hooksecurefunc(b,"StopOpening",function() run("mail-total",showMail) end) end
end
local function boss()
    local found=false
    for i=1,MAX_BOSS_FRAMES or 5 do
        local b=_G["Boss"..i.."TargetFrame"]
        if allowed(b) then
            found=true
            if RegisterStateDriver and b.IsProtected and b:IsProtected() then RegisterStateDriver(b,"visibility","hide")
            else b:Hide() end
        end
    end
    return found
end
local function cvar(key,value)
    if C_CVar and C_CVar.GetCVar(key)~=nil then C_CVar.SetCVar(key,tostring(value)); return true end
    return false
end
local function apply()
    run("gryphons",gryphons)
    if db[18] then once("url",urls) end
    if db[10] and Minimap then once("minimap-controls",mini); once("minimap",coords,Minimap,"BOTTOM",8,false) end
    if db[14] then once("chat",chat) end
    if db[28] then once("bars",arrange) end
    if db[32] then run("frames",DunningUISeason3.position,db) end
    if db[13] then once("style",style) end
    if db[13] or db[28] then once("xp",xp) end
    if db[30] then once("raid-height",function()
        local slider=CompactUnitFrameProfilesGeneralOptionsFrameHeightSlider
        if not slider or not slider.SetMinMaxValues then return false end
        slider:SetMinMaxValues(16,72)
    end) end
    if db[31] then once("unit-effects",function()
        for _,key in ipairs({"PlayerFrameFlash","PlayerAttackBackground","PetFrameFlash","PlayerHitIndicator","PetHitIndicator","TargetFrameFlash","FocusFrameFlash"}) do
            if allowed(_G[key]) then _G[key]:SetAlpha(0) end
        end
        for _,u in pairs({PlayerFrame,PetFrame}) do
            if allowed(u) and u.UnregisterEvent then u:UnregisterEvent("UNIT_COMBAT") end
        end
    end) end
    if db[19] then once("talk",talk) end
    if db[20] then once("mail",mail) end
    if db[21] then once("delete",deletion) end
    if db[22] then once("cinematic",movie,CinematicFrame); once("movie",movie,MovieFrame) end
    if db[23] then once("boss",boss) end
    if db[24] and ChatTypeInfo and ChatTypeInfo.RAID_WARNING then ChatTypeInfo.RAID_WARNING.sticky=1 end
    if db[25] then once("bag-order",function()
        local set=C_Container and C_Container.SetInsertItemsLeftToRight or SetInsertItemsLeftToRight
        if not set then return false end
        set(true)
    end) end
    if db[26] then once("pet-sort",function()
        local sort=Enum and Enum.PetSortParameter and Enum.PetSortParameter.Rarity or LE_SORT_BY_RARITY
        if not (sort and C_PetJournal and C_PetJournal.SetPetSortParameter) then return false end
        C_PetJournal.SetPetSortParameter(sort)
    end) end
    if db[1] then
        once("min-scale",cvar,"nameplateMinScale",1)
        once("selected-scale",cvar,"nameplateSelectedScale",1)
    end
    if db[11] then
        once("damage",cvar,"floatingCombatTextCombatDamage",0)
        once("healing",cvar,"floatingCombatTextCombatHealing",0)
    end
    if db[15] then once("cast",function()
        local b=PlayerCastingBarFrame or CastingBarFrame
        if not b then return false end
        b:SetFrameStrata("FULLSCREEN_DIALOG")
    end) end
    if db[16] and WorldMapFrame then once("map",coords,WorldMapFrame,"BOTTOM",10,true) end
end
local function unitBar(frame)
    local wrapper=frame.PlayerFrameContent or frame.TargetFrameContent
    local main=wrapper and (wrapper.PlayerFrameContentMain or wrapper.TargetFrameContentMain)
    local bars=main and (main.HealthBarsContainer or main)
    return frame.healthbar or frame.healthBar or (bars and bars.HealthBar)
end
local function unitView(unit,frame)
    if not allowed(frame) then return end
    local bar=unitBar(frame)
    if not allowed(bar) then return end
    classColor(unit,bar)
    local bg=unit=="target" and TargetFrameNameBackground or unit=="focus" and FocusFrameNameBackground
    if bg and UnitIsPlayer and UnitClass then
        local player=UnitIsPlayer(unit)
        if readable(player) and player then
            local _,class=UnitClass(unit)
            if readable(class) then
                local color=RAID_CLASS_COLORS[class]
                if color then bg:SetVertexColor(color.r,color.g,color.b) end
            end
        end
    end
    if not db[27] or not bar.TextString or not bar.TextString.SetFormattedText or not UnitHealth or not UnitHealthMax then return end
    local cur,cap=UnitHealth(unit),UnitHealthMax(unit)
    if not readable(cur) or not readable(cap) or type(cur)~="number" or type(cap)~="number" or cap<=0 then return end
    local short=AbbreviateNumbers or AbbreviateLargeNumbers or tostring
    bar.TextString:SetFormattedText("%d%%   %s",math.ceil(100*cur/cap),short(cur))
end
local function plate(p)
    if not allowed(p) or not allowed(p.UnitFrame) then return end
    local frame=p.UnitFrame
    local unit=frame.unit
    if not readable(unit) then return end
    unit=unit or frame.displayedUnit
    if not readable(unit) or not unit then return end
    local bar=frame.healthBar or frame.HealthBar
    classColor(unit,bar)
    local label=frame.name or frame.Name
    if allowed(label) and not label.GetFont then label=label.Text or label.NameText end
    if allowed(label) and label.GetFont and label.SetFont and label.SetShadowOffset and label.SetText and label.SetTextColor and label.Show then
        local font=label:GetFont()
        if font then label:SetFont(font,12,"OUTLINE") end
        label:SetShadowOffset(1,-1)
        local name
        if GetUnitName then name=GetUnitName(unit,true) end
        if readable(name) and name then label:SetText(name); label:Show() end
        if UnitDetailedThreatSituation then
            local tank=UnitDetailedThreatSituation("player",unit)
            if readable(tank) then label:SetTextColor(1,tank and 0 or 1,tank and 0 or 1) end
        end
        if db[29] and frame.BuffFrame then anchor(frame.BuffFrame,"BOTTOM",label,"TOP",0,0) end
    end
    local border=allowed(bar) and (bar.border or bar.Border)
    if allowed(border) and border.SetVertexColor and UnitIsUnit then
        local target,over=UnitIsUnit(unit,"target"),UnitIsUnit(unit,"mouseover")
        if readable(target) and readable(over) then
            if target then border:SetVertexColor(1,1,1,1)
            elseif over then border:SetVertexColor(1,1,0,1)
            else border:SetVertexColor(0,0,0,0) end
        end
    end
end
local function plates()
    if db[1] and C_NamePlate and C_NamePlate.GetNamePlates then
        for _,p in ipairs(C_NamePlate.GetNamePlates()) do run("plate",plate,p) end
    end
end
local function status()
    local version,build,_,toc=GetBuildInfo()
    print(credit)
    print("DunningUI Season 3 v3.0.1",version,build,toc)
    local function list(label,t)
        local names={}
        for k in pairs(t) do names[#names+1]=k end
        table.sort(names)
        print(label,#names>0 and table.concat(names,", ") or "-")
    end
    print(M.summary(db))
    list(L.READY,installed)
    list(L.PENDING,missing)
    list(L.ERRORS,errors)
end
local function reload()
    if not InCombatLockdown() then
        local fn=C_UI and C_UI.Reload or ReloadUI
        if fn then fn() end
    end
end

local function units()
    if not db[15] then return end
    for _,unit in ipairs({"player","target","focus"}) do
        local frame = ({player=PlayerFrame,target=TargetFrame,focus=FocusFrame})[unit]
        run("unit-"..unit,unitView,unit,frame)
    end
end
local function layout()
    if db[10] and Minimap then once("minimap",coords,Minimap,"BOTTOM",8,false) end
    run("features",apply)
    if db[14] then
        for i=1,NUM_CHAT_WINDOWS or 0 do
            local chat = _G["ChatFrame"..i]
            if chat then chat:SetClampRectInsets(-35,35,35,-35) end
        end
    end
    if db[13] then
        for _,prefix in ipairs({"ActionButton","MultiBarBottomLeftButton","MultiBarBottomRightButton"}) do
            for i=1,12 do
                local name = _G[prefix..i.."Name"]
                if name then name:SetAlpha(0) end
            end
        end
    end
    if db[12] then
        for _,name in ipairs({"MicroMenu","BagsBar","StatusTrackingBarManager"}) do
            local bar = _G[name]
            if bar then
                local previousAlpha
                local function fade()
                    if not InCombatLockdown() and allowed(bar) and bar.IsMouseOver and bar.SetAlpha then
                        local alpha=bar:IsMouseOver() and 1 or 0
                        if previousAlpha~=alpha then bar:SetAlpha(alpha); previousAlpha=alpha end
                    end
                end
                fade()
                local watcher = CreateFrame("Frame",nil,bar)
                local t=0
                watcher:SetScript("OnUpdate",function(_,dt)
                    t=t+dt
                    if t>0.15 then t=0; fade() end
                end)
            end
        end
    end
    if db[2] and UIErrorsFrame then UIErrorsFrame:UnregisterEvent("UI_ERROR_MESSAGE") end
    if db[7] and WorldFrame and MouselookStop then
        WorldFrame:HookScript("OnMouseUp",function(_,button)
            if button=="RightButton" and InCombatLockdown() and (not IsMouselooking or IsMouselooking()) then MouselookStop() end
        end)
    end
end
local function repair()
    if IsShiftKeyDown() then return end
    if not (db[3] or db[4]) then return end
    if not (CanMerchantRepair and GetRepairAllCost and RepairAllItems) then missing.repair=true; return end
    missing.repair=nil
    if CanMerchantRepair() then
        local cost,can = GetRepairAllCost()
        if readable(can) and readable(cost) and can and type(cost)=="number" and cost>0 then
            local limit
            if db[4] then
                if IsInGuild and CanGuildBankRepair and GetGuildBankWithdrawMoney then
                    missing["guild-repair"]=nil
                    if IsInGuild() and CanGuildBankRepair() then limit=GetGuildBankWithdrawMoney() end
                else
                    missing["guild-repair"]=true
                    return
                end
            end
            if not readable(limit) then return end
            if type(limit)=="number" and (limit==-1 or limit>=cost) then RepairAllItems(true)
            elseif db[3] and GetMoney then
                local balance=GetMoney()
                if readable(balance) and type(balance)=="number" and balance>=cost then RepairAllItems(false) end
            end
        end
    end
end
local function merchant()
    if IsShiftKeyDown() then return end
    run("repair",repair)
    local m = C_MerchantFrame
    if db[5] and (not m or not m.SellAllJunkItems) then missing.sell=true end
    if db[5] and m and m.SellAllJunkItems and (not m.IsSellAllJunkEnabled or m.IsSellAllJunkEnabled()) then
        local count=m.GetNumJunkItems and m.GetNumJunkItems()
        m.SellAllJunkItems()
        if readable(count) and type(count)=="number" and count>0 then print("DunningUI | "..L.SELL_REQUEST,count) end
    end
end
local function logger()
    if not LoggingCombat or (not db[17] and not ownedLog) then return end
    local _,kind = IsInInstance()
    if db[17] and kind=="raid" then
        if not LoggingCombat() then LoggingCombat(true); ownedLog=true end
    elseif ownedLog then LoggingCombat(false); ownedLog=nil end
end
local options = {
    {1,L.OPTION_1},{15,L.OPTION_15},
    {10,L.OPTION_10},{16,L.OPTION_16},{13,L.OPTION_13},
    {12,L.OPTION_12},{14,L.OPTION_14},
    {2,L.OPTION_2},{11,L.OPTION_11},
    {7,L.OPTION_7},{9,L.OPTION_9},{17,L.OPTION_17},
    {3,L.OPTION_3},{4,L.OPTION_4},{5,L.OPTION_5},{8,L.OPTION_8}
}
local extras={
    {18,L.OPTION_18},{19,L.OPTION_19},{20,L.OPTION_20},
    {21,L.OPTION_21},{22,L.OPTION_22},{23,L.OPTION_23},
    {24,L.OPTION_24},{25,L.OPTION_25},
    {26,L.OPTION_26},{27,L.OPTION_27},
    {28,L.OPTION_28},{29,L.OPTION_29},
    {30,L.OPTION_30},{31,L.OPTION_31},{32,L.OPTION_32}
}
local function settings()
    panel=CreateFrame("Frame",nil,UIParent)
    panel:Hide()
    local function label(p,x,y,w,t)
        local a=p:CreateFontString(nil,"ARTWORK","GameFontNormal")
        a:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
        if a.SetWidth then a:SetWidth(w); a:SetJustifyH("LEFT"); a:SetWordWrap(true) end
        a:SetText(t)
        return a
    end
    local function btn(p,x,y,w,t,fn)
        local b=CreateFrame("Button",nil,p,"UIPanelButtonTemplate")
        b:SetSize(w,26); b:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
        b:SetText(t)
        b:SetScript("OnClick",function(self) run("menu",fn,self) end)
        return b
    end
    local header=label(panel,14,12,500,"")
    local note=label(panel,14,42,500,L.HINT)
    local pages,tabs={},{}
    local selected
    local function update()
        header:SetText("DunningUI 3.0.1   |   "..M.summary(db))
    end
    local function choose(i)
        selected=nil
        update()
        for k,p in ipairs(pages) do
            p:SetShown(k==i)
            if tabs[k].SetEnabled then tabs[k]:SetEnabled(k~=i) end
        end
        note:SetText(i==3 and L.CHOOSE or i==4 and L.STEP or i==5 and L.RESULT or L.HINT)
    end
    for i,title in ipairs({L.GENERAL,L.EXTRAS,L.PROFILETAB,L.LAYOUT,L.DIAG}) do
        local page=CreateFrame("Frame",nil,panel)
        page:SetAllPoints(panel)
        pages[i]=page
        if i~=1 then page:Hide() end
        tabs[i]=btn(panel,12+(i-1)*101,78,99,title,function() choose(i) end)
    end
    update()
    if tabs[1].Disable then tabs[1]:Disable() end
    for n,items in ipairs({options,extras}) do
        local page=pages[n]
        for i,opt in ipairs(items) do
            local key=opt[1]
            local b=CreateFrame("CheckButton",nil,page,"UICheckButtonTemplate")
            b:SetPoint("TOPLEFT",14+((i-1)%2)*248,-108-math.floor((i-1)/2)*34)
            local a=b:CreateFontString(nil,"OVERLAY","GameFontHighlight")
            a:SetPoint("LEFT",b,"RIGHT",2,0)
            if a.SetWidth then a:SetWidth(211);a:SetJustifyH("LEFT");a:SetWordWrap(true) end
            a:SetText(opt[2]);b:SetChecked(not not db[key])
            if db.stock and b.Disable then b:Disable() end
            b:SetScript("OnClick",function(self)
                if db.stock or InCombatLockdown() then self:SetChecked(not not db[key]);return end
                db[key]=not not self:GetChecked()
                if key==11 and C_CVar then
                    for _,var in ipairs({"floatingCombatTextCombatDamage","floatingCombatTextCombatHealing"}) do
                        run(var,cvar,var,db[key] and 0 or 1)
                    end
                end
                update()
            end)
        end
    end
    local p=pages[3]
    local function command(cmd) SlashCmdList.DUNNINGUI(cmd) end
    local function pick(cmd,name)
        selected=cmd
        note:SetText(name.."   →   "..L.APPLY)
    end
    for i,entry in ipairs({{"classic",L.CLASSIC},{"stock",L.STOCK},{"restore",L.RESTORE},{"save",L.SAVE},{"custom",L.CUSTOM},{"undo",L.UNDO},{"initial",L.INITIAL}}) do
        local cmd,name=entry[1],entry[2]
        local b=btn(p,16+((i-1)%2)*247,120+math.floor((i-1)/2)*45,233,name,function() pick(cmd,name) end)
        if b.SetEnabled then
            local st=DunningUIBeta2
            local disable=(cmd=="save" or cmd=="stock") and db.stock
                or cmd=="restore" and not (db.stock and st.resume or db.beforeS3)
                or cmd=="custom" and not st.custom or cmd=="undo" and not st.undo
            b:SetEnabled(not disable)
            if cmd=="custom" then p.customButton=b end
        end
    end
    btn(p,16,316,230,L.APPLY,function()
        if not selected or InCombatLockdown() then return end
        command(selected)
        if selected=="save" and not db.stock then
            if p.customButton then p.customButton:SetEnabled(true) end
            note:SetText(L.SAVED)
        end
        selected=nil
    end)
    btn(p,263,316,230,L.CANCEL,function() choose(3) end)
    local values={db.gap or 95,db.rise or 0,db.size or 38,db.spacing or 6}
    local amounts={}
    local function adjust(i,d,lo,hi)
        values[i]=math.max(lo,math.min(hi,values[i]+d*(IsShiftKeyDown() and 10 or 1)))
        amounts[i]:SetText(tostring(values[i]))
    end
    for i,r in ipairs({{L.GAP,0,240},{L.RISE,-160,160},{L.SIZE,26,56},{L.SPACE,0,24}}) do
        local y=116+(i-1)*38
        label(pages[4],16,y+6,240,r[1])
        amounts[i]=label(pages[4],327,y+6,60,tostring(values[i]))
        btn(pages[4],264,y,48,"-",function() adjust(i,-1,r[2],r[3]) end)
        btn(pages[4],383,y,48,"+",function() adjust(i,1,r[2],r[3]) end)
    end
    btn(pages[4],16,278,232,L.SETFRAMES,function() command("frames "..values[1].." "..values[2]) end)
    btn(pages[4],263,278,232,L.SETBARS,function() command("bars "..values[3].." "..values[4]) end)
    btn(pages[4],16,320,232,L.GRID,function() SlashCmdList.DUNNINGALIGN() end)
    btn(pages[4],263,320,232,L.EDIT,function() command("edit") end)
    local report=label(pages[5],16,222,480,"")
    local function count(t) local n=0;for _ in pairs(t) do n=n+1 end;return n end
    for i,it in ipairs({{"status",L.STATUS},{"errors",L.ERRORS},{"perf",L.PERF},{"log",L.LOG}}) do
        local cmd=it[1]
        btn(pages[5],16+((i-1)%2)*247,120+math.floor((i-1)/2)*42,232,it[2],function()
            if cmd=="log" then SlashCmdList.DUNNINGLOG() else command(cmd) end
            if cmd=="status" then
                report:SetText(L.READY.." "..count(installed).."\n"..L.PENDING.." "..count(missing).."\n"..L.ERRORS.." "..count(errors))
            elseif cmd=="errors" then
                local t=DunningUIBeta2.errors
                local r=t[#t]
                report:SetText(L.ERRORS.." "..#t..(r and ("\n"..r.key.." × "..r.count.."  "..r.time) or ""))
            elseif cmd=="log" then report:SetText(L.LOG.."  "..(LoggingCombat and LoggingCombat() and L.ON or L.OFF))
            else report:SetText(L.RESULT) end
        end)
    end
    label(pages[5],16,333,490,credit)
    capButton=btn(panel,232,390,263,GetLocale()=="koKR" and "좌우 독수리" or "Gryphons",function() toggleCaps(hideCaps()) end)
    if db.stock and capButton.Disable then capButton:Disable() end
    btn(panel,16,390,204,L.RELOAD,reload)
    label(panel,16,431,490,L.PROFILE)
    label(panel,16,466,490,L.TIP)
    panel:SetScript("OnHide",function() selected=nil end)
    panel:SetScript("OnShow",function() choose(db.stock and 3 or 1) end)
    category=Settings.RegisterCanvasLayoutCategory(panel,"DunningUI")
    Settings.RegisterAddOnCategory(category)
end

local function event(_,e,arg)
    if e=="PLAYER_LOGIN" then
        if type(DunningVariables)~="table" then
            DunningVariables={[0]=1.40,[1]=true,[10]=true,[15]=true,[16]=true}
        end
        db=DunningVariables
        for _,key in ipairs({16,18,19,20,21,24}) do if db[key]==nil then db[key]=true end end
        M.init(db)
        SLASH_DUNNINGALIGN1="/align"
        SlashCmdList.DUNNINGALIGN=function() run("align",align) end
        SLASH_DUNNINGRELOAD1="/rl"
        SlashCmdList.DUNNINGRELOAD=reload
        run("settings",settings)
        SLASH_DUNNINGUI1="/dui"
        SlashCmdList.DUNNINGUI=function(msg)
            msg=(msg or ""):lower():match("^%s*(.-)%s*$")
            if msg=="gryphon hide" then toggleCaps(false);return end
            if msg=="gryphon show" then toggleCaps(true);return end
            if msg~="" and msg~="edit" and msg~="status" then
                run("control",M.command,db,msg,reload)
            elseif msg=="edit" and not InCombatLockdown() and ShowUIPanel and EditModeManagerFrame then
                ShowUIPanel(EditModeManagerFrame)
            elseif msg=="status" or not category then
                status()
            elseif not InCombatLockdown() then Settings.OpenToCategory(category:GetID()) end
        end
        SLASH_DUNNINGLOG1="/dl"
        SlashCmdList.DUNNINGLOG=function() print(L.LOG,LoggingCombat and LoggingCombat() and L.ON or L.OFF) end
        if db.stock then return end
        if not InCombatLockdown() then run("layout",layout) else f.pending=true end
        return
    end
    if not db or db.stock then return end
    if e=="MAIL_CLOSED" then showMail(); return end
    if InCombatLockdown() then return end
    if e=="UI_SCALE_CHANGED" or e=="DISPLAY_SIZE_CHANGED" or e=="EDIT_MODE_LAYOUTS_UPDATED" then
        run("gryphons",gryphons)
        if db[28] or db[32] then run("position",DunningUISeason3.position,db) end
        return
    end
    if e=="ADDON_LOADED" then
        if readable(arg) and type(arg)=="string" and arg:match("^Blizzard_") then apply() end
        return
    end
    if e=="UNIT_HEALTH" or e=="UNIT_MAXHEALTH" then
        if db[15] and db[27] and readable(arg) and (arg=="player" or arg=="target" or arg=="focus") then
            unitView(arg,({player=PlayerFrame,target=TargetFrame,focus=FocusFrame})[arg])
        end
        return
    end
    if e=="UPDATE_MOUSEOVER_UNIT" or e=="UNIT_THREAT_SITUATION_UPDATE" then plates(); return end
    if e=="PLAYER_REGEN_ENABLED" or e=="PLAYER_ENTERING_WORLD" then
        if f.pending then f.pending=nil; run("layout",layout) end
        run("features",apply); if db[28] and not db[32] then run("position",DunningUISeason3.position,db) end; run("log",logger); run("plates",plates)
        units()
    elseif e=="PLAYER_TARGET_CHANGED" or e=="PLAYER_FOCUS_CHANGED" then units(); plates()
    elseif e=="NAME_PLATE_UNIT_ADDED" and db[1] and C_NamePlate then
        if readable(arg) and C_NamePlate.GetNamePlateForUnit then plate(C_NamePlate.GetNamePlateForUnit(arg,false)) end
    elseif e=="MERCHANT_SHOW" then merchant()
    elseif e=="LOOT_OPENED" then
        if db[9] and readable(arg) and (arg==true or arg==1) then
            if not GetNumLootItems or not LootSlot then missing.loot=true; return end
            local count=GetNumLootItems()
            if not readable(count) or type(count)~="number" then return end
            missing.loot=nil
            for i=count,1,-1 do LootSlot(i) end
        end
    elseif e=="BANKFRAME_OPENED" or e=="AUCTION_HOUSE_SHOW" or e=="GUILDBANKFRAME_OPENED" or e=="VOID_STORAGE_OPEN" or e=="SCRAPPING_MACHINE_SHOW" then
        if OpenAllBags then OpenAllBags() end
    elseif db[8] and not IsShiftKeyDown() then
        if e=="QUEST_DETAIL" then
            if QuestGetAutoAccept and QuestGetAutoAccept() then
                if CloseQuest then CloseQuest() end
            elseif AcceptQuest then AcceptQuest() end
        elseif e=="QUEST_ACCEPT_CONFIRM" and ConfirmAcceptQuest then
            ConfirmAcceptQuest()
            if StaticPopup_Hide then StaticPopup_Hide("QUEST_ACCEPT_CONFIRM") end
        elseif e=="QUEST_PROGRESS" then
            if not IsQuestCompletable or not CompleteQuest then missing["quest-progress"]=true; return end
            missing["quest-progress"]=nil
            local ready=IsQuestCompletable()
            if readable(ready) and ready then CompleteQuest() end
        elseif e=="QUEST_COMPLETE" then
            if not GetNumQuestChoices or not GetQuestReward then missing["quest-reward"]=true; return end
            missing["quest-reward"]=nil
            local n=GetNumQuestChoices()
            if readable(n) and (n==0 or n==1) then GetQuestReward(n) end
        end
    end
end
f:SetScript("OnEvent",function(self,e,...) run(e,event,self,e,...) end)
for _,e in ipairs({"UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED","EDIT_MODE_LAYOUTS_UPDATED","PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","MERCHANT_SHOW",
    "LOOT_OPENED","QUEST_DETAIL","QUEST_PROGRESS","QUEST_COMPLETE","BANKFRAME_OPENED",
    "AUCTION_HOUSE_SHOW","GUILDBANKFRAME_OPENED","PLAYER_TARGET_CHANGED","PLAYER_FOCUS_CHANGED",
    "NAME_PLATE_UNIT_ADDED","ADDON_LOADED","UPDATE_MOUSEOVER_UNIT","UNIT_THREAT_SITUATION_UPDATE","MAIL_CLOSED",
    "UNIT_HEALTH","UNIT_MAXHEALTH","QUEST_ACCEPT_CONFIRM","VOID_STORAGE_OPEN","SCRAPPING_MACHINE_SHOW"}) do
    if C_EventUtils and C_EventUtils.IsEventValid and not C_EventUtils.IsEventValid(e) then missing[e]=true
    elseif (e=="UNIT_HEALTH" or e=="UNIT_MAXHEALTH") and f.RegisterUnitEvent then
        run(e,f.RegisterUnitEvent,f,e,"player","target","focus")
    else run(e,f.RegisterEvent,f,e) end
end
