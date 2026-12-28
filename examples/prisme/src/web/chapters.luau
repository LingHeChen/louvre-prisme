--!strict
local ui=require("ui")
local web=require("web")
local P=require("prisme")
local M=require("../studio")
local B=require("./model")
local W=require("./layout")
local R=require("./resources")
local site="https://linghechen.github.io/louvre-prisme/"

-- The lens changes size while the actual Pocket controller remains mounted.
local lens=ui.computed(function()
    local w=W.width:get()
    local pad=if w<450 then 9 else 18
    local beside=w>=1030
    local plate=if beside then math.floor(w*.65) else w
    local available=plate-pad*2
    local fits=available>=600
    local wide=fits and B.device:get()~="phone"
    return {pad=pad,beside=beside,plate=plate,fits=fits,wide=wide,
        width=if wide then math.min(available,940) else math.min(available,340),
        height=math.max(182,math.min(500,web.viewport().height-W.bar:get()-web.viewport().safeArea.bottom-25,math.floor(web.viewport().height*.64)))}
end)
local lw=ui.computed(function() return lens:get().width end)
local lh=ui.computed(function() return lens:get().height end)
local tour=R.pocket(lw :: any,lh :: any)
local pocket=W.component("tour",function()
    return ui.Column{id="lens",label="可交互的参观导览",web={role="group",style={overflow="hidden"}},
        style={width=lw:get(),height=lh:get(),background="$surface",border_radius=9,
            box_shadow={{x=0,y=3,blur=16,color="#11122B17"}}},tour}
end)

local function mobile():ui.Node
    local w=W.width:get()
    local box=lens:get()
    local function device(key:string,label:string,on:boolean):ui.Node
        return ui.Tab{id="device."..key,checked=on,disabled=key=="tablet" and not box.fits,
            text=label,web={pressed=on},style={height=37,width=59,font_size=13,
                padding=0,background=if on then "$accent" else "$surface",
                color=if on then "$onAccent" else "$muted",
                hover_background=if on then "$hover" else "$soft",border_radius=6},
            onClick=function() B.device:set(key) end}
    end
    local intro=ui.Column{gap=17,style={width=if box.beside then w-box.plate-54 else w,align_items="start"},
        W.caption("RESPONSIVE LAYOUT"),
        W.text("一个展厅，两种布局",if w<550 then 22 else 26,670,nil,{tag="h3"}),
        W.note("点进一件作品，收藏它。切换单页和双栏，看看目录和详情如何随宽度重新排列。你的选择会保留。"),
        ui.Row{gap=6,style={align_items="center"},
            device("phone","单页",not box.wide),device("tablet","双栏",box.wide),
            M.h(6),W.text(tostring(box.width).." × "..box.height,12,520,"$muted",
                {tag="output",style={font_family=W.mono}})},
        ui.Row{gap=if w<520 then 5 else 20,style={wrap=true},
            W.link("pocket.open","单独打开导览","upRight",nil,{href=site.."Pocket.html",newTab=true}),
            W.link("book.pocket","下载 Luau 示例","download",B.pocket)},
        W.text(if box.fits then "这里运行的就是 Pocket 的 Luau 视图。"
            else "双栏需要至少 600 像素的预览宽度。可横置设备或放大窗口。",13,430,"$muted",
            {tag="p",style={line_height=1.65}})}
    local plate=ui.Column{id="mobile.plate",style={width=box.plate,height=box.height+box.pad*2,background="$soft",
        border_radius=12,align_items="center",justify_content="center"},pocket}
    return W.wrap("mobile","掌上导览","Prisme Pocket",ui.Div{style={width=w,
        flex_direction=if box.beside then "row" else "column",gap=if box.beside then 54 else 18,
        align_items="center"},intro,plate})
end

