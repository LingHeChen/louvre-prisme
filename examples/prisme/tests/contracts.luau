--!strict
local ui = require("ui")
local old = ui.tokens()
local P = require("prisme")
assert(ui.tokens()==old, "Import changed the active theme")

local function luminance(hex:string):number
    local function component(i:number):number
        local s=assert(tonumber(hex:sub(i,i+1),16))/255
        return if s<=0.04045 then s/12.92 else ((s+0.055)/1.055)^2.4
    end
    return component(2)*0.2126 + component(4)*0.7152 + component(6)*0.0722
end
local function contrast(hex1:string,hex2:string,minimum:number)
    local a,b=luminance(hex1),luminance(hex2)
    local ratio=(math.max(a,b)+0.05)/(math.min(a,b)+0.05)
    assert(ratio>=minimum,string.format("%s on %s has only %.2f:1 contrast",hex1,hex2,ratio))
end

local schemes:{P.Scheme}={"outremer","grenat","malachite"}
local modes:{P.Mode}={"light","dark"}
for _,scheme in ipairs(schemes) do
    for _,mode in ipairs(modes) do
        local tokens=P.palette{mode=mode, scheme=scheme}
        assert(table.isfrozen(tokens) and tokens.mode==mode)
        for _,surface in ipairs({tokens.background,tokens.surface}) do
            contrast(tokens.text,surface,4.5)
            contrast(tokens.muted,surface,4.5)
            contrast(tokens.accent,surface,4.5)
            contrast(tokens.focus,surface,3)
        end
        contrast(tokens.accent,tokens.soft,4.5)
        for _,paint in ipairs({tokens.accent,tokens.hover,tokens.pressed}) do
            contrast(tokens.onAccent,paint,4.5)
        end
    end
end
assert(ui.tokens()==old,"Reading palettes changed the theme")
P.theme{mode="dark",scheme="grenat"}
assert(ui.tokens().accent==P.palette{mode="dark",scheme="grenat"}.accent)
P.theme()
assert(table.isfrozen(P.icons) and table.isfrozen(P.typeScale))
for _,name in ipairs(P.icons) do
    P.Icon{name=name}
end

local function reject(fn:()->())
    local ok=pcall(fn)
    assert(not ok,"Invalid properties must be rejected")
end
local text=ui.state("first")
local n=ui.state(1)
local active=ui.state(false)
reject(function() P.Stepper{id="bad",model=n,step=0} end)
reject(function() P.Progress{value=4,min=4,max=4} end)
reject(function() P.Pagination{id="bad",model=n,pages=0} end)
reject(function() P.Sparkline{values={0}} end)
reject(function() P.Icon{name="check",solid=true} end)
reject(function() P.Tabs{id="dup",model=text,items={{key="x",text="X"},{key="x",text="Y"}}} end)
reject(function() P.RadioGroup{id="blank",model=text,items={{key="",text="X"}}} end)
reject(function() P.Select{id="empty",model=text,expanded=active,items={}} end)

-- Breakpoints use the available content width after insets, not a device name.
local width=ui.state(602)
local inset=ui.state(3)
local bounds:P.Viewport={width=width,height=390,insets={left=inset,top=22,bottom=8}}
local narrow=P.layout(bounds)
assert(narrow.size=="compact" and narrow.width==599 and narrow.height==360 and narrow.landscape)
inset:set(2)
assert(P.layout(bounds).size=="regular")
width:set(962)
assert(P.layout(bounds).size=="expanded")
assert(P.layout{width=23,height=2,insets={left=42,right=21,top=3}}.width==0)
assert(#P.icons==48,"Review icon name and documentation counts")
reject(function() P.layout{width=-1} end)
reject(function() P.layout{width=414,regularAt=800,expandedAt=600} end)
reject(function() P.AutoGrid{width=250,minWidth=0} end)
reject(function() P.TabBar{id="short",model=text,items={{key="a",text="A",icon="book"}}} end)
reject(function() P.TabBar{id="tiny",width=62,model=text,items={
    {key="a",text="A",icon="book"},{key="b",text="B",icon="heart"}}} end)
reject(function() P.Keypad{id="num",model=text,maxLength=0} end)
reject(function() P.PageControl{id="invalid",model=n,pages=0} end)
reject(function() P.Rating{id="rate",model=n,max=11} end)
reject(function() P.TimePicker{id="t",model=ui.state("24:00")} end)
reject(function() P.TimePicker{id="t",model=ui.state("12:00"),minuteStep=17} end)
reject(function() P.DatePicker{id="d",model=ui.state("2100-02-29")} end)
reject(function() P.DatePicker{id="d",model=ui.state("2027-04-31")} end)
P.DatePicker{id="leap",model=ui.state("2000-02-29")}
local digits=ui.state("2.8元")
local narrowWidth=ui.state(420)
local function sizeLabel(box:P.Layout):ui.Node
    return P.Text{id="layout.state",text=box.size.." "..box.width}
end
local edits=ui.state(0)
local function changed(value:number)
    assert(value==n:get(), "A callback should observe the committed value")
    edits:set(edits:get()+1)
end
return ui.app{width=650,height=520,root=ui.Column{gap=10,style={padding=20,grow=true},
    P.Stepper{id="step",model=n,step=3,min=1,max=6,onChange=changed},
    P.Pagination{id="pages",pages=6,model=n,loop=true,onChange=changed},
    P.Text{id="edits",text=ui.binding(function()return tostring(edits:get()) end)},
    P.Select{id="choice",model=text,expanded=active,maxVisible=2,
        items={{key="first",text="One"},{key="second",text="Two"},{key="last",text="Three"}}},
    P.Text{id="selection",text=text},
    P.Sparkline{id="equal",values={5,5,5}},
    P.Progress{id="zero",value=0},
    P.Keypad{id="pad",model=digits,decimal=true,maxLength=4},
    P.Text{id="pad.text",text=digits},
    P.Adaptive{id="viewport",width=narrowWidth,insets={left=10,right=10},
        compact=sizeLabel,regular=sizeLabel,expanded=sizeLabel},
    P.Button{id="grow",text="Resize",onClick=function() narrowWidth:set(narrowWidth:get()+200) end},
}}
