--!strict
-- Live recipes. scripts/check_prisme.py --write extracts each top-level
-- function body as the copyable example without evaluating text at runtime.
local ui = require("ui")
local P = require("prisme")

local function Button():ui.Node
    local count = ui.state(0)
    return ui.Row{gap=12,
        P.Button{id="join", icon="plus",
            text=ui.binding(function()
                return "加入清单  ·  " .. count:get()
            end),
            onClick=function() count:set(count:get() + 1) end},
        P.Button{id="clear", text="清空", variant="outline",
            onClick=function() count:set(0) end},
    }
end

local function IconButton():ui.Node
    local liked = ui.state(false)
    return ui.Column{style={align_items="center"}, gap=10,
        P.IconButton{id="favorite", label="切换收藏", icon="heart",
            round=true, variant="soft", size="lg",
            onClick=function() liked:set(not liked:get()) end},
        P.Text{text=ui.binding(function()
            return if liked:get() then "已收藏" else "加入收藏"
        end)},
    }
end

local function Stepper():ui.Node
    local people = ui.state(2)
    return P.Stepper{id="people", model=people, min=1, max=8,
        decreaseLabel="减少人数", increaseLabel="增加人数"}
end

local function Tabs():ui.Node
    local tab = ui.state("works")
    return P.Tabs{id="sections", model=tab, surface="$surface",
        width=220, items={
            {key="works", text="作品"},
            {key="artists", text="艺术家"},
            {key="map", text="地图"},
        }}
end

local function Segmented():ui.Node
    local view = ui.state("grid")
    return P.Segmented{id="view", model=view, width=218, items={
        {key="grid", icon="grid", text="画廊"},
        {key="list", icon="list", text="列表"},
    }}
end

local function Pagination():ui.Node
    local page = ui.state(1)
    return P.Pagination{id="plates", model=page, pages=6,
        round=true, previousLabel="上一张", nextLabel="下一张"}
end

local function Field():ui.Node
    local name = ui.state("")
    return P.Field{id="name", title="作品名称", model=name,
        placeholder="请输入名称", width=232,
        hint="用于展签和索引"}
end

local function Search():ui.Node
    local query = ui.state("")
    return P.Search{id="query", model=query, width=232,
        placeholder="搜索作品", clearLabel="清空搜索"}
end

local function TextArea():ui.Node
    local notes = ui.state("石材、光影与折射。")
    return P.TextArea{id="notes", title="策展笔记",
        model=notes, width=232, height=96}
end

local function Checkbox():ui.Node
    local selected = ui.state(true)
    return P.Checkbox{id="calendar", model=selected,
        text="添加到参观计划"}
end

local function Switch():ui.Node
    local enabled = ui.state(true)
    return ui.Row{style={width=184, align_items="center"},
        P.Text{text="语音导览"}, ui.Spacer(),
        P.Switch{id="guide", label="语音导览", model=enabled},
    }
end

local function RadioGroup():ui.Node
    local language = ui.state("zh")
    return P.RadioGroup{id="language", model=language,
        items={{key="zh", text="中文"}, {key="fr", text="法语"}}}
end

local function Select():ui.Node
    local room = ui.state("sculpture")
    local open = ui.state(false)
    return P.Select{id="room", model=room, expanded=open, width=232,
        label="选择展厅", items={
            {key="painting", text="绘画厅"},
            {key="sculpture", text="雕塑厅"},
            {key="craft", text="工艺厅", disabled=true},
        }}
end

local function Slider():ui.Node
    local light = ui.state(65)
    return ui.Column{gap=6, style={width=232},
        ui.Row{gap=7, style={align_items="center", auto_width=false},
            P.Icon{name="sun", size=17, color="$muted"},
            P.Text{role="label", text="亮度"}, ui.Spacer(),
            P.Text{role="label", color="$accent", text=ui.binding(function()
                return math.round(light:get()) .. "%"
            end)},
        },
        P.Slider{id="light", model=light, label="亮度", width=232},
    }
end