local tokens={"background","surface","text","muted","border","soft","accent","onAccent","hover","pressed","focus"}
local function design():ui.Node
    local w=W.width:get()
    local stacked=w<830
    local cols=if w<430 then 2 elseif w<595 then 3 else 4
    local posterWidth=if stacked then w else math.floor(w*.35)
    local height=if stacked then math.floor(math.min(w*.45,240)) else 274
    local plate=M.plate:get()
    local poster=ui.Column{web={style={overflow="hidden"}},style={width=posterWidth,border_radius=10},
        P.Facet{label="折光与日轮",width=posterWidth,height=height},
        ui.Row{gap=10,style={align_items="center",padding=16,background="$accent"},
            W.text(plate.title,21,560,"$onAccent",{style={font_family=W.serif,font_style="italic"}}),
            ui.Spacer(),W.text(plate.name.." · "..(if M.isDark:get() then "深色" else "浅色"),13,550,"$onAccent")}}
    local grid:any={id="pigments",label="点击颜色复制色值",web={role="group",
        style={display="grid",grid_template_columns="repeat("..cols..",minmax(0,1fr))"}},
        style={gap=if stacked then 13 else 18,width=if stacked then w else w-posterWidth-38}}
    for _,name in ipairs(tokens) do
        local value=ui.tokens()[name]
        local outline=name=="background" or name=="surface" or name=="onAccent"
        table.insert(grid,ui.Button{id="token."..name,label="复制 "..name.." 色值",
            style={height=98,padding=0,border_radius=5,align_items="start",gap=2,background=W.clear,hover_background="$soft",active_background="$border"},
            ui.Div{style={height=47,auto_width=false,border_radius=5,border_width=if outline then 1 else 0,
                border_color="$border",background=value}},
            W.text(name,13,600,nil,{style={padding_top=3}}),
            W.text(value,12,430,"$muted",{style={font_family=W.mono}}),
            onClick=function() M.copy(value) end})
    end
    table.insert(grid,P.Button{id="token.copy",text="复制主题",variant="outline",icon="copy",
        height=54,size="sm",onClick=function() M.copy(B.palette()) end})
    return W.wrap("design","设计规范","Palette & Form",ui.Div{style={
        width=w,flex_direction=if stacked then "column" else "row",align_items="center",gap=if stacked then 20 else 38},
        poster,ui.Div(grid)})
end

local repo="https://github.com/"..R.repo
local choices={
    {"github","GitHub 源码","从 GitHub 的版本标签安装。已有 Louvre 项目只需最后一行。新建项目后，把起始脚本保存为 src/main.luau。"},
    {"prebuilt","发行包","从 GitHub Release 直接下载纯 Luau 组件包，跳过图录和图片。已有项目只需最后一行。把起始脚本放在 src/main.luau。"},
    {"offline","离线包","先下载 "..R.archive.."，在文件所在目录运行这三行命令。把起始脚本放在新项目的 src/main.luau。"},
}
local function installation(w:number):ui.Node
    local small=w<910
    local buttons:any={gap=5,style={align_items="center"},web={role="group"},label="安装来源"}
    local note=""
    for _,choice in ipairs(choices) do
        local id,label=choice[1],choice[2]
        local selected=B.source:get()==id
        if selected then note=choice[3] end
        table.insert(buttons,ui.Tab{id="source."..id,text=label,checked=selected,style={
            font_size=12,font_weight=550,height=33,padding=8,border_radius=5,
            color=if selected then "#FFFFFF" else "#CDCCD4",background=if selected then "#3B3C46" else W.clear,
            hover_background="#393A45",active_background="#4B4B56"},
            onClick=function() B.source:set(id) end})
    end
    local header=ui.Row{gap=7,style={align_items="center",wrap=true,justify_content="space-between"},
        ui.Row(buttons),W.link("install.copy","复制命令","copy",function() M.copy(B.commands()) end,nil,"#FAF9FF")}
    local left=if small then w else math.floor(w*.37)
    local right=if small then w else w-left-50
    local lead=ui.Column{gap=14,style={width=left,align_items="start"},
        W.text("安装到 Louvre 项目",23,670,nil,{tag="h3"}),W.note(note),
        ui.Row{gap=10,style={wrap=true},
            W.props(P.Button{id="book.repo",text="GitHub 仓库",trailing="upRight",height=42},
                {href=repo,newTab=true}),
            P.Button{id="book.starter",text="起始脚本",icon="download",variant="outline",height=42,
                onClick=function() web.download("main.luau",B.script("Stepper")) end}}}
    local terminal=ui.Column{gap=11,style={width=right},
        W.code("install.commands",B.commands(),header),
        W.text("运行 louvre dev . --web 在浏览器里预览。用 louvre build . --web 导出静态站点。",
            13,450,"$muted",{tag="p",style={line_height=1.65}}),
        ui.Row{gap=if w<580 then 4 else 22,style={width=right,wrap=true},
            W.link("book.cli","下载 Louvre CLI 0.6.0","upRight",nil,
                {href="https://github.com/LingHeChen/louvre-ui/releases/tag/v0.6.0",newTab=true}),
            W.link("book.web","Web 打包手册","book",nil,
                {href="https://linghechen.github.io/louvre-ui/docs/reference/web/",newTab=true})}}
    return ui.Div{style={width=w,flex_direction=if small then "column" else "row",gap=if small then 22 else 50},
        lead,terminal}
