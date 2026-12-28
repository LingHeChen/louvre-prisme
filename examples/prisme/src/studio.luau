--!strict
-- Gallery state is intentionally separate from the dependency. None of the
-- packaged components assumes an app, a window, or a clipboard permission.
local ui = require("ui")
local P = require("prisme")
local clipboard = require("clipboard")
local timer = require("timer")
local event = require("event")
local M = {} :: any
M.width = ui.state(1240)
M.height = ui.state(822)
M.page = ui.state("gallery","page")
M.mode = ui.state("light","mode")
M.scheme = ui.state("outremer","scheme")
M.plates = {
    {key="outremer",title="Outremer",name="群青",detail="大理石与蓝色光学玻璃",index=1},
    {key="grenat",title="Grenat",name="石榴红",detail="石刻衣褶与红色光学玻璃",index=2},
    {key="malachite",title="Malachite",name="孔雀绿",detail="石翼与绿色光学玻璃",index=3},
}
M.plate = ui.computed(function()
    for _,v in ipairs(M.plates) do if v.key == M.scheme:get() then return v end end
    return M.plates[1]
end)
M.isDark = ui.computed(function() return M.mode:get()=="dark" end)
M.favorites = ui.state({},"favorites")
M.selected = ui.state("Button","selected")
M.filter = ui.state("","filter")
M.name = ui.state("","name")
M.period = ui.state("morning","period")
M.tickets = ui.state(2,"tickets")
M.audio = ui.state(true,"audio")
M.member = ui.state(false,"member")
M.volume = ui.state(65,"volume")
M.confirmed = ui.state(false,"confirmed")
M.attempted = ui.state(false,"attempted")
M.feedback = ui.state("")
M.periods = {{key="morning",text="上午"},{key="afternoon",text="下午"},{key="night",text="夜场"}}
M.favorite=ui.computed(function() return M.favorites:get()[M.scheme:get()]==true end)
M.sum=ui.computed(function()
    local price=if M.member:get() then 12 else 15
    return M.tickets:get() * price + (if M.audio:get() then 6 else 0)
end)
function M.reset()
    M.period:set("morning")
    M.tickets:set(2)
    M.volume:set(65)
    M.audio:set(true)
    M.member:set(false)
    M.favorites:set({})
    M.name:set("")
    M.attempted:set(false)
    M.confirmed:set(false)
    M.feedback:set("")
end

function M.paint()
    P.theme{scheme=M.scheme:get(),mode=M.mode:get()}
end
function M.toggleMode()
    M.mode:set(if M.isDark:get() then "light" else "dark")
    M.paint()
end
function M.turn(amount:number)
    local nextPlate=(M.plate:get().index-1+amount)%#M.plates+1
    M.scheme:set(M.plates[nextPlate].key)
    M.paint()
end
function M.toggleFavorite()
    local source:{[string]:boolean}=M.favorites:get()
    local marks=table.clone(source)
    local key=M.scheme:get()
    marks[key]=not marks[key]
    M.favorites:set(marks)
end
function M.open(component:string)
    M.selected:set(component)
    M.filter:set("")
    M.page:set("collection")
end
function M.go(page:string)
    return function()
        if page=="booking" then M.confirmed:set(false) end
        M.page:set(page)
    end
end

local hide=timer.debounce(2100,function() M.feedback:set("") end)
-- Notifications outlive individual tiles. Own the debounce task in the
-- shared app scope so another tile can safely replace it.
event.on("prisme.feedback",function(s)
    M.feedback:set(s)
    hide()
end)
function M.toast(s:string)
    event.emit("prisme.feedback",s)
end
function M.copy(s:string)
    async(function()
        local ok,written = pcall(function() return await(clipboard.writeText(s)) end)
        M.toast(if ok and written then "已复制到剪贴板" else "复制失败，请检查剪贴板权限")
    end)
end

function M.v(px:number)
    return ui.Div{style={height=px}}
end
function M.h(px:number)
    return ui.Div{style={width=px}}
end
function M.half(width:number, gutter:number)
    return math.floor((width-gutter)/2)
end
function M.column(width:number, gap:number, content:any):ui.Node
    content.style = {width=width}
    content.gap = gap
    return ui.Column(content)
end
function M.row(width:number,gap:number, content:any):ui.Node
    content.gap=gap
    content.style={width=width,align_items="center"}
    return ui.Row(content)
end
function M.kicker(caption:string):ui.Node
    return ui.Row{gap=11,style={align_items="center"},
        ui.Div{style={width=27,height=1,background="$accent"}},
        P.Text{role="eyebrow",text=caption},
    }
end
function M.lead(title:string,sub:string,small:boolean?):ui.Node
    return ui.Row{gap=14,style={align_items="center"},
        P.Text{text=title,size=if small then 21 else 25,weight=590},
        P.Text{text=sub,size=13,weight=450,color="$muted"},
    }
end
function M.compactButton(id:string,icon:P.IconName,label:string,click:any,paper:string?):ui.Node
    return P.IconButton{id=id,icon=icon,label=label,onClick=click,size="sm",round=true,
        variant="quiet",style={background=paper or "$background"}}
end
function M.colors(prefix:string,paper:string?,size:number?):ui.Node
    local row:any={gap=5,style={align_items="center"}}
    for _,item in ipairs(M.plates) do
        local key=item.key
        table.insert(row,P.Swatch{
            id=prefix.."."..key,model=M.scheme,value=key,label=item.name,size=size or 27,
            color=ui.binding(function() return P.palette{mode=M.mode:get(),scheme=key}.accent end),
            surface=paper,onChange=M.paint,
            shortcut=if prefix=="scheme" then "mod+"..tostring(item.index+6) else nil,
        })
    end
    return ui.Row(row)
end
function M.image(width:number, height:number?):ui.Node
    return ui.Image{
        src=ui.binding(function() return "assets/"..M.scheme:get()..".webp" end),
        label=ui.binding(function() return M.plate:get().detail end),
        style={width=width,height=height or math.floor(width/2)},
    }
end
M.paint()
return M