local function Swatch():ui.Node
    local color = ui.state("rose")
    return ui.Row{gap=14,
        P.Swatch{id="rose", model=color, value="rose", label="玫红",
            color="#B63250", size=34, surface="$surface"},
        P.Swatch{id="clay", model=color, value="clay", label="陶土",
            color="#AB6228", size=34, surface="$surface"},
        P.Swatch{id="pine", model=color, value="pine", label="松绿",
            color="#138363", size=34, surface="$surface"},
    }
end

local function Text():ui.Node
    return ui.Column{gap=7,
        P.Text{text="C O L L E C T I O N", role="eyebrow"},
        P.Text{text="光的形状", role="heading"},
        P.Text{text="La forme de la lumière", role="small"},
    }
end

local function Icon():ui.Node
    return ui.Row{gap=18,
        P.Icon{name="prism", size=28, color="$accent"},
        P.Icon{name="diamond", size=28, solid=true},
        P.Icon{name="book", size=28},
        P.Icon{name="ticket", size=28},
    }
end

local function Facet():ui.Node
    return P.Facet{width=218, height=110, label="金字塔与日轮"}
end

local function Rule():ui.Node
    return ui.Row{gap=16, style={align_items="center"},
        P.Text{text="东翼"},
        P.Rule{vertical=true, length=22},
        P.Text{text="Richelieu", role="small"},
    }
end

local function Card():ui.Node
    return P.Card{title="讲解活动", width=218, padding=16,
        P.Text{text="周五  18:00 – 19:30", role="small"},
        P.Rule(),
        P.Badge{text="开放预约", tone="success", dot=true},
    }
end

local function Avatar():ui.Node
    return ui.Row{gap=12, style={align_items="center"},
        P.Avatar{icon="person"},
        P.Avatar{text="温", size=44},
        P.Avatar{text="LP", size=52,
            background="$text", color="$background"},
    }
end

local function Disclosure():ui.Node
    local open = ui.state(true)
    return ui.Column{style={width=218},
        P.Disclosure{id="details", title="材料与工艺", model=open,
            P.Text{role="small", text="大理石、光学玻璃、黄铜"},
        },
    }
end

local function Badge():ui.Node
    return ui.Row{gap=10,
        P.Badge{text="在展", tone="success", dot=true, round=true},
        P.Badge{text="筹备中", tone="warning"},
        P.Badge{text="特展"},
    }
end

local function Notice():ui.Node
    return P.Notice{tone="warning", title="展厅维护",
        text="周二暂停开放。", width=218}
end

local function Empty():ui.Node
    return ui.Column{style={width=218},
        P.Empty{title="暂无收藏", icon="bookmark",
            text="点亮爱心，收藏喜欢的作品。"},
    }
end

local function Progress():ui.Node
    local value = ui.state(40)
    return ui.Column{gap=12, style={align_items="center"},
        P.Progress{value=value, label="导入进度", width=218},
        P.Button{id="advance", variant="soft", size="sm",
            text="推进进度", onClick=function()
                value:set((value:get() + 20) % 120)
            end},
    }
end

local function Spinner():ui.Node
    local running = ui.state(true)
    return ui.Row{gap=18, style={align_items="center"},
        P.Spinner{id="sync", running=running, size=31},
        P.Checkbox{id="run", text="播放动画", model=running},
    }
end

local function Sparkline():ui.Node
    return P.Sparkline{label="八日客流", width=202, height=64,
        values={26, 42, 39, 58, 45, 49, 61, 75}}
end

local function Adaptive():ui.Node
    local w = ui.state(210)
    return ui.Column{gap=12,
        P.Adaptive{width=w, regularAt=180, expandedAt=220,
            compact=function() return P.Badge{text="单列"} end,
            regular=function() return P.Badge{text="双列"} end,
            expanded=function() return P.Badge{text="宽屏"} end},
        P.Slider{id="adaptive.width",label="容器宽度",
            width=224,min=120,max=224,model=w},
    }
end

