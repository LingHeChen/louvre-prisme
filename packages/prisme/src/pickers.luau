--!strict
-- Calendar arithmetic is independent of the user's locale, time zone and wall clock.
local ui = require("ui")
local base = require("./base")
local actions = require("./actions")
local Pickers = {}

local lengths = {31,28,31,30,31,30,31,31,30,31,30,31}
local function monthDays(y:number,m:number):number
    if m==2 and y%4==0 and (y%100~=0 or y%400==0) then return 29 end
    return lengths[m]
end

local function date(s:string):(number,number,number)
    local a,b,c = string.match(s,"^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
    local y,m,d = tonumber(a) or 0,tonumber(b) or 0,tonumber(c) or 0
    assert(y>=1 and m>=1 and m<=12 and d>=1 and d<=monthDays(y,m),"prisme.DatePicker expects a valid YYYY-MM-DD")
    return y,m,d
end

local function time(s:string):(number,number)
    local a,b = string.match(s,"^(%d%d):(%d%d)$")
    local h,m = tonumber(a) or 24,tonumber(b) or 60
    assert(h<24 and m<60,"prisme.TimePicker expects 24-hour HH:MM")
    return h,m
end

local function unit(p:any,key:string,name:string,show:()->string,advance:(number)->string):ui.Node
    local w:number = p.width or 220
    assert(w>=164,"prisme: picker width must be >= 164")
    local function arrow(delta:number):ui.Node
        local plus = delta>0
        return actions.IconButton{id=base.id(p,key..(if plus then ".plus" else ".minus")),
            icon=if plus then "plus" else "minus",label=(if plus then "增加" else "减少")..name,
            height=44,variant="soft",disabled=ui.binding(function()
                return base.read(p.disabled)==true or advance(delta)==p.model:get()
            end),onClick=function() base.set(p,advance(delta)) end}
    end
    return ui.Row{style={width=w,align_items="center"},arrow(-1),
        ui.Row{style={width=w-88,justify_content="center"},
            ui.Text{id=base.id(p,key..".value"),text=ui.binding(show),style={font_size=16,font_weight=580}}},
        arrow(1)}
end

function Pickers.DatePicker(p:any):ui.Node
    base.requireModel(p,"DatePicker")
    date(p.model:get())
    local function adjust(part:string,delta:number):string
        local y,m,d = date(p.model:get())
        if part=="year" then
            y=math.clamp(y+delta,1,9999)
        elseif part=="month" then
            local offset=math.clamp((y-1)*12+(m-1)+delta,0,9999*12-1)
            y,m=math.floor(offset/12)+1,offset%12+1
        else
            d=math.clamp(d+delta,1,monthDays(y,m))
        end
        d=math.min(d,monthDays(y,m))
        return string.format("%04d-%02d-%02d",y,m,d)
    end
    local function part(key:string,name:string,a:number,b:number):ui.Node
        return unit(p,key,name,function() return string.sub(p.model:get(),a,b).." "..name end,
            function(delta) return adjust(key,delta) end)
    end
    return ui.Column{id=p.id,gap=4,part("year","年",1,4),part("month","月",6,7),part("day","日",9,10)}
end

function Pickers.TimePicker(p:any):ui.Node
    base.requireModel(p,"TimePicker")
    local step:number = p.minuteStep or 1
    assert(step>=1 and step<60 and step%1==0 and 60%step==0,"prisme.TimePicker minuteStep must divide 60")
    time(p.model:get())
    local function advance(delta:number):string
        local h,m = time(p.model:get())
        local total = (h*60+m+delta)%1440
        return string.format("%02d:%02d",math.floor(total/60),total%60)
    end
    return ui.Column{id=p.id,gap=4,
        unit(p,"hour","时",function() return string.sub(p.model:get(),1,2).." 时" end,
            function(delta) return advance(delta*60) end),
        unit(p,"minute","分",function() return string.sub(p.model:get(),4,5).." 分" end,
            function(delta) return advance(delta*step) end)}
end

return table.freeze(Pickers)
