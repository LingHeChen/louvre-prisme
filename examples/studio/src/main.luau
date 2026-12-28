--!strict
local ui = require("ui")
local window = require("window")
local P = require("prisme")
local kit = require("kit")
local icons = require("icons")
local charts = require("charts")
local datagrid = require("datagrid")
local treeview = require("treeview")
local m = require("./model")

local width=ui.state(1072)
window.on("resize",function(size)
    if size.width>0 then
        local safe=size.safeArea or {}
        local margin=math.max(24,(safe.left or 0)+12,(safe.right or 0)+12)
        width:set(math.clamp(math.floor(size.width)-2*margin,300,1260))
    end
end)
local function theme()
    P.theme{mode=if m.session.dark:get() then "dark" else "light"}
end
theme()

local function editor(w:number):ui.Node
    local inside=w-38
    return P.Card{width=w,padding=18,gap=14,
        ui.Row{gap=9,style={align_items="center"},
            P.Badge{text=m.current,round=true},
            P.Text{id="art.title",text=ui.binding(m.title),role="title"}},
        ui.binding(function()
            local f=m.draft:get()
            return ui.Column{gap=10,style={width=inside},
                P.Field{id="art.input",title="展签名称",model=f:field("title"),width=inside,
                    invalid=ui.binding(function() return f:error("title")~=nil end),
                    onSubmit=m.apply},
                ui.Text{id="art.status",text=ui.binding(function()
                    return f:error("title") or (if f.dirty:get() then "未应用的修改" else "已与清单同步")
                end),style={font_size=13,color=ui.binding(function()
                    return if f:error("title") then "$accent" else "$muted"
                end)}},
                ui.Row{gap=8,
                    P.Button{id="art.apply",text="应用",height=44,icon="check",grow=true,
                        disabled=ui.binding(function() return not f.dirty:get() or m.versions.busy:get() end),
                        onClick=m.apply},
                    P.Button{id="art.reset",text="还原",height=44,variant="outline",onClick=function() f:reset() end}},
            }
        end),
        P.Rule{length=inside},
        ui.Row{gap=7,style={align_items="center"},
            icons.chart{color="$accent",size=18},P.Text{text="近七日参观人数",role="label"}},
        P.QueryState{id="visitors",result=m.visitors.result,width=inside,
            retry=function() m.visitors:refresh() end,
            render=function(data:{number}?)
                local values=data or {}
                local total=0
                for _,v in ipairs(values) do total+=v end
                return ui.Column{gap=14,
                    P.Text{id="art.total",text=tostring(total).." 人",role="heading"},
                    charts.Bar{id="art.chart",values=values,width=inside,height=98,color="$accent",label="按日统计"}}
            end},
    }
end

local function directory(w:number):ui.Node
    return ui.Column{style={width=w},gap=13,
        P.Facet{width=w,height=113,label="展厅平面"},
        kit.Section{title="展厅",
            treeview.View{id="rooms",model=m.tree,height=170},
            P.Rule(),kit.Setting{title="夜间",control=P.Switch{id="art.dark",model=m.session.dark,
                label="夜间模式",onChange=theme}}},
    }
end

local function works(w:number):ui.Node
    -- Reuse the page, selection and request lifecycle. Size only the view's
    -- columns, so a resize never refetches data or resets the active row.
    local view=table.clone(m.grid)
    local inside=w-34
    local code=math.clamp(math.floor(inside*0.2),48,78)
    local room=math.clamp(math.floor(inside*0.21),52,85)
    view.columns={{title="编号",width=code},{title="作品",width=inside-code-room-20},{title="位置",width=room}}
    return P.Card{width=w,padding=16,gap=14,
        ui.Row{gap=9,style={align_items="center"},
            icons.grid{size=18,color="$accent"},P.Text{role="title",text="作品清单"},
            ui.Spacer(),P.Text{id="matches",role="small",text=ui.binding(function()
                return m.grid.view:get().total.." 件"
            end)}},
        P.Search{id="art.search",width=w-34,placeholder="按展厅、编号或名称搜索",
            model=m.session.filter,onChange=m.search},
        datagrid.View{id="art.grid",model=view,label="馆藏作品",height=226,rowHeight=44},
        P.Text{text="选中一件作品，编辑展签并查看客流。",role="small",width=w-34},
    }
end

local function content(box:P.Layout):ui.Node
    local w=box.width
    local compact=box.size=="compact"
    local buttons=ui.Row{gap=8,
        kit.Button{id="art.undo",text="撤销",icon=icons.undo{size=16},variant="secondary",
            disabled=ui.binding(function() return not m.versions.canUndo:get() end),onClick=function() m.travel(true) end},
        kit.Button{id="art.redo",text="重做",icon=icons.redo{size=16},variant="secondary",
            disabled=ui.binding(function() return not m.versions.canRedo:get() end),onClick=function() m.travel(false) end}}
    local heading=ui.Row{gap=10,style={align_items="center"},P.Icon{name="prism",size=25,color="$accent"},
        P.Text{text="Prisme Studio",role="heading"},P.Badge{text="展签工作台",round=true}}
    local header=if compact then ui.Column{gap=12,heading,buttons} else
        ui.Row{style={width=w,align_items="center"},heading,ui.Spacer(),buttons}
    local columns=if compact then ui.Column{gap=16,works(w),editor(w),directory(w)} else
        ui.Row{gap=18,style={width=w,align_items="start"},directory(216),works(w-560),editor(308)}
    return ui.Column{gap=18,style={width=w},ui.Div{style={height=6}},header,P.Rule{length=w},columns,
        P.Text{role="small",text="演示数据仅保留在当前会话。切换作品前请先应用修改。",width=w},
        ui.Div{style={height=18}}}
end

return ui.app{title="Prisme Studio",width=1120,height=690,
    root=ui.component{key="studio",onMount=m.start,onUnmount=m.close,render=function()
        return ui.Scroll{style={background="$background",grow=true,auto_width=false,align_items="center"},
            web={role="main",style={padding_top="env(safe-area-inset-top)",padding_bottom="env(safe-area-inset-bottom)"}},
            P.Adaptive{width=width,regularAt=930,expandedAt=1300,compact=content,regular=content}}
    end}}
