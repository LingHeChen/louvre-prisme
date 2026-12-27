--!strict
-- The owner supplies usable geometry. No implicit platform import, polling,
-- guessed device notch, or window listener for a component to leak.
local ui = require("ui")
local base = require("./base")
local Layout = {}

local function extent(value:any, fallback:number):number
    local n = base.read(value)
    if n==nil then return fallback end
    assert(type(n)=="number" and n>=0 and n<math.huge,"prisme: expected a finite, nonnegative size")
    return n
end

function Layout.layout(p:any):any
    assert(p.width~=nil, "prisme.layout requires width")
    local w,h = extent(p.width,0),extent(p.height,0)
    local safe = base.read(p.insets) or {}
    local left = math.min(w,extent(safe.left,0))
    local right = math.min(w-left,extent(safe.right,0))
    local top = math.min(h,extent(safe.top,0))
    local bottom = math.min(h-top,extent(safe.bottom,0))
    local width,height = w-left-right,h-top-bottom
    local regular, expanded = extent(p.regularAt,600),extent(p.expandedAt,960)
    assert(regular>0 and expanded>regular, "prisme.layout requires 0 < regularAt < expandedAt")
    local size = if width<regular then "compact" elseif width<expanded then "regular" else "expanded"
    return {
        width=width, height=height, left=left, right=right, top=top, bottom=bottom,
        size=size, landscape=height>0 and width>height,
        gutter=if size=="compact" then 16 elseif size=="regular" then 24 else 32,
        columns=if size=="compact" then 1 elseif size=="regular" then 2 else 3,
    }
end

function Layout.Adaptive(p:any):ui.Node
    assert(type(p.compact)=="function","prisme.Adaptive needs a compact renderer")
    return base.dynamic(p.id,p.width,function()
        local box = Layout.layout(p)
        local render = if box.size=="expanded" then p.expanded or p.regular else
            if box.size=="regular" then p.regular else nil
        local draw:(any)->ui.Node = render or p.compact
        return draw(box)
    end)
end

function Layout.SafeArea(p:any):ui.Node
    assert(p.height~=nil,"prisme.SafeArea requires height")
    return base.dynamic(p.id,p.width,function()
        local box = Layout.layout(p)
        local content:any={style={width=box.width},gap=p.gap}
        if box.width>0 and box.height>0 then
            local draw:((any)->ui.Node)?=p.render
            if draw then table.insert(content,draw(box)) end
            for _,child in ipairs(p) do table.insert(content,child) end
        end
        -- Use flex for the middle row: a window may report outer bounds
        -- including its title bar. Only insets should consume fixed height.
        return ui.Column{style={grow=true,auto_width=false},
            ui.Div{style={height=box.top}},
            ui.Row{style={grow=true,auto_width=false},
                ui.Div{style={width=box.left}},ui.Column(content),ui.Div{style={width=box.right}}},
            ui.Div{style={height=box.bottom}},
        }
    end,{height=p.height,grow=p.grow,background=p.background})
end

function Layout.AutoGrid(p:any):ui.Node
    local min, gap, limit = extent(p.minWidth,160),extent(p.gap,12),extent(p.maxColumns,12)
    assert(min>0 and limit>=1 and limit%1==0,"prisme.AutoGrid needs a minimum size and whole column count")
    assert(p.width~=nil,"prisme.AutoGrid requires width")
    return base.dynamic(p.id,p.width,function()
        local width = extent(p.width,0)
        local count = math.max(1,math.min(#p,limit,math.floor((width+gap)/(min+gap))))
        local span = (width-gap*(count-1))/count
        local grid:any = {gap=gap,style={width=width}}
        for first=1,#p,count do
            local row:any={gap=gap,style={width=width,align_items="start"}}
            for i=first,math.min(first+count-1,#p) do
                table.insert(row,ui.Column{style={width=span},p[i]})
            end
            table.insert(grid,ui.Row(row))
        end
        return ui.Column(grid)
    end)
end

-- The two panes may be nodes or width-aware factories. Keep application
-- state outside the factories so selection survives every size transition.
local function pane(view:any,width:number):ui.Node
    local content = if type(view)=="function" then (view::(number)->ui.Node)(width) else view
    return ui.Column{style={width=width},content}
end

function Layout.SplitView(p:any):ui.Node
    local gap = extent(p.gap,16)
    local threshold = extent(p.splitAt,680)
    assert(p.width and p.master and p.detail and threshold>=gap+2,"prisme.SplitView needs two panes and a usable breakpoint")
    return base.dynamic(p.id,p.width,function()
        local width = extent(p.width,0)
        if width<threshold then
            return pane(if base.read(p.showDetail) then p.detail else p.master,width)
        end
        local space = width-gap
        local master = math.clamp(extent(p.masterWidth,math.floor(space*0.36)),1,math.max(1,space-1))
        return ui.Row{gap=gap,style={width=width,align_items="start"},
            pane(p.master,master),pane(p.detail,space-master)}
    end)
end

return table.freeze(Layout)