local function AutoGrid():ui.Node
    local w = ui.state(222)
    local function tile(name:string)
        return P.Card{padding=9, P.Text{text=name}}
    end
    return ui.Column{gap=10,
        P.AutoGrid{width=w,minWidth=66,gap=8,
            tile("东翼"),tile("中庭"),tile("西翼")},
        P.Slider{id="grid.width",label="网格宽度",
            width=222,min=117,max=222,model=w},
    }
end

local function SplitView():ui.Node
    local open = ui.state(false)
    local w = ui.state(222)
    return ui.Column{gap=12,
        P.SplitView{width=w,splitAt=200,gap=8,masterWidth=100,
            showDetail=open,
            master=P.Button{id="split.open",text="展厅",
                trailing="next",onClick=function() open:set(true) end},
            detail=P.Button{id="split.back",text="雕塑",
                icon="previous",variant="outline",
                onClick=function() open:set(false) end}},
        P.Slider{id="split.width",label="面板宽度",
            min=130,max=222,width=222,model=w},
    }
end

local function SafeArea():ui.Node
    return P.SafeArea{width=220,height=112,background="$soft",
        insets={top=18,bottom=12,left=14,right=14},
        render=function(box)
            return ui.Column{style={width=box.width,
                height=box.height,background="$surface",
                align_items="center",justify_content="center"},
                P.Text{text=box.width.." × "..box.height}}
        end,
    }
end

local function NavigationBar():ui.Node
    local title = ui.state("雕塑厅")
    return P.NavigationBar{id="bar",width=224,title=title,
        backLabel="返回展厅",onBack=function() title:set("展厅") end,
        icon="bookmark",actionLabel="切换收藏",
        onAction=function()
            title:set(if title:get()=="已收藏" then "雕塑厅" else "已收藏")
        end,
    }
end

local function TabBar():ui.Node
    local page = ui.state("rooms")
    return P.TabBar{id="bottom",model=page,width=228,items={
        {key="rooms",icon="grid",text="展厅"},
        {key="likes",icon="heart",text="收藏"},
        {key="pass",icon="ticket",text="门票"},
    }}
end

local function ListRow():ui.Node
    local audio = ui.state(false)
    return P.ListRow{id="audioguide",width=228,icon="book",
        title="语音导览",subtitle="法语 · 12 分钟",
        value=ui.binding(function()
            return if audio:get() then "已启用" else "关闭"
        end),
        onClick=function() audio:set(not audio:get()) end,
    }
end

local function PickerList():ui.Node
    local lang = ui.state("zh")
    return P.PickerList{id="locales",width=226,model=lang,items={
        {key="zh",text="中文"},
        {key="fr",text="Français"},
        {key="en",text="English"},
    }}
end

local function PageControl():ui.Node
    local page = ui.state(2)
    return ui.Column{gap=8,style={align_items="center"},
        P.Text{text=ui.binding(function()
            return "图版  " .. page:get() .. " / 8"
        end)},
        P.PageControl{id="dots",model=page,pages=8,visible=5},
    }
end

local function BottomSheet():ui.Node
    local shown = ui.state(true)
    local n = ui.state(1)
    return ui.Column{gap=4,style={align_items="center"},
        P.Button{id="show.pass",text="选择人数",height=44,
            onClick=function() shown:set(true) end},
        P.BottomSheet{id="pass",open=shown,width=222,title="参观人数",
            P.Stepper{id="pass.count",model=n,size="lg",min=1,max=8}},
    }
end

local function ActionSheet():ui.Node
    local open = ui.state(false)
    local title = ui.state("整理清单")
    return ui.Column{style={align_items="center"},gap=4,
        P.Button{id="show.sort",text=title,height=44,
            onClick=function() open:set(true) end},
        P.ActionSheet{id="sort",width=222,title="排序方式",open=open,
            items={{key="date",text="按日期"},{key="name",text="按名称"}},
            onSelect=function(key)
                title:set(if key=="date" then "按日期" else "按名称")
            end},
    }
end

local function Keypad():ui.Node
    local code = ui.state("02")
    return ui.Column{gap=6,style={align_items="center"},
        P.Text{text=ui.binding(function()
            return "票号  " .. code:get()
        end),role="title"},
        P.Keypad{id="digits",model=code,width=216,maxLength=6},
    }
