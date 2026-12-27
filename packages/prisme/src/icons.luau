--!strict
-- A 24-unit engraving grid. Paths are open strokes unless the record is
-- prefixed by a fill marker. Curves are sampled once, not per animation frame.
local ui = require("ui")
local base = require("./base")
type Line = {number}
type Drawing = {Line}

local function arc(cx:number, cy:number, r:number, a:number, b:number, count:number): Line
    local line: Line = {}
    for i=0,count do
        local t = a + (b-a)*i/count
        table.insert(line,cx + r * math.cos(t))
        table.insert(line,cy + r * math.sin(t))
    end
    return line
end
local function circle(cx:number, cy:number, r:number): Line
    return arc(cx,cy,r,0,math.pi*2,32)
end
local function join(a: Line, b: Line): Line
    for _,v in ipairs(b) do table.insert(a,v) end
    return a
end
local heart = join(join({12,21,3.95,12.8},arc(7.4,9.1,5.1,2.32,5.85,16)),
    join(arc(16.6,9.1,5.1,3.58,7.12,16),{12,21}))
local moon = join(arc(12,12,9.1,0.23,4.52,26),arc(18,6,8.8,3.49,1.19,19))
join(moon,{moon[1],moon[2]})

local art: {[string]: Drawing} = {
    right={{3,12,21,12},{14,5,21,12,14,19}},
    left={{21,12,3,12},{10,5,3,12,10,19}},
    upRight={{4,20,20,4},{6,4,20,4,20,18}},
    next={{8,4,16,12,8,20}},
    previous={{16,4,8,12,16,20}},
    up={{4,16,12,8,20,16}},
    down={{4,8,12,16,20,8}},
    plus={{3,12,21,12},{12,3,12,21}},
    minus={{3,12,21,12}},
    close={{5,5,19,19},{5,19,19,5}},
    check={{3,12,9,18,21,5}},
    moon={moon}, sun={circle(12,12,4.3)},
    search={circle(10.3,10.3,7.1),{15.4,15.4,21.5,21.5}},
    bookmark={{5,21,5,3,19,3,19,21,12,16,5,21}},
    heart={heart},
    copy={{8,8,21,8,21,21,8,21,8,8},{5,16,3,16,3,3,16,3,16,5}},
    open={{10,4,3,4,3,21,20,21,20,14},{14,3,21,3,21,10},{21,3,10,14}},
    download={{12,2,12,15},{6,9,12,15,18,9},{3,15,3,21,21,21,21,15}},
    grid={{3,3,10,3,10,10,3,10,3,3},{14,3,21,3,21,10,14,10,14,3},
          {3,14,10,14,10,21,3,21,3,14},{14,14,21,14,21,21,14,21,14,14}},
    list={{3,5,5,5},{8,5,21,5},{3,12,5,12},{8,12,21,12},{3,19,5,19},{8,19,21,19}},
    menu={{2,6,22,6},{2,12,22,12},{2,18,22,18}},
    layers={{12,2,22,7.5,12,13,2,7.5,12,2},{2,12,12,17.5,22,12},{2,16.5,12,22,22,16.5}},
    ticket={{2,5,22,5,22,9,19,10.5,19,13.5,22,15,22,19,2,19,2,15,5,13.5,5,10.5,2,9,2,5},
            {14,5,14,8},{14,10.5,14,13.5},{14,16,14,19}},
    calendar={{3,5,21,5,21,21,3,21,3,5},{7,2,7,8},{17,2,17,8},{3,11,21,11},{7,15,11,15}},
    mail={{2,5,22,5,22,19,2,19,2,5},{2,5,12,13,22,5}},
    clock={circle(12,12,9.4),{12,6,12,12,16.7,14.8}},
    info={circle(12,12,9.5),{12,10.5,12,17.5},{12,6.5,12,8.3}},
    warning={{12,3,22,21,2,21,12,3},{12,9,12,14},{12,16,12,18}},
    done={circle(12,12,9.4),{7.1,12,10.7,15.6,17,8.7}},
    code={{7,6,1.5,12,7,18},{17,6,22.5,12,17,18},{14.5,3,9.5,21}},
    book={{12,6,7,4,2,4,2,19,7,19,12,21,17,19,22,19,22,4,17,4,12,6,12,21}},
    prism={{1,20.5,12,2,23,20.5,1,20.5},{7.5,20.5,15.25,7.5},{14,20.5,18.5,13}},
    diamond={{12,2,21,12,12,22,3,12,12,2}},
    person={circle(12,7.5,4.4),arc(12,21,7.9,math.pi,2*math.pi,18)},
    star={{12,2.4,15,8.6,21.8,9.5,16.9,14.3,18.1,21.1,12,17.8,5.9,21.1,7.1,14.3,2.2,9.5,9,8.6,12,2.4}},
    home={{2,11,12,2.5,22,11},{4.5,9,4.5,21,9.5,21,9.5,14,14.5,14,14.5,21,19.5,21,19.5,9}},
    edit={{3,21,4,15.7,16.9,2.8,21.2,7.1,8.3,20,3,21},{13.8,5.9,18.1,10.2}},
    trash={{2.5,6,21.5,6},{9,6,9,3,15,3,15,6},{5.5,6,6.5,21,17.5,21,18.5,6},{10,10,10,17},{14,10,14,17}},
    pin={join(arc(12,9.5,7.6,2.55,6.88,27),{12,22,5.7,13.7}),circle(12,9.5,2.6)},
    share={{4,11,4,21,20,21,20,11},{12,15,12,2},{7,7,12,2,17,7}},
    filter={{2,4,22,4,14.5,13,14.5,19,9.5,21,9.5,13,2,4}},
    folder={{2,5,10,5,13,8,22,8,22,20,2,20,2,5},{2,11,22,11}},
    image={{3,4,21,4,21,20,3,20,3,4},{3,18,9,12,14,17,17,14,21,18},circle(15,9,1.7)},
    lock={{5,10,19,10,19,21,5,21,5,10},join(arc(12,7,4.5,math.pi,math.pi*2,16),{16.5,10}),{7.5,7,7.5,10},{12,14,12,17}},
    bell={join(arc(12,9,6.5,math.pi,math.pi*2,18),{18.5,14,21,17,3,17,5.5,14,5.5,9}),arc(12,18,3,0.35,2.79,12)},
    play={{6,3,21,12,6,21,6,3}},
    reset={arc(12,12,8.5,-2.59,2.62,26),{4,2.5,4,9.2,10.7,9.2}},
}
for i = 0,7 do
    local x, y = math.cos(i*math.pi/4), math.sin(i*math.pi/4)
    table.insert(art.sun,{12+x*7,12+y*7,12+x*11,12+y*11})
end

local function icon(p:any): ui.Node
    local size = p.size or 18
    local shape = assert(art[p.name], "prisme: unknown icon " .. tostring(p.name))
    local ink = base.paint(p.color or "$text")
    local canvas: any = {label=p.label, id=p.id, style={width=size,height=size}}
    for _,line in ipairs(shape) do
        local points = {}
        for i=1,#line,2 do
            table.insert(points, {line[i]*size/24,line[i+1]*size/24})
        end
        local width = p.stroke or math.max(1.1,1.8*size/24)
        if p.solid then
            assert(p.name=="bookmark" or p.name=="heart" or p.name=="diamond" or p.name=="star" or p.name=="play", "prisme: solid icon has no closed silhouette")
            table.insert(canvas,ui.Path{points=points,fill=ink})
        else
            table.insert(canvas,ui.Path{points=points,stroke=ink,stroke_width=width,closed=false})
        end
    end
    return ui.Canvas(canvas)
end

local names: {string} = {}
for name in pairs(art) do table.insert(names,name) end
table.sort(names)
return table.freeze({Icon=icon, icons=table.freeze(names)})