end
local function studio(w:number):ui.Node
    local small=w<900
    local art=if small then w else math.floor(w*.55)
    local width=if small then w else w-art-52
    return ui.Div{id="book.studio",label="Prisme Studio 展签工作台",web={tag="section",style={padding_top=36,border_top="1px solid var(--border)"}},
        style={width=w,flex_direction=if small then "column" else "row",gap=if small then 18 else 52,align_items="center"},
        ui.Column{gap=15,style={width=width},
            W.caption("PRISME STUDIO"),
            W.text("把组件用在展签工作台里",if w<540 then 21 else 24,660,nil,{tag="h3"}),
            W.note("试试从目录树切换展厅，选中作品、修改展签，再撤销编辑。工作台用 9 个基础包串起选中状态、表单校验、查询和图表。"),
            W.text("在仓库根目录运行以下命令，首次同步需要联网。",13,450,"$muted"),
            W.code("studio.commands","louvre sync examples/studio --locked\nlouvre run examples/studio"),
            ui.Row{gap=if small then 8 else 20,style={width=width,wrap=true},
                W.link("studio.open","试用展签工作台","upRight",nil,{href=site.."Studio.html",newTab=true}),
                W.link("studio.link","源码与接入说明","code",nil,{href=repo.."/tree/main/examples/studio",newTab=true})}},
        ui.Image{label="Prisme Studio 原生窗口，包含展厅目录、作品清单和展签编辑器",src="public/studio.png",
            web={loading="lazy"},style={width=art,height=math.ceil(art*1436/2240),border_radius=10}}}
end
local function guide():ui.Node
    local w=W.width:get()
    return W.wrap("guide","快速开始","Prisme "..R.version,
        ui.Column{gap=if w<540 then 18 else 28,style={width=w},
            installation(w),
            ui.Row{gap=if w<580 then 4 else 25,style={wrap=true,width=w},
                W.link("book.package","离线组件包 .lvpk","download",nil,{asset=R.archive}),
                W.link("book.manual","下载供 AI 阅读的 Markdown 手册","download",B.manual),
                W.link("book.sha","复制组件包 SHA-256","copy",function() M.copy(R.digest) end)},
            studio(w)})
end
local function footer():ui.Node
    local w=W.width:get()
    return ui.Row{id="book.footer",web={tag="footer",style={padding_top=21,padding_bottom="calc(30px + env(safe-area-inset-bottom))",
        border_top="1px solid var(--border)"}},
        style={align_items="center",width=w,justify_content="space-between",gap=10,wrap=true},
        ui.Row{gap=7,style={align_items="center"},
            W.icon("prism",23,"$accent"),W.text("Prisme",15,630),W.text("pour",16,510,"$muted",
                {style={font_family=W.serif,font_style="italic"}}),W.text("Louvre UI",15,620)},
        W.link("book.source","查看本站 Luau 源码","code",nil,{href=repo.."/tree/main/examples/prisme/src/web",newTab=true},"$muted"),
        W.link("book.licenses","MITNC-1.0 与第三方许可","book",function() B.legal:set(true) end,nil,"$muted"),
        W.link("book.top","回到顶部","up",function() B.go("top") end,nil,"$muted")}
end

return {mobile=mobile,design=design,guide=guide,footer=footer}