end

local function Breadcrumb():ui.Node
    local level = ui.state("作品")
    return ui.Column{gap=10,
        P.Breadcrumb{id="trail",items={
            {key="馆藏",text="馆藏"},{key="东翼",text="东翼"},
            {key="作品",text="作品"}},
            onSelect=function(key) level:set(key) end},
        P.Text{role="small",text=ui.binding(function()
            return "最近访问 · "..level:get()
        end)},
    }
end

local function Steps():ui.Node
    local step = ui.state("date")
    return P.Steps{id="plan",model=step,width=228,linear=true,
        items={{key="date",text="日期"},{key="who",text="访客"},
            {key="pay",text="确认"}}}
end

local function SideNav():ui.Node
    local section = ui.state("works")
    return P.SideNav{id="rail",model=section,width=222,items={
        {key="works",icon="layers",text="全部作品",detail="42"},
        {key="star",icon="heart",text="收藏",detail="8"},
        {key="note",icon="book",text="笔记",detail="3"},
    }}
end

local function Toolbar():ui.Node
    local mode = ui.state("列表")
    return ui.Column{gap=10,style={align_items="center"},
        P.Toolbar{id="tools",items={
            {key="列表",icon="list",label="列表"},
            {key="网格",icon="grid",label="网格"},
            {key="分层",icon="layers",label="分层"},
            {key="恢复",icon="reset",label="恢复列表",divider=true}},
            onSelect=function(key) mode:set(if key=="恢复" then "列表" else key) end},
        P.Text{text=mode,role="small"},
    }
end

local function CommandPalette():ui.Node
    local term = ui.state("")
    local last = ui.state("输入 heart 试试")
    return ui.Column{gap=6,
        -- 为两条命令预留空间，筛选时搜索框和提示保持原位。
        ui.Column{style={height=124},
            P.CommandPalette{id="cmd",width=232,query=term,limit=2,
                items={{key="收藏",text="加入收藏",icon="heart",keywords="heart"},
                    {key="归档",text="归档作品",icon="book",keywords="archive"}},
                onSelect=function(key) last:set("已"..key) end},
        },
        P.Text{role="small",text=last},
    }
end

local function Accordion():ui.Node
    local item = ui.state("open")
    return P.Accordion{id="hours",width=220,model=item,items={
        {key="open",text="开放时间",
            content=P.Text{role="small",text="周三至周一  09:00 – 18:00"}},
        {key="entry",text="入馆须知",
            content=P.Text{role="small",text="请提前十分钟到达入口。"}},
    }}
end

local function DatePicker():ui.Node
    local day = ui.state("2028-02-29")
    return P.DatePicker{id="date",model=day,width=214}
end

local function TimePicker():ui.Node
    local time = ui.state("23:55")
    return P.TimePicker{id="time",model=time,minuteStep=5,width=214}
end

local function FilterChips():ui.Node
    local selected = ui.state({"油画"})
    return P.FilterChips{id="media",model=selected,max=2,width=228,
        items={{key="油画",text="油画"},{key="素描",text="素描"},
            {key="雕塑",text="雕塑"},{key="装置",text="装置"}}}
end

local function TagInput():ui.Node
    local tags = ui.state({"文艺复兴","意大利"})
    local draft = ui.state("")
    return P.TagInput{id="tags",width=224,max=4,
        model=tags,draft=draft}
end

local function Rating():ui.Node
    local score = ui.state(3)
    return ui.Column{gap=6,style={align_items="center"},
        P.Rating{id="stars",model=score,clearable=true},
        P.Text{role="small",text=ui.binding(function()
            return if score:get()==0 then "尚未评分" else score:get().." / 5"
        end)},
    }
end

local function NumberField():ui.Node
    local n = ui.state(24)
    local draft = ui.state(nil :: string?)
    return P.NumberField{id="quota",label="名额",model=n,
        draft=draft,min=0,max=60,step=2,width=222}
end

