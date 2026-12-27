--!strict
local ui=require("ui")
local base=require("./base")
local action=require("./actions")
local Detail={}

-- A cut-paper study for section covers and empty states. All points stay
-- inside the box. It scales without shipping a raster or a font.
function Detail.Facet(p:any):ui.Node
    local w,h=p.width or 220,p.height or 110
    assert(w>0 and h>0,"prisme.Facet requires positive dimensions")
    local pigment=base.paint(p.color or "$accent")
    local paper=base.paint(p.foreground or "$onAccent")
    local shadow=base.paint(p.shadow or "#111117")
    local shapes:any={id=p.id,label=p.label,style={width=w,height=h},
        ui.Rect{x=0,y=0,width=w,height=h,fill=pigment}}
    local function shape(coords:{number},ink:any,alpha:number,stroke:number?)
        local points={{coords[1]*w,coords[2]*h}}
        for i=3,#coords,2 do table.insert(points,{coords[i]*w,coords[i+1]*h}) end
        if stroke then
            table.insert(shapes,ui.Path{points=points,stroke_width=stroke,stroke=ink,alpha=alpha,closed=false})
        else
            table.insert(shapes,ui.Path{points=points,fill=ink,alpha=alpha})
        end
    end
    local r=math.min(w*0.198,h*0.365)
    table.insert(shapes,ui.Circle{x=w*0.68,y=h*0.48,radius=r,fill=paper,alpha=0.95})
    shape({0,1, 0.43,0, 0.74,1},paper,0.14)
    shape({0,1, 0.43,0, 0.36,1},paper,0.26)
    shape({0.36,1, 0.43,0, 0.74,1},shadow,0.30)
    shape({0.36,1, 0.8,0, 1,1},pigment,0.77)
    shape({0.36,1, 0.8,0, 0.74,1},shadow,0.24)
    shape({0.74,1, 1,0.24, 1,1},paper,0.18)
    for i=0,5 do
        local dx=i*0.059
        shape({0.36+dx,1, 0.80+dx*0.19,0.001+dx*0.95},paper,0.56,0.85)
    end
    shape({0,1, 0.43,0, 0.74,1},paper,0.85,1.2)
    return ui.Canvas(shapes)
end

function Detail.Swatch(p:any):ui.Node
    base.requireModel(p,"Swatch")
    local size = p.size or 28
    local key:string = p.value
    local label:ui.Prop<string> = p.label
    local ink:ui.Prop<string> = p.color
    assert(key and label and ink,"prisme.Swatch requires a value, label and color")
    local active = ui.binding(function() return p.model:get()==key end)
    local surface:string = p.surface or "$background"
    return ui.Tab{
        id=p.id, label=label,
        checked=active,disabled=p.disabled,shortcut=p.shortcut,
        onClick=function() base.set(p,key) end,
        style={width=size,height=size,padding=0,background=surface,hover_background="$border",
            active_background="$border",border_radius=size/2,border_width=1,
            border_color=ui.binding(function() return if p.model:get()==key then base.read(p.color) else base.read(surface) end)},
        ui.Div{style={width=size-9,height=size-9,border_radius=size/2,background=ink}},
    }
end

function Detail.Spinner(p:any):ui.Node
    local d=p.size or 24
    local r=d*0.38
    local line = {}
    for i=0,28 do
        local a=i*math.pi/20
        table.insert(line,{r*math.cos(a),r*math.sin(a)})
    end
    return ui.Canvas{id=p.id, label=p.label or "加载中", style={width=d,height=d},
        ui.Circle{x=d/2,y=d/2,radius=r,stroke_width=d/11,stroke=base.paint("$border")},
        ui.Group{x=d/2,y=d/2,animate={key=base.id(p,"spin"),property="rotation",from=0,to=360,
                running=if p.running==nil then true else p.running,duration_ms=1050,repeat_forever=true},
            ui.Path{points=line,closed=false,stroke_width=d/11,stroke=base.paint(p.color or "$accent")}},
    }
end

function Detail.Sparkline(p:any):ui.Node
    local w,h=p.width or 168,p.height or 46
    assert(w>8 and h>8,"prisme.Sparkline requires room for an 8px inset")
    local ink=base.paint(p.color or "$accent")
    local function plot()
        local data=base.read(p.values)
        assert(type(data)=="table" and #data>=2,"prisme.Sparkline requires at least two values")
        local lo,hi=data[1],data[1]
        for _,n in ipairs(data :: {number}) do
            assert(type(n)=="number" and math.abs(n)<math.huge,"prisme.Sparkline expects finite numbers")
            lo,hi=math.min(lo,n),math.max(hi,n)
        end
        local points={}
        for i,n in ipairs(data) do
            local frac = if hi==lo then 0.5 else (n-lo)/(hi-lo)
            table.insert(points,{4+(i-1)/(#data-1)*(w-8),h-4-(h-8)*frac})
        end
        return ui.Group{
            ui.Path{points=points,closed=false,stroke=ink,stroke_width=1.9},
            ui.Circle{x=w-4,y=points[#points][2],radius=3.5,fill=ink},
        }
    end
    local values = p.values
    local dynamic = type(values)=="table" and (values.get or values.__binding)
    return ui.Canvas{id=p.id,label=p.label,style={width=w,height=h},if dynamic then ui.binding(plot) else plot()}
end

function Detail.Pagination(p:any):ui.Node
    base.requireModel(p,"Pagination")
    local pages=assert(p.pages, "prisme.Pagination requires pages")
    assert(pages>=1 and pages%1==0, "prisme.Pagination expects a positive page count")
    local function button(sign:number,name:string,label:string)
        return action.IconButton{
            id=base.id(p,name),icon=name,label=label,variant=p.variant or "outline",
            size=p.size or "sm",round=p.round,
            disabled=ui.binding(function()
                if base.read(p.disabled) then return true end
                if p.loop then return pages==1 end
                return if sign>0 then p.model:get()>=pages else p.model:get()<=1
            end),
            onClick=function()
                local nextPage=p.model:get()+sign
                base.set(p,if p.loop then (nextPage-1)%pages+1 else math.clamp(nextPage,1,pages))
            end,
        }
    end
    local row:any = {id=p.id,gap=9,style={align_items="center"},
        button(-1,"previous",p.previousLabel or "上一页")}
    if p.showCount~=false then
        table.insert(row,ui.Row{style={width=p.countWidth or 64,justify_content="center"},
            ui.Text{id=base.id(p,"current"),style={font_size=13,font_weight=520},
                text=ui.binding(function() return tostring(p.model:get()).."  /  "..tostring(pages) end)}})
    end
    table.insert(row,button(1,"next",p.nextLabel or "下一页"))
    return ui.Row(row)
end

return table.freeze(Detail)
