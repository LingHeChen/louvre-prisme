--!strict
local ui=require("ui")
local web=require("web")
local P=require("prisme")
local M=require("../studio")
local B=require("./model")
local W=require("./layout")
local samples:{[string]:ui.Node}=require("../samples") :: any

-- Add semantics to the example descriptions without changing their state or
-- dispatch functions. No browser renderer needs to know a Prisme control ID.
local function accessible(node:any)
    if node.id=="query" or node.id=="cmd.search" then node.web={search=true}
    elseif node.id=="room.select-frame" then node.web={popup=true}
    elseif node.id=="rename" then node.web={escape="rename.cancel",returnFocus="rename.edit"} end
    for _,child in ipairs(node) do accessible(child) end
end
local demos:{[string]:ui.Node}={}
for name,sample in pairs(samples) do
    accessible(sample)
    demos[name]=W.component("example."..name,function()
        return ui.Column{id="demo."..name,style={align_items="center",justify_content="center"},sample}
    end)
end

local function search(w:number):ui.Node
    local active=M.filter:get()~=""
    return ui.Row{id="book.search",web={role="search",focusWithin=true,focusTarget="book.query",style={padding_inline=9}},
        style={width=w,height=42,background="$surface",border_radius=7,border_color="$border",border_width=1,align_items="center"},
        W.icon("search",18,"$muted"),
        ui.Input{id="book.query",label="搜索组件或属性",placeholder="组件名或属性",model=M.filter,shortcut="/",
            web={controls="shelf",search=true},onSubmit=B.enter,style={grow=true,height=38,border_width=0,padding=10}},
        if active then W.small("book.clear","close","清空关键词",B.clear,30)
        else ui.Row{style={height=23,width=23,border_width=1,border_color="$border",border_radius=4,
            align_items="center",justify_content="center"},
            W.text("/",12,550,"$muted",{tag="kbd",decorative=true,style={font_family=W.mono}})}}