local function InlineEdit():ui.Node
    local title = ui.state("雕塑与光")
    local draft = ui.state(nil :: string?)
    return P.InlineEdit{id="rename",label="修改标题",
        model=title,draft=draft,width=224}
end

local function Statistic():ui.Node
    return P.Statistic{title="本月参观人数",value="12,480",
        unit="人",delta=18.6,caption="较上月"}
end

local function Meter():ui.Node
    local used = ui.state(76)
    return ui.Column{gap=16,
        P.Meter{label="展厅容量",width=216,value=used,
            segments=16,warningAt=85},
        P.Slider{id="capacity",label="容量",width=216,model=used},
    }
end

local function ProgressRing():ui.Node
    local done = ui.state(68)
    return ui.Row{gap=18,style={align_items="center"},
        P.ProgressRing{value=done,label="导览进度"},
        P.Button{id="ring.next",text="下一站",variant="outline",
            onClick=function()
                done:set(if done:get()>=100 then 0 else done:get()+16)
            end},
    }
end

local function Timeline():ui.Node
    return P.Timeline{width=222,items={
        {time="09:00",title="金字塔入口"},
        {time="09:30",title="古希腊雕塑",detail="德农馆 · 一层",current=true},
        {time="11:00",title="玻璃中庭"},
    }}
end

local function DescriptionList():ui.Node
    return P.DescriptionList{width=222,labelWidth=58,items={
        {label="编号",value="MR  328"},
        {label="年代",value="公元前 2 世纪"},
        {label="材质",value="帕罗斯大理石"},
    }}
end

local function Toast():ui.Node
    local open = ui.state(true)
    local label = ui.state("已归档")
    return ui.Column{gap=10,style={align_items="center"},
        P.Button{id="archive.again",text=label,variant="outline",
            onClick=function()
                label:set("已归档")
                open:set(true)
            end},
        P.Toast{id="archive",width=226,open=open,text="已归档",
            actionLabel="撤销",onAction=function() label:set("已撤销") end},
    }
end

local function QueryState():ui.Node
    local result = ui.state({status="error",error="未能读取展签",
        data=""})
    return P.QueryState{id="record",width=216,result=result,
        retry=function()
            result:set({status="success",error="",data="展签已就绪"})
        end,
        render=function(data:string?)
            return P.Badge{tone="success",text=data or "无内容"}
        end,
    }
end

return {
    Button=Button(), IconButton=IconButton(), Stepper=Stepper(),
    Tabs=Tabs(), Segmented=Segmented(), Pagination=Pagination(),
    Field=Field(), Search=Search(), TextArea=TextArea(), Checkbox=Checkbox(),
    Switch=Switch(), RadioGroup=RadioGroup(), Select=Select(), Slider=Slider(), Swatch=Swatch(),
    Text=Text(), Icon=Icon(), Facet=Facet(), Rule=Rule(), Card=Card(), Avatar=Avatar(),
    Disclosure=Disclosure(), Badge=Badge(), Notice=Notice(), Empty=Empty(),
    Progress=Progress(), Spinner=Spinner(), Sparkline=Sparkline(),
    Adaptive=Adaptive(), AutoGrid=AutoGrid(), SplitView=SplitView(), SafeArea=SafeArea(),
    NavigationBar=NavigationBar(), TabBar=TabBar(), ListRow=ListRow(), PickerList=PickerList(), PageControl=PageControl(), BottomSheet=BottomSheet(), ActionSheet=ActionSheet(), Keypad=Keypad(),
    Breadcrumb=Breadcrumb(), Steps=Steps(), SideNav=SideNav(), Toolbar=Toolbar(), CommandPalette=CommandPalette(), Accordion=Accordion(),
    DatePicker=DatePicker(), TimePicker=TimePicker(),
    FilterChips=FilterChips(), TagInput=TagInput(), Rating=Rating(), NumberField=NumberField(), InlineEdit=InlineEdit(),
    Statistic=Statistic(), Meter=Meter(), ProgressRing=ProgressRing(), Timeline=Timeline(), DescriptionList=DescriptionList(), Toast=Toast(), QueryState=QueryState(),
}
