local M=DunningUISeason3
local state
local pending={}
local function copy(src)
    local t={}
    for i=0,32 do t[i]=src[i] end
    for _,k in ipairs({"gap","rise","size","spacing","stock"}) do t[k]=src[k] end
    if type(src.beforeS3)=="table" then
        t.beforeS3={}
        for _,i in ipairs({13,15,28,32}) do t.beforeS3[i]=src.beforeS3[i] end
    end
    return t
end
local function restore(db,src)
    local t=copy(src)
    for i=0,32 do db[i]=t[i] end
    for _,k in ipairs({"gap","rise","size","spacing","stock","beforeS3"}) do db[k]=t[k] end
end
local function log(key,why)
    if issecretvalue and issecretvalue(why) then why="protected" end
    local text=type(why)=="string" and why:sub(1,220) or "unknown"
    local list=state and state.errors or pending
    local now=date and date("%Y-%m-%d %H:%M:%S") or "session"
    for _,r in ipairs(list) do
        if r.key==key and r.text==text then r.count=r.count+1;r.time=now;return end
    end
    if #list>=40 then table.remove(list,1) end
    list[#list+1]={key=key,text=text,count=1,time=now}
end
function M.record(k,v) pcall(log,k,v) end
function M.init(db)
    if type(DunningUIBeta2)~="table" then DunningUIBeta2={} end
    state=DunningUIBeta2
    if type(state.errors)~="table" then state.errors={} end
    local clean={}
    for i=1,math.min(40,#state.errors) do
        local r=state.errors[i]
        if type(r)=="table" and type(r.key)=="string" and type(r.text)=="string" and type(r.count)=="number" and type(r.time)=="string" then clean[#clean+1]=r end
    end
    state.errors=clean
    for _,r in ipairs(pending) do M.record(r.key,r.text) end
    pending={}
    if not state.initial then state.initial=copy(db) end
end
function M.mode(db)
    if db.stock then return "Blizzard" end
    if db[32] and db[28] then return "Classic" end
    if db[32] or db[28] then return "Hybrid" end
    return "Custom"
end
function M.summary(db)
    return string.format("%s   ·   %s %s   ·   %s %s",M.mode(db),"Bars",db[28] and "ON" or "OFF","Frames",db[32] and "ON" or "OFF")
end
local function measure()
    local u=C_AddOns and C_AddOns.UpdateAddOnMemoryUsage or UpdateAddOnMemoryUsage
    local r=C_AddOns and C_AddOns.GetAddOnMemoryUsage or GetAddOnMemoryUsage
    if u then pcall(u) end
    local function read(fn,...)
        if not fn then return end
        local ok,x=pcall(fn,...)
        if ok and not (issecretvalue and issecretvalue(x)) and type(x)=="number" then return x end
    end
    local profile=C_CVar and read(function() return tonumber(C_CVar.GetCVar("scriptProfile")) end)
    local cpu
    if profile==1 and UpdateAddOnCPUUsage and GetAddOnCPUUsage then
        pcall(UpdateAddOnCPUUsage);cpu=read(GetAddOnCPUUsage,"DunningUI")
    end
    return read(r,"DunningUI"),read(GetFramerate),cpu
end
local function fmt(v) return v and string.format("%.1f",v) or "N/A" end
local busy=false
function M.sample()
    if busy or InCombatLockdown() then return end
    local mem,fps,cpu=measure()
    print("DunningUI",fmt(mem).." KiB",fmt(fps).." FPS",fmt(cpu).." CPU ms")
    if not (C_Timer and C_Timer.After and GetTime) then return end
    busy=true
    local start=GetTime()
    local count,total,low=0,0,nil
    local function step()
        if InCombatLockdown() then busy=false;print("DunningUI: sample stopped (combat)");return end
        local v=GetFramerate and GetFramerate()
        if type(v)=="number" then count=count+1;total=total+v;low=math.min(low or v,v) end
        if GetTime()-start<9.95 then C_Timer.After(1,step);return end
        busy=false
        local last,_,endcpu=measure()
        local elapsed=GetTime()-start
        print("DunningUI FPS avg/min",fmt(count>0 and total/count),fmt(low),"KiB delta",fmt(last and mem and last-mem),"CPU ms/s",fmt(cpu and endcpu and (endcpu-cpu)/elapsed))
    end
    C_Timer.After(1,step)
end
function M.command(db,msg,reload)
    if msg=="errors" then
        print("DunningUI 3.0.1",#state.errors)
        for _,r in ipairs(state.errors) do print(r.time,r.key,r.count,r.text) end
        return
    end
    if InCombatLockdown() then print("DunningUI: combat");return end
    if msg=="perf" then return M.sample() end
    if msg=="save" then
        if not db.stock then state.custom=copy(db);print("DunningUI: saved") end
        return
    end
    local before=copy(db)
    if msg=="custom" or msg=="undo" or msg=="initial" then
        local target=state[msg]
        if not target then print("DunningUI: no snapshot");return end
        restore(db,target)
    elseif msg=="stock" then
        if db.stock then return end
        state.resume=copy(db)
        db.stock=true
    elseif msg=="restore" and db.stock and state.resume then
        restore(db,state.resume)
    elseif msg=="classic" or msg=="restore" then
        if msg=="restore" and not db.beforeS3 then print("DunningUI: no preset");return end
        db.stock=nil
        M.preset(db,msg=="classic",function() end)
    else
        local x,y=msg:match("^frames (%d+) (%-?%d+)$")
        local size,gap=msg:match("^bars (%d+) (%d+)$")
        if x and tonumber(x)<=240 and math.abs(tonumber(y))<=160 then
            db.gap=tonumber(x);db.rise=tonumber(y);db[32]=true
        elseif size and tonumber(size)>=26 and tonumber(size)<=56 and tonumber(gap)<=24 then
            db.size=tonumber(size);db.spacing=tonumber(gap);db[28]=true
        else print("/dui frames 95 0  |  /dui bars 38 6");return end
        db.stock=nil
    end
    state.undo=before
    reload()
end
