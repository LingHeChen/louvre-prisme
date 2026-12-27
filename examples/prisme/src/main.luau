--!strict
local ui = require("ui")
local window = require("window")
local P = require("prisme")
local M = require("./studio")
local pages: {[string]:(number)->ui.Node} = {
    gallery=require("./gallery"),
    collection=require("./collection"),
    style=require("./design"),
    booking=require("./booking"),
    guide=require("./guide"),
}

window.on("resize",function(info)
    if info and info.width and info.width>0 then M.width:set(math.floor(info.width)) end
    if info and info.height and info.height>0 then M.height:set(math.floor(info.height)) end
end)

local function span():number
    local width=M.width:get()
    local margin=if width>=1100 then 52 elseif width>=800 then 32 elseif width>=480 then 22 else 14
    return math.clamp(width-2*margin,290,1300)
end

local function menu(w:number):ui.Node
    local small=w<520
    local items:{P.Item}={
        {key="gallery",text="展厅",shortcut="mod+1"},
        {key="collection",text=if small then "组件" else "组件库",shortcut="mod+2"},
        {key="style",text=if small then "规范" else "设计规范",shortcut="mod+3"},
        {key="booking",text=if small then "预约" else "预约示例",shortcut="mod+4"},
        {key="guide",text=if small then "指南" else "使用指南",shortcut="mod+5"},
    }
    return P.Tabs{id="nav",model=M.page,onChange=function() M.confirmed:set(false) end,items=items,gap=if small then 4 else 10,
        height=if w<810 then 43 else 72,width=math.min(w,445),fontSize=if small then 13 else 14}
end

local function header():ui.Node
    local w=span()
    local logo=ui.Row{gap=10,style={align_items="center"},
        P.Icon{name="prism",size=29,stroke=1.9,color="$accent"},
        P.Text{text="Louvre UI",size=19,weight=620},
    }
    local tools=ui.Row{gap=if w>=415 then 14 else 6,style={align_items="center"},
        M.colors("scheme",nil,if w>=415 then 27 else 24),P.Rule{vertical=true,length=20},
        ui.binding(function()
            local dark=M.isDark:get()
            return P.IconButton{id="theme",icon=if dark then "sun" else "moon",
                label=if dark then "切换为浅色" else "切换为深色",
                shortcut="mod+d",round=true,variant="quiet",style={background="$background"},
                onClick=M.toggleMode}
        end),
    }
    if w<810 then
        return M.column(w,0,{M.v(10),M.row(w,0,{logo,ui.Spacer(),tools}),M.v(3),menu(w)})
    end
    return M.row(w,0,{logo,ui.Spacer(),menu(w),ui.Spacer(),tools})
end

local function content():ui.Node
    local page=M.page:get()
    local render=assert(pages[page],"Unknown gallery page")
    return ui.Scroll{id="pages."..page,style={grow=true,auto_width=false,align_items="center"},
        render(span())}
end

return ui.app{
    title="Prisme  ·  Louvre UI",width=1240,height=822,
    root=ui.Column{style={grow=true,auto_width=false,align_items="center",background="$background"},
        ui.component{key="navigation",render=header},P.Rule(),
        ui.component{key="page",render=content},
        ui.binding(function()
            if M.feedback:get()=="" then return M.v(0) end
            return ui.Row{style={position="absolute",top=12,left=math.floor(M.width:get()/2-75),padding=10,border_radius=6,
                background="$text",align_items="center"},gap=10,
                P.Icon{name="info",color="$background",size=17},
                P.Text{id="toast",text=M.feedback:get(),size=13,color="$background"}}
        end),
    },
}
