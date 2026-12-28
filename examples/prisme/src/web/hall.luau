--!strict
local ui = require("ui")
local P = require("prisme")
local M = require("../studio")
local B = require("./model")
local W = require("./layout")
local R = require("./resources")

local function navigation(w:number, height:number):ui.Node
    local compact=w<480
    local row:any={style={align_items="center",justify_content="space-between",
        width=math.min(w,if w<1010 then 380 else 440),height=height},
        web={tag="nav"},label="图录导航"}
    for _,entry in ipairs(B.chapters) do
        local key,label=entry[1],if compact then entry[3] else entry[2]
        local on=B.section:get()==key
        table.insert(row,ui.Button{id="nav."..key,label=label,shortcut="mod+"..tostring(#row+1),
            web={current=if on then "location" else nil,style={padding_inline=if compact then 3 else 6,padding_block=0,
                border_bottom=if on then "2px solid var(--accent)" else "2px solid transparent",padding_top=2}},
            style={height=height,padding=0,border_radius=0,background=W.clear,
                hover_background="$soft",active_background="$soft"},
            onClick=function() B.go(key) end,
            W.text(label,if compact then 13 else 14,if on then 670 else 540,if on then "$accent" else "$muted")})
    end
    return ui.Row(row)
end

local function brand(small:boolean):ui.Node
    return ui.Button{id="book.home",label="Louvre UI",onClick=function() B.go("top") end,
        style={flex_direction="row",align_items="center",gap=if small then 6 else 10,
            padding=0,height=40,background=W.clear,hover_background=W.clear,active_background="$soft"},
        W.icon("prism",if small then 24 else 31,"$accent"),
        W.text("Louvre UI",if small then 17 else 21,660,nil,{style={letter_spacing=-1}})}
end
local function palette(w:number):ui.Node
    local tiny=w<350
    local icon=if tiny then 25 elseif w<580 then 32 else 34
    local small=w<640 or (w>=870 and w<940)
    local tools:any={gap=if w<580 then 2 else 10,style={align_items="center"}}
    local chips:any={gap=0,label="切换主色",web={role="group"},style={align_items="center"}}
    local size=if tiny then 15 else 19
    for _,plate in ipairs(M.plates) do
        local active=plate.key==M.scheme:get()
        local ink=P.palette{scheme=plate.key,mode=M.mode:get()}.accent
        table.insert(chips,ui.Button{id="pigment."..plate.key,label=plate.name,web={pressed=active,title=plate.title.." · "..plate.name},
            style={width=icon,height=36,padding=0,background=W.clear,hover_background=W.clear,active_background=W.clear},
            onClick=function() M.scheme:set(plate.key);M.paint() end,
            ui.Row{style={width=size+7,height=size+7,border_radius=18,border_width=1.4,border_color=if active then ink else W.clear,
                align_items="center",justify_content="center"},ui.Div{style={width=size,height=size,border_radius=14,background=ink}}}})
    end
    table.insert(tools,ui.Row(chips))
    local night=M.isDark:get()
    table.insert(tools,W.small("book.theme",if night then "sun" else "moon",
        if night then "切换到浅色模式" else "切换到深色模式",M.toggleMode,if tiny then 33 else 38))
    local dl:any={id="book.download",icon="download",label="下载 Prisme 组件包",variant="ink",
        text="下载组件包",height=if small then 34 else 39}
    table.insert(tools,W.props(if small then P.IconButton(dl) else P.Button(dl),{asset=R.archive,title=R.archive}))
    return ui.Row(tools)
end
local function header():ui.Node
    local w=W.width:get()
    local double=w<870
    local row:any={style={width=w,height=if double then 57 else 68,align_items="center",justify_content="space-between"},
        brand(w<530)}
    if not double then table.insert(row,navigation(w,68)) end
    table.insert(row,palette(w))
    local bar:any={id="book.header",style={align_items="center",background="$background",height=W.bar:get()},
        web={tag="header",style={position="sticky",top=0,z_index=12,padding_top="env(safe-area-inset-top)",width="100%",border_bottom="1px solid var(--border)"}},
        ui.Row(row)}
    if double then table.insert(bar,navigation(w,45)) end
    return ui.Column(bar)
end

local function hero():ui.Node
    local w=W.width:get()
    local small=w<735
    local tiny=w<380
    local art=if small then w else math.round(w*.54)
    local logo=if small then math.min(w*.86,380) else math.floor(w*.355)
    local plate=M.plate:get()
    local word=if M.isDark:get() then "prisme-inverse" else "prisme"
    local left=ui.Column{gap=if tiny then 14 elseif small then 18 else 22,style={align_items="start",width=if small then w else w-art-18},
        W.caption("LUAU DESIGN SYSTEM"),
        ui.Column{web={tag="section"},ui.Text{text="Prisme",web={tag="h1",style={height=0,overflow="hidden"}}},
            ui.Row{gap=logo*.042,web={style={align_items="end"}},
                ui.Image{label="Prisme",src="assets/"..word..".svg",style={width=logo,height=logo*113/391}},
                ui.Div{web={style={margin_bottom=logo*.018}},P.Icon{name="diamond",size=logo*.05,color="$accent",solid=true}}}},
        W.text("为 Louvre UI 打造的 Luau 组件库",if tiny then 15 else 17,470,"$muted",{tag="p"}),
        ui.Row{gap=if tiny then 9 else 13,
            P.Button{id="hero.collection",text="浏览组件",size=if tiny then "md" else "lg",trailing="right",
                onClick=function() B.go("collection") end},
            P.Button{id="hero.guide",text="快速开始",size=if tiny then "md" else "lg",variant="outline",icon="code",
                onClick=function() B.go("guide") end}}}
    local right=ui.Column{gap=9,style={width=art},web={tag="figure"},
        ui.Image{id="artwork",label=plate.detail,src="assets/"..plate.key..".webp",style={width=art,height=math.floor(art*.5)},
            web={style={object_fit="cover"}}},
        ui.Row{gap=if tiny then 5 else 9,style={width=art,align_items="center"},web={tag="figcaption",live="polite"},
            W.text(plate.title,14,660),W.text("·",14,560,"$muted"),W.text(plate.name,13,530,"$muted"),ui.Spacer(),
            W.text(B.number(plate.index),12,540,nil,{style={font_family=W.mono}}),W.text("/",12,500,"$muted"),
            W.text("03",12,540,"$muted",{style={font_family=W.mono}}),
            W.small("art.prev","left","上一件作品",function() M.turn(-1) end,36),
            W.small("art.next","right","下一件作品",function() M.turn(1) end,36)}}
    return ui.Div{id="chapter.top",
        web={tag="section",section=true,style={padding_top=if small then 32 else 44,padding_bottom=if small then 20 else 32,
            scroll_margin_top=W.bar:get()}},
        style={gap=if small then 26 else 18,flex_direction=if small then "column" else "row",width=w,align_items="center",justify_content="space-between"},
        left,right}
end
return {header=header,hero=hero}
