local M={}
DunningUISeason3=M
local keys={13,15,28,32}
local function available(o)
    return o and not (o.IsForbidden and o:IsForbidden()) and o.SetPoint and o.ClearAllPoints
end
function M.position(db)
    if db.stock or InCombatLockdown() then return end
    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
    if not UIParent or not UIParent.GetWidth then return end
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    if w<620 or h<400 then return end
    local function place(o,point,x,y)
        if not available(o) then return end
        local scale=1
        if o.GetEffectiveScale and UIParent.GetEffectiveScale then
            scale=UIParent:GetEffectiveScale()/o:GetEffectiveScale()
        end
        if o.GetPoint then
            local a,b,c,d,e=o:GetPoint(1)
            if a==point and b==UIParent and c=="BOTTOM" and d and e and math.abs(d-x*scale)<.5 and math.abs(e-y*scale)<.5 then return end
        end
        o:ClearAllPoints()
        o:SetPoint(point,UIParent,"BOTTOM",x*scale,y*scale)
    end
    local y=math.min(h*.42,math.max(176,h*.265))
    local bottom=6
    if db[28] and available(MainActionBar) then
        for _,name in ipairs({"MainActionBar","MultiBarBottomLeft","MultiBarBottomRight"}) do
            local bar=_G[name]
            if available(bar) and bar:IsShown() then
                if db.size and bar.SetScale then
                    local btn=bar.actionButtons and bar.actionButtons[1]
                    if not btn then
                        local first=({MainActionBar="ActionButton1",MultiBarBottomLeft="MultiBarBottomLeftButton1",MultiBarBottomRight="MultiBarBottomRightButton1"})[name]
                        btn=_G[first]
                    end
                    if btn and btn.GetWidth and btn:GetWidth()>0 then
                        local target=db.size/btn:GetWidth()
                        if bar.GetScale and bar.GetEffectiveScale and UIParent.GetEffectiveScale then
                            target=target*bar:GetScale()*UIParent:GetEffectiveScale()/bar:GetEffectiveScale()
                        end
                        if not bar.GetScale or math.abs(bar:GetScale()-target)>.001 then bar:SetScale(target) end
                    end
                end
                place(bar,"BOTTOM",0,bottom)
                local scale=bar.GetEffectiveScale and UIParent.GetEffectiveScale and bar:GetEffectiveScale()/UIParent:GetEffectiveScale() or 1
                bottom=bottom+math.max(db.size or 38,bar:GetHeight()*scale)+(db.spacing or 6)
            end
        end
    end
    if db[32] and available(PlayerFrame) and available(TargetFrame) then
        local half=0
        for _,o in ipairs({PlayerFrame,TargetFrame}) do
            local scale=o.GetEffectiveScale and UIParent.GetEffectiveScale and o:GetEffectiveScale()/UIParent:GetEffectiveScale() or 1
            half=math.max(half,(o.GetHeight and o:GetHeight() or 100)*scale*.5)
        end
        y=math.max(y+(db.rise or 0),bottom+half+6)
        local gap=math.min(db.gap or math.min(95,w*.06),math.max(0,w*.5-245))
        place(PlayerFrame,"RIGHT",-gap,y)
        place(TargetFrame,"LEFT",gap,y)
    end
end
function M.preset(db,enable,reload)
    if InCombatLockdown() then return end
    if enable then
        if type(db.beforeS3)~="table" then
            db.beforeS3={}
            for _,k in ipairs(keys) do db.beforeS3[k]=db[k] end
        end
        for _,k in ipairs(keys) do db[k]=true end
    elseif type(db.beforeS3)=="table" then
        for _,k in ipairs(keys) do db[k]=db.beforeS3[k] end
        db.beforeS3=nil
    else return end
    reload()
end
function M.perf()
    if InCombatLockdown() then return end
    local update=C_AddOns and C_AddOns.UpdateAddOnMemoryUsage or UpdateAddOnMemoryUsage
    local read=C_AddOns and C_AddOns.GetAddOnMemoryUsage or GetAddOnMemoryUsage
    if update then update() end
    local kb=read and read("DunningUI")
    local fps=GetFramerate and GetFramerate()
    print("DunningUI",type(kb)=="number" and string.format("%.1f KiB",kb) or "KiB N/A",
        type(fps)=="number" and string.format("%.1f FPS",fps) or "FPS N/A")
end
