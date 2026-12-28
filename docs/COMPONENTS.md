# Prisme 0.2.1 · Louvre UI 0.6.0

用 Louvre CLI 从 GitHub 版本标签安装这套纯 Luau 组件。已有项目只需最后一行。

```sh
louvre new prisme-demo
cd prisme-demo
louvre add prisme --github LingHeChen/louvre-prisme@v0.2.1 --source
```

只下载 GitHub 上的发行包可将最后一行换成 `louvre add prisme --github LingHeChen/louvre-prisme@v0.2.1 --prebuilt`。两种方式都不需要 Rust。

离线安装时，把 [`prisme-0.2.1.lvpk`](https://github.com/LingHeChen/louvre-prisme/releases/download/v0.2.1/prisme-0.2.1.lvpk) 放在新项目的上一级目录，再执行以下命令。

```sh
louvre new prisme-demo
cd prisme-demo
louvre add prisme --path ../prisme-0.2.1.lvpk
```

将下面任一完整脚本保存为 `src/main.luau`。运行 `louvre check .`、`louvre dev .` 和 `louvre build .`。提交 `louvre.toml` 和 `louvre.lock`。

- 每个交互控件使用稳定、唯一的 `id`。在渲染外创建 `ui.state` 并作为 `model` 传入，计算值用 `ui.binding`。在事件中写状态。
- `P.theme` 启用主题，`P.palette` 只读查色。主色有 `outremer`、`grenat`、`malachite`，模式有 `light` 和 `dark`。
- 自适应组件读取容器的逻辑宽度。扣除宿主提供的安全区后，默认在 600 和 960 处切换布局。移动预览使用同一份 Luau，运行 `louvre build . --web` 导出静态站点。
- 核心包无外部依赖。需要表单校验、数据表、查询或历史记录时，参考 [Studio](https://github.com/LingHeChen/louvre-prisme/tree/v0.2.1/examples/studio) 的可选集成。
- [完整类型](https://github.com/LingHeChen/louvre-prisme/tree/v0.2.1/packages/prisme/types.luau) · [移动导览](https://github.com/LingHeChen/louvre-prisme/tree/v0.2.1/examples/pocket/src/main.luau) · [使用约定](https://github.com/LingHeChen/louvre-prisme/tree/v0.2.1/packages/prisme) · [MITNC-1.0](https://github.com/LingHeChen/louvre-prisme/tree/v0.2.1/LICENSE)

组件包 SHA-256  `b72e33ae53492aa0dcf341ff38df111cd9325ebbde3e7a0ff4907d15dd04aed3`

## Button · 按钮

用文字和图标表达动作。试着加入几件作品，再清空清单。

常用属性  variant · size · icon · trailing · onClick

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local count = ui.state(0)
local view = ui.Row{gap=12,
    P.Button{id="join", icon="plus",
        text=ui.binding(function()
            return "加入清单  ·  " .. count:get()
        end),
        onClick=function() count:set(count:get() + 1) end},
    P.Button{id="clear", text="清空", variant="outline",
        onClick=function() count:set(0) end},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## IconButton · 图标按钮

只显示图形的动作要提供可读的 label。点一下爱心切换收藏。

常用属性  icon · label · round · solid · onClick

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local liked = ui.state(false)
local view = ui.Column{style={align_items="center"}, gap=10,
    P.IconButton{id="favorite", label="切换收藏", icon="heart",
        round=true, variant="soft", size="lg",
        onClick=function() liked:set(not liked:get()) end},
    P.Text{text=ui.binding(function()
        return if liked:get() then "已收藏" else "加入收藏"
    end)},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Stepper · 步进器

用加减按钮微调数值。到达上下限时，对应按钮自动禁用。

常用属性  model · min · max · step · format

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local people = ui.state(2)
local view = P.Stepper{id="people", model=people, min=1, max=8,
    decreaseLabel="减少人数", increaseLabel="增加人数"}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Tabs · 标签导航

用下划线标记当前位置。每一个选项都可以拥有独立快捷键。

常用属性  model · items · width · gap · surface

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local tab = ui.state("works")
local view = P.Tabs{id="sections", model=tab, surface="$surface",
    width=220, items={
        {key="works", text="作品"},
        {key="artists", text="艺术家"},
        {key="map", text="地图"},
    }}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Segmented · 分段选择

在少量互斥的视图或选项之间切换。标题和图标可以组合使用。

常用属性  model · items · width · height · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local view = ui.state("grid")
local view = P.Segmented{id="view", model=view, width=218, items={
    {key="grid", icon="grid", text="画廊"},
    {key="list", icon="list", text="列表"},
}}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Pagination · 分页器

页码从 1 开始。列表有首尾边界，轮播画册可以开启 loop。

常用属性  model · pages · loop · showCount

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local page = ui.state(1)
local view = P.Pagination{id="plates", model=page, pages=6,
    round=true, previousLabel="上一张", nextLabel="下一张"}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Field · 单行输入

原生输入框可以组合标题、占位文字、错误和帮助提示。

常用属性  model · title · hint · invalid · onSubmit

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local name = ui.state("")
local view = P.Field{id="name", title="作品名称", model=name,
    placeholder="请输入名称", width=232,
    hint="用于展签和索引"}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Search · 搜索框

输入后显示清除按钮。点击清除和键盘编辑更新同一个状态。

常用属性  model · placeholder · clearable · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local query = ui.state("")
local view = P.Search{id="query", model=query, width=232,
    placeholder="搜索作品", clearLabel="清空搜索"}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## TextArea · 多行输入

用多行文本记录内容，支持换行和原生选区操作。

常用属性  model · title · height · placeholder

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local notes = ui.state("石材、光影与折射。")
local view = P.TextArea{id="notes", title="策展笔记",
    model=notes, width=232, height=96}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Checkbox · 复选框

用于独立选择项。点击文字或方框都可以改变同一个布尔值。

常用属性  model · text · label · disabled

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local selected = ui.state(true)
local view = P.Checkbox{id="calendar", model=selected,
    text="添加到参观计划"}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Switch · 开关

设置变更立即生效。通过 label 明确开关控制的对象。

常用属性  model · label · onChange · disabled

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local enabled = ui.state(true)
local view = ui.Row{style={width=184, align_items="center"},
    P.Text{text="语音导览"}, ui.Spacer(),
    P.Switch{id="guide", label="语音导览", model=enabled},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## RadioGroup · 单选组

从多个选项中选择一项，选中的值始终对应选项的 key。

常用属性  model · items · gap · wrap · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local language = ui.state("zh")
local view = P.RadioGroup{id="language", model=language,
    items={{key="zh", text="中文"}, {key="fr", text="法语"}}}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Select · 下拉选择

在布局内展开列表，选中后自动收起。选择与展开状态可以分别控制。

常用属性  model · expanded · items · maxVisible

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local room = ui.state("sculpture")
local open = ui.state(false)
local view = P.Select{id="room", model=room, expanded=open, width=232,
    label="选择展厅", items={
        {key="painting", text="绘画厅"},
        {key="sculpture", text="雕塑厅"},
        {key="craft", text="工艺厅", disabled=true},
    }}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Slider · 滑杆

拖动滑块调节连续数值，用绑定在旁边同步显示结果。

常用属性  model · min · max · label · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local light = ui.state(65)
local view = ui.Column{gap=6, style={width=232},
    ui.Row{gap=7, style={align_items="center", auto_width=false},
        P.Icon{name="sun", size=17, color="$muted"},
        P.Text{role="label", text="亮度"}, ui.Spacer(),
        P.Text{role="label", color="$accent", text=ui.binding(function()
            return math.round(light:get()) .. "%"
        end)},
    },
    P.Slider{id="light", model=light, label="亮度", width=232},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Swatch · 色样选择

圆环标记选中项。色值和选中的业务值可以分别设置。

常用属性  model · value · color · label · size

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local color = ui.state("rose")
local view = ui.Row{gap=14,
    P.Swatch{id="rose", model=color, value="rose", label="玫红",
        color="#B63250", size=34, surface="$surface"},
    P.Swatch{id="clay", model=color, value="clay", label="陶土",
        color="#AB6228", size=34, surface="$surface"},
    P.Swatch{id="pine", model=color, value="pine", label="松绿",
        color="#138363", size=34, surface="$surface"},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Text · 文字

用角色定义层级。字号、字重和颜色也可以分别指定。

常用属性  text · role · color · size · weight

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local view = ui.Column{gap=7,
    P.Text{text="C O L L E C T I O N", role="eyebrow"},
    P.Text{text="光的形状", role="heading"},
    P.Text{text="La forme de la lumière", role="small"},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Icon · 图标

基于 24 单位网格绘制的矢量图标。完整图谱收录在设计规范中。

常用属性  name · size · color · stroke · solid

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local view = ui.Row{gap=18,
    P.Icon{name="prism", size=28, color="$accent"},
    P.Icon{name="diamond", size=28, solid=true},
    P.Icon{name="book", size=28},
    P.Icon{name="ticket", size=28},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Facet · 折光图案

用矢量切面和日轮构成封面图案。默认跟随主题，也可以单独指定颜色。

常用属性  color · foreground · shadow · width · height

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local view = P.Facet{width=218, height=110, label="金字塔与日轮"}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Rule · 分隔线

水平线默认占满容器。设置 vertical 后可在同一行分隔不同信息。

常用属性  vertical · length · color

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local view = ui.Row{gap=16, style={align_items="center"},
    P.Text{text="东翼"},
    P.Rule{vertical=true, length=22},
    P.Text{text="Richelieu", role="small"},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Card · 卡片

以一条细线收拢相关内容。标题、操作区和正文均可组合。

常用属性  title · action · padding · gap · width

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local view = P.Card{title="讲解活动", width=218, padding=16,
    P.Text{text="周五  18:00 – 19:30", role="small"},
    P.Rule(),
    P.Badge{text="开放预约", tone="success", dot=true},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Avatar · 头像

用首字、缩写或图标表示人物与机构。建议控制在一到两个字符。

常用属性  text · icon · size · background · color

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local view = ui.Row{gap=12, style={align_items="center"},
    P.Avatar{icon="person"},
    P.Avatar{text="温", size=44},
    P.Avatar{text="LP", size=52,
        background="$text", color="$background"},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Disclosure · 折叠面板

点击标题展开或收起正文。展开状态由外部持有。

常用属性  model · title · shortcut · gap

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local open = ui.state(true)
local view = ui.Column{style={width=218},
    P.Disclosure{id="details", title="材料与工艺", model=open,
        P.Text{role="small", text="大理石、光学玻璃、黄铜"},
    },
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Badge · 状态标记

用短文字呈现状态。圆点和颜色只是额外提示。

常用属性  text · tone · dot · round

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local view = ui.Row{gap=10,
    P.Badge{text="在展", tone="success", dot=true, round=true},
    P.Badge{text="筹备中", tone="warning"},
    P.Badge{text="特展"},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Notice · 提示条

将重要信息放在相关内容附近，可附带一个纠正操作。

常用属性  title · text · tone · action · icon

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local view = P.Notice{tone="warning", title="展厅维护",
    text="周二暂停开放。", width=218}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Empty · 空状态

说明当前为空的原因，必要时提供下一个可执行动作。

常用属性  title · text · icon · action

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local view = ui.Column{style={width=218},
    P.Empty{title="暂无收藏", icon="bookmark",
        text="点亮爱心，收藏喜欢的作品。"},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Progress · 进度条

用于有明确总量的操作。传入数值、状态或计算结果。

常用属性  value · min · max · label · color

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local value = ui.state(40)
local view = ui.Column{gap=12, style={align_items="center"},
    P.Progress{value=value, label="导入进度", width=218},
    P.Button{id="advance", variant="soft", size="sm",
        text="推进进度", onClick=function()
            value:set((value:get() + 20) % 120)
        end},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Spinner · 加载指示

用于时长未知的任务。试着关闭动画，检查静止时的反馈。

常用属性  id · running · label · color · size

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local running = ui.state(true)
local view = ui.Row{gap=18, style={align_items="center"},
    P.Spinner{id="sync", running=running, size=31},
    P.Checkbox{id="run", text="播放动画", model=running},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Sparkline · 迷你趋势图

等距采样，以圆点强调最近一次数值。等值序列画在中线。

常用属性  values · label · width · height · color

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local view = P.Sparkline{label="八日客流", width=202, height=64,
    values={26, 42, 39, 58, 45, 49, 61, 75}}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Adaptive · 响应式视图

拖动预览宽度切换布局。按容器可用宽度选择渲染函数，不依赖设备型号。

常用属性  width · compact · regular · expanded · regularAt

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local w = ui.state(210)
local view = ui.Column{gap=12,
    P.Adaptive{width=w, regularAt=180, expandedAt=220,
        compact=function() return P.Badge{text="单列"} end,
        regular=function() return P.Badge{text="双列"} end,
        expanded=function() return P.Badge{text="宽屏"} end},
    P.Slider{id="adaptive.width",label="容器宽度",
        width=224,min=120,max=224,model=w},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## AutoGrid · 流式网格

宽度变化时按最小列宽重新分栏，末行保留相同列宽。

常用属性  width · minWidth · maxColumns · gap · children

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local w = ui.state(222)
local function tile(name:string)
    return P.Card{padding=9, P.Text{text=name}}
end
local view = ui.Column{gap=10,
    P.AutoGrid{width=w,minWidth=66,gap=8,
        tile("东翼"),tile("中庭"),tile("西翼")},
    P.Slider{id="grid.width",label="网格宽度",
        width=222,min=117,max=222,model=w},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## SplitView · 主从布局

宽屏并排显示，窄屏只保留当前面板。试着缩小宽度再打开详情。

常用属性  width · splitAt · master · detail · showDetail

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local open = ui.state(false)
local w = ui.state(222)
local view = ui.Column{gap=12,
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
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## SafeArea · 安全区域

由宿主传入四边留白，示例中的浅色区域代表不可放置内容的边缘。

常用属性  width · height · insets · render · background

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local view = P.SafeArea{width=220,height=112,background="$soft",
    insets={top=18,bottom=12,left=14,right=14},
    render=function(box)
        return ui.Column{style={width=box.width,
            height=box.height,background="$surface",
            align_items="center",justify_content="center"},
            P.Text{text=box.width.." × "..box.height}}
    end,
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## NavigationBar · 顶部导航栏

返回和操作按钮各占 44 个单位。点书签切换收藏，返回时恢复展厅标题。

常用属性  title · onBack · icon · actionLabel · onAction

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local title = ui.state("雕塑厅")
local view = P.NavigationBar{id="bar",width=224,title=title,
    backLabel="返回展厅",onBack=function() title:set("展厅") end,
    icon="bookmark",actionLabel="切换收藏",
    onAction=function()
        title:set(if title:get()=="已收藏" then "雕塑厅" else "已收藏")
    end,
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## TabBar · 底部标签栏

用 2 到 5 个带图标的目的地切换主页面。与桌面侧栏绑定同一个选中值。

常用属性  model · items · width · disabled · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local page = ui.state("rooms")
local view = P.TabBar{id="bottom",model=page,width=228,items={
    {key="rooms",icon="grid",text="展厅"},
    {key="likes",icon="heart",text="收藏"},
    {key="pass",icon="ticket",text="门票"},
}}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## ListRow · 触控列表行

图标、标题和辅助文字属于同一个点击区域。按一下切换导览状态。

常用属性  title · subtitle · value · icon · onClick

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local audio = ui.state(false)
local view = P.ListRow{id="audioguide",width=228,icon="book",
    title="语音导览",subtitle="法语 · 12 分钟",
    value=ui.binding(function()
        return if audio:get() then "已启用" else "关闭"
    end),
    onClick=function() audio:set(not audio:get()) end,
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## PickerList · 勾选列表

适用于少量互斥选项，整行响应触控。勾号和颜色共同标记选中项。

常用属性  model · items · width · disabled · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local lang = ui.state("zh")
local view = P.PickerList{id="locales",width=226,model=lang,items={
    {key="zh",text="中文"},
    {key="fr",text="Français"},
    {key="en",text="English"},
}}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## PageControl · 分页圆点

每个指示点可独立点选。页数较多时，显示区间随当前页移动。

常用属性  model · pages · visible · labels · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local page = ui.state(2)
local view = ui.Column{gap=8,style={align_items="center"},
    P.Text{text=ui.binding(function()
        return "图版  " .. page:get() .. " / 8"
    end)},
    P.PageControl{id="dots",model=page,pages=8,visible=5},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## BottomSheet · 底部面板

把受控面板放进页面底部的布局槽。关闭再打开，选择仍然保留。

常用属性  open · title · width · onDismiss · children

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local shown = ui.state(true)
local n = ui.state(1)
local view = ui.Column{gap=4,style={align_items="center"},
    P.Button{id="show.pass",text="选择人数",height=44,
        onClick=function() shown:set(true) end},
    P.BottomSheet{id="pass",open=shown,width=222,title="参观人数",
        P.Stepper{id="pass.count",model=n,size="lg",min=1,max=8}},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## ActionSheet · 操作面板

点选一项会收起面板并返回对应的 key。取消只关闭，危险动作由调用方确认。

常用属性  open · title · items · onSelect · onDismiss

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local open = ui.state(false)
local title = ui.state("整理清单")
local view = ui.Column{style={align_items="center"},gap=4,
    P.Button{id="show.sort",text=title,height=44,
        onClick=function() open:set(true) end},
    P.ActionSheet{id="sort",width=222,title="排序方式",open=open,
        items={{key="date",text="按日期"},{key="name",text="按名称"}},
        onSelect=function(key)
            title:set(if key=="date" then "按日期" else "按名称")
        end},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Keypad · 数字键盘

票号以字符串保存，可保留前导零。达到长度上限后仍能清空和退格。

常用属性  model · maxLength · decimal · disabled · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local code = ui.state("02")
local view = ui.Column{gap=6,style={align_items="center"},
    P.Text{text=ui.binding(function()
        return "票号  " .. code:get()
    end),role="title"},
    P.Keypad{id="digits",model=code,width=216,maxLength=6},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Breadcrumb · 面包屑

点击上级路径返回对应层级，末级名称只用于指示当前位置。

常用属性  items · width · disabled · onSelect

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local level = ui.state("作品")
local view = ui.Column{gap=10,
    P.Breadcrumb{id="trail",items={
        {key="馆藏",text="馆藏"},{key="东翼",text="东翼"},
        {key="作品",text="作品"}},
        onSelect=function(key) level:set(key) end},
    P.Text{role="small",text=ui.binding(function()
        return "最近访问 · "..level:get()
    end)},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Steps · 步骤导航

用编号和勾号区分当前步骤与已完成的步骤。线性模式只允许前进一步。

常用属性  model · items · linear · width · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local step = ui.state("date")
local view = P.Steps{id="plan",model=step,width=228,linear=true,
    items={{key="date",text="日期"},{key="who",text="访客"},
        {key="pay",text="确认"}}}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## SideNav · 侧边导航

将文字、图标、计数和快捷键组合成同一条导航。选中项通过 key 持久化。

常用属性  items · model · detail · width · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local section = ui.state("works")
local view = P.SideNav{id="rail",model=section,width=222,items={
    {key="works",icon="layers",text="全部作品",detail="42"},
    {key="star",icon="heart",text="收藏",detail="8"},
    {key="note",icon="book",text="笔记",detail="3"},
}}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Toolbar · 工具栏

给一组操作统一分派命令，用分隔线区分用途。每个图标都提供可读的动作名称。

常用属性  items · onSelect · height · divider · disabled

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local mode = ui.state("列表")
local view = ui.Column{gap=10,style={align_items="center"},
    P.Toolbar{id="tools",items={
        {key="列表",icon="list",label="列表"},
        {key="网格",icon="grid",label="网格"},
        {key="分层",icon="layers",label="分层"},
        {key="恢复",icon="reset",label="恢复列表",divider=true}},
        onSelect=function(key) mode:set(if key=="恢复" then "列表" else key) end},
    P.Text{text=mode,role="small"},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## CommandPalette · 命令面板

按名称或别名筛选，按回车执行第一条可用命令。禁用项可见但不会被提交。

常用属性  query · items · keywords · limit · onSelect

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local term = ui.state("")
local last = ui.state("输入 heart 试试")
local view = ui.Column{gap=6,
    -- 为两条命令预留空间，筛选时搜索框和提示保持原位。
    ui.Column{style={height=124},
        P.CommandPalette{id="cmd",width=232,query=term,limit=2,
            items={{key="收藏",text="加入收藏",icon="heart",keywords="heart"},
                {key="归档",text="归档作品",icon="book",keywords="archive"}},
            onSelect=function(key) last:set("已"..key) end},
    },
    P.Text{role="small",text=last},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Accordion · 手风琴

多组内容共用一个展开状态。再次点击当前标题可收起，也可指定始终展开一项。

常用属性  model · items · content · required · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local item = ui.state("open")
local view = P.Accordion{id="hours",width=220,model=item,items={
    {key="open",text="开放时间",
        content=P.Text{role="small",text="周三至周一  09:00 – 18:00"}},
    {key="entry",text="入馆须知",
        content=P.Text{role="small",text="请提前十分钟到达入口。"}},
}}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## DatePicker · 日期选择

日期用 YYYY-MM-DD 保存。更改月份或年份时自动调整到有效日期，试试闰年的 2 月 29 日。

常用属性  model · width · disabled · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local day = ui.state("2028-02-29")
local view = P.DatePicker{id="date",model=day,width=214}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## TimePicker · 时间选择

时间用 24 小时制 HH:MM 保存。分钟进位会更新小时，跨过午夜后从零时开始。

常用属性  model · minuteStep · width · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local time = ui.state("23:55")
local view = P.TimePicker{id="time",model=time,minuteStep=5,width=214}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## FilterChips · 多选筛选

点击标签可以追加或移除筛选项。达到上限会禁用其余选项，已选项仍可取消。

常用属性  model · items · max · width · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local selected = ui.state({"油画"})
local view = P.FilterChips{id="media",model=selected,max=2,width=228,
    items={{key="油画",text="油画"},{key="素描",text="素描"},
        {key="雕塑",text="雕塑"},{key="装置",text="装置"}}}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## TagInput · 标签输入

输入文字并回车。空白和已有标签不会重复加入，点击标签即可移除。

常用属性  model · draft · max · placeholder · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local tags = ui.state({"文艺复兴","意大利"})
local draft = ui.state("")
local view = P.TagInput{id="tags",width=224,max=4,
    model=tags,draft=draft}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Rating · 星级评分

用整颗星评分。允许清空时，再次点击当前星级即可撤销评分。

常用属性  model · max · clearable · disabled · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local score = ui.state(3)
local view = ui.Column{gap=6,style={align_items="center"},
    P.Rating{id="stars",model=score,clearable=true},
    P.Text{role="small",text=ui.binding(function()
        return if score:get()==0 then "尚未评分" else score:get().." / 5"
    end)},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## NumberField · 数值输入

可直接输入或步进调整。按回车提交，超出范围的值会限制在边界，非法输入会恢复原值。

常用属性  model · draft · min · max · step

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local n = ui.state(24)
local draft = ui.state(nil :: string?)
local view = P.NumberField{id="quota",label="名额",model=n,
    draft=draft,min=0,max=60,step=2,width=222}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## InlineEdit · 行内编辑

先编辑草稿，确认后才更新原文。空白内容无法保存，取消会完整保留原值。

常用属性  model · draft · label · disabled · onChange

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local title = ui.state("雕塑与光")
local draft = ui.state(nil :: string?)
local view = P.InlineEdit{id="rename",label="修改标题",
    model=title,draft=draft,width=224}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Statistic · 指标数字

展示格式化数值、单位和同比变化。增减幅度同时提供符号和配色。

常用属性  value · unit · delta · deltaUnit · caption

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local view = P.Statistic{title="本月参观人数",value="12,480",
    unit="人",delta=18.6,caption="较上月"}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Meter · 分段仪表

在有限容量下展示占用率。达到预警值后改变颜色，旁边保留精确百分比。

常用属性  value · min · max · segments · warningAt

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local used = ui.state(76)
local view = ui.Column{gap=16,
    P.Meter{label="展厅容量",width=216,value=used,
        segments=16,warningAt=85},
    P.Slider{id="capacity",label="容量",width=216,model=used},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## ProgressRing · 环形进度

从正上方开始绘制进度弧，超过上下限时保持在 0% 和 100% 之间。

常用属性  value · min · max · stroke · size

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local done = ui.state(68)
local view = ui.Row{gap=18,style={align_items="center"},
    P.ProgressRing{value=done,label="导览进度"},
    P.Button{id="ring.next",text="下一站",variant="outline",
        onClick=function()
            done:set(if done:get()>=100 then 0 else done:get()+16)
        end},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Timeline · 时间线

串联参观行程，标注当前站点。可用状态绑定当前标记和辅助说明。

常用属性  items · time · title · current · detail

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local view = P.Timeline{width=222,items={
    {time="09:00",title="金字塔入口"},
    {time="09:30",title="古希腊雕塑",detail="德农馆 · 一层",current=true},
    {time="11:00",title="玻璃中庭"},
}}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## DescriptionList · 信息清单

在两列间分配标签和内容宽度，适合展品属性、订单详情和设置摘要。

常用属性  items · labelWidth · dividers · width

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local view = P.DescriptionList{width=222,labelWidth=58,items={
    {label="编号",value="MR  328"},
    {label="年代",value="公元前 2 世纪"},
    {label="材质",value="帕罗斯大理石"},
}}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## Toast · 操作回执

消息由应用决定何时出现和关闭。可以提供可撤销的动作，不在包内启动定时器。

常用属性  open · text · onDismiss · actionLabel · onAction

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local open = ui.state(true)
local label = ui.state("已归档")
local view = ui.Column{gap=10,style={align_items="center"},
    P.Button{id="archive.again",text=label,variant="outline",
        onClick=function()
            label:set("已归档")
            open:set(true)
        end},
    P.Toast{id="archive",width=226,open=open,text="已归档",
        actionLabel="撤销",onAction=function() label:set("已撤销") end},
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```

## QueryState · 请求状态

直接绑定 query.result。预览使用本地快照，点击重试进入成功分支，无需网络。

常用属性  result · render · retry · loading · cancelled

```luau
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local result = ui.state({status="error",error="未能读取展签",
    data=""})
local view = P.QueryState{id="record",width=216,result=result,
    retry=function()
        result:set({status="success",error="",data="展签已就绪"})
    end,
    render=function(data:string?)
        return P.Badge{tone="success",text=data or "无内容"}
    end,
}
return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
```