end
local function heading():ui.Node
    local w=W.width:get()
    local narrow=w<550
    return ui.Div{style={width=w,flex_direction=if narrow then "column" else "row",
        align_items=if narrow then "start" else "center",gap=16,justify_content="space-between"},
        ui.Row{gap=10,style={align_items="start"},
            W.text("组件图录",if narrow then 26 else 32,690,nil,{tag="h2",style={letter_spacing=-.5}}),
            W.text(B.number(#B.results:get().keys),13,500,"$accent",
                {role="status",live="polite",style={font_family=W.mono,padding_top=5}})},
        search(if narrow then w else math.min(300,w/2))}
end
local function filters():ui.Node
    local w=W.width:get()
    local tight=w<615
    local sticky=w>=920 and web.viewport().height>600
    local row:any={id="categories",label="按用途筛选",
        web={role="group",style={position=if sticky then "sticky" else "relative",
            top=if sticky then W.bar:get() else 0,z_index=4,padding_top=if tight then 10 else 16,
            padding_bottom=if tight then 12 else 17}},
        style={width=w,background="$background",gap=if tight then 5 else 8,wrap=true,align_items="center"}}
    local counts=B.results:get().counts
    local show=w>=1150
    for position=1,#B.groups+1 do
        local i=position-1
        local label=B.groups[i]
        local chosen=i==B.group:get()
        local ink=if chosen then "$accent" else "$muted"
        local props:any={id="group."..i,label=label,checked=chosen,
            web={title=label.." · "..counts[i],controls="shelf",autoActivate=true,style={padding_inline=if tight then 8 elseif w<990 then 9 else 12}},
            onClick=function() B.filter(i) end,
            style={height=if tight then 35 else 34,flex_direction="row",padding=0,gap=7,border_radius=6,
                align_items="center",background=if chosen then "$soft" else W.clear,hover_background="$soft",active_background="$border"},
            W.text(label,if tight then 12 else 13,if chosen then 630 else 520,ink)}
        if show then
            table.insert(props,W.text(B.number(counts[i]),11,if chosen then 600 else 430,ink,
                {style={font_family=W.mono}}))
        end
        table.insert(row,ui.Tab(props))
    end
    return ui.Row(row)
end

local tiles:{[string]:ui.Node}={}
local function tile(name:string):ui.Node
    local entry=B.byKey[name]
    local trigger = ui.Button{id="code."..name,label=name.." "..entry.title.." · 查看代码",
        web={title="查看 "..name.." 的完整 Luau 代码",style={padding_inline=19,padding_top=6,width="100%",
            scroll_margin_top=158}},
        style={padding=0,gap=10,background=W.clear,hover_background="$soft",active_background="$soft",
            flex_direction="row",align_items="center",height=52,border_radius=8},
        onClick=function() B.open(name) end,
        W.text(name,16,650,nil,{style={letter_spacing=-.2}}),
        W.text(entry.title,13,490,"$muted"),ui.Spacer(),W.icon("code",19,"$muted")}
    return ui.Column{id="tile."..name,web={tag="article",style={min_height=202}},label=name.." "..entry.title,
        style={background="$surface",border_width=1,border_radius=11,border_color="$border",
            box_shadow={{color="#18152205",x=0,y=1,blur=2}}},
        trigger,
        ui.Column{style={align_items="center",justify_content="center"},web={style={flex_grow=1,
            min_height=146,padding_top=9,padding_bottom=22}},
            ui.binding(function()
                if B.detail:get()==name then return ui.Div{style={height=116}} end
                return demos[name]
            end)}}
end
for name in pairs(samples) do
    tiles[name]=W.component("tile."..name,function() return tile(name) end)
end

local function shelf():ui.Node
    local w=W.width:get()
    local cols=if w>=871 then 3 elseif w>=562 then 2 else 1
    local pack=B.results:get()
    local limit=if pack.limited and not B.expanded:get() then B.limit else #pack.keys
    local grid:any={id="shelf",style={width=w,gap=if cols==1 then 12 else 18},
        web={style={display="grid",grid_template_columns="repeat("..cols..", minmax(0,1fr))"}}}
    for i,key in ipairs(pack.keys) do
        if i>limit then break end
        table.insert(grid,tiles[key])
    end
    if #grid>0 then return ui.Div(grid) end
    local n=pack.counts[0]
    return ui.Column{id="shelf",style={width=w,height=200,gap=14,align_items="center",justify_content="center"},
        W.text("没有匹配的组件",17,560),
        P.Button{id="book.reset",variant="outline",icon="reset",onClick=B.reset,
            text=if n>0 then "在全部分类中查看 "..n.." 个结果" else "清除筛选"}}
end
local function summary():ui.Node
    local controls:any={gap=15,style={align_items="center",width=W.width:get()},web={style={padding_top=22}}}
    if B.results:get().limited then
        local expand=B.expanded:get()
        table.insert(controls,W.props(P.Button{id="book.expand",variant="outline",height=44,
            trailing=if expand then "up" else "down",onClick=B.toggle,
            text=if expand then "收起图录" else "显示全部 "..#B.entries.." 个组件"},
            {expanded=expand,controls="shelf"}))
    end
    table.insert(controls,W.text("本页由 Louvre UI 打包为 Web 应用。点击组件标题，查看并下载同一份 Luau 示例。",
        13,440,"$muted",{tag="p",style={text_align="center",line_height=1.65}}))
    return ui.Column(controls)
end
local parts={W.component("heading",heading),W.component("filters",filters),W.component("shelf",shelf),W.component("summary",summary)}
local function collection():ui.Node
    return ui.Column{id="chapter.collection",style={width=W.width:get()},
        web={tag="section",section=true,style={padding_top=if W.narrow:get() then 20 else 31,
            padding_bottom=if W.narrow:get() then 32 else 48,scroll_margin_top=W.bar:get()+20,
            border_top="1px solid var(--border)"}},
        parts[1],parts[2],parts[3],parts[4]}
end

local function closeLegal()
    B.legal:set(false)
    web.focus("book.licenses")
end
local function modal():ui.Node
    local key=B.detail:get()
    local legal=B.legal:get()
    if key=="" and not legal then return ui.Div{web={hidden=true}} end
    local viewport=web.viewport()
    local safe=viewport.safeArea
    local w=math.min(640,viewport.width-safe.left-safe.right)
    local small=w<=600
    local pad=if small then 16 else 28
    local body:any={id="book.detail",label=if legal then "许可与致谢" else key.." 组件代码",
        web={tag="dialog",close="detail.close",initialFocus="detail.close",style={
            margin_left="auto",margin_right=safe.right,padding_top=safe.top,height="100dvh",max_height="100dvh",overflow="hidden"}},
        style={width=w,background="$surface",
            box_shadow={{x=-6,y=0,blur=32,color="#10121F1A"}}},
        animate={property="translate_y",from=9,to=0,duration_ms=170,repeat_forever=false}}
    local entry=B.byKey[key]
    local header:any={gap=9,style={align_items="center",height=62},
        web={style={padding_inline=pad,border_bottom="1px solid var(--border)"}},
        W.text(if legal then "许可与致谢" else B.groups[entry.group].."    /    "..B.number(table.find(B.entries,entry) or 1),
            13,560,"$muted"),ui.Spacer()}
    if not legal then table.insert(header,W.link("detail.share","复制链接","share",B.share)) end
    table.insert(header,W.small("detail.close","close","关闭",if legal then closeLegal else B.close))
    table.insert(body,ui.Row(header))
    if legal then
        table.insert(body,ui.Scroll{style={grow=true,padding=pad},
            W.text(web.licenses(),13,450,nil,{tag="pre",tabIndex=0,style={font_family=W.mono,overflow_wrap="anywhere",line_height=1.65}})})
        return ui.Column(body)
    end
    local source=B.script(key)
    local function copy() M.copy(source) end
    local function save() web.download("main.luau",source) end
    local codeHeader=ui.Row{style={align_items="center"},
        W.text("main.luau",13,520,"#CFD0DB",{style={font_family=W.mono}}),ui.Spacer(),
        W.link("detail.copy","复制脚本","copy",copy,nil,"#F2F2FA")}
    table.insert(body,ui.Scroll{id="detail.body",gap=16,style={grow=true,padding=pad},web={style={overscroll_behavior="contain"}},
        ui.Row{id="detail.head",gap=10,style={align_items="center",wrap=true},web={live="polite",style={scroll_margin_top=pad}},
            W.text(key,if small then 23 else 30,680,nil,{tag="h2"}),W.text(entry.title,15,520,"$muted")},
        W.note(entry.description),
        ui.Column{id="detail.stage",style={padding=16,border_width=1,border_color="$border",border_radius=10,
            align_items="center",justify_content="center"},web={style={min_height=154}},demos[key]},
        W.text(entry.props,13,480,"$muted",{style={font_family=W.mono,overflow_wrap="anywhere"}}),
        W.code("detail.snippet",source,codeHeader)})
    table.insert(body,ui.Row{gap=9,style={height=78+safe.bottom,align_items="center"},
        web={style={padding_inline=pad,border_top="1px solid var(--border)",padding_bottom="env(safe-area-inset-bottom)"}},
        W.small("detail.previous","left","上一个组件",function() B.move(-1) end,40,"ArrowLeft"),
        W.small("detail.next","right","下一个组件",function() B.move(1) end,40,"ArrowRight"),
        ui.Spacer(),P.Button{id="detail.save",text="下载脚本",icon="download",onClick=save}})
    table.insert(body,W.component("modal.feedback",W.feedback))
    return ui.Column(body)
end
return {collection=collection,modal=modal}
