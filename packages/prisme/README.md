# Prisme

一套为 Louvre UI 编写的纯 Luau 组件。60 个组件、48 个矢量图标、9 种文字层级和 6 套配色，共用 Louvre 的状态与主题。库里没有图片、字体、原生扩展或网络请求。

[设计与演示](../../docs/PRISME.md) · [完整类型](types.luau) · [所有独立示例](../../docs/COMPONENTS.md) · [MITNC-1.0](LICENSE)

## 安装

准备好 [Louvre CLI 0.6.0](https://github.com/LingHeChen/louvre-ui/releases/tag/v0.6.0)。从 GitHub 固定版本安装。已有项目只需运行最后一行。

```sh
louvre new prisme-demo
cd prisme-demo
louvre add prisme --github LingHeChen/louvre-prisme@v0.2.1 --source
```

只下载 GitHub 发行包时，把 `--source` 换成 `--prebuilt`。如果已有 [组件包文件](https://github.com/LingHeChen/louvre-prisme/releases/download/v0.2.1/prisme-0.2.1.lvpk)，把它放在项目根目录，改用 `louvre add prisme --path ./prisme-0.2.1.lvpk`。`--path` 按项目目录解析。在团队项目里保留 `louvre.toml`、`louvre.lock` 及对应依赖来源。

把 `src/main.luau` 替换为下面的入口。桌面预览用 `louvre dev .`，浏览器预览用 `louvre dev . --web`。运行 `louvre build . --web` 生成静态站点，或用 `louvre build . --web --single-file` 导出可离线打开的 `dist/web.html`。

```luau
--!strict
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local visitors = ui.state(2)
local guide = ui.state(true)
local total = ui.binding(function()
    local amount = visitors:get() * 15 + (if guide:get() then 6 else 0)
    return "€ " .. amount
end)

return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$background",
        align_items="center", justify_content="center"},
        P.Card{width=320, title="参观计划",
            ui.Row{style={align_items="center", auto_width=false},
                P.Text{text="参观人数"}, ui.Spacer(),
                P.Stepper{id="visitors", model=visitors, min=1, max=8}},
            P.Checkbox{id="audio", model=guide, text="语音导览  + € 6"},
            P.Rule(),
            P.Text{text=total, role="value", color="$accent"},
        },
    },
}
```

## 选组件

| 场景 | 组件 | 主要参数 |
|---|---|---|
| 操作 | `Button`、`IconButton` | `text` 或 `icon` 和 `label`，`variant`、`size`、`onClick` |
| 数值输入 | `Stepper`、`Slider` | 数值 `model`、`min`、`max`，步进器支持 `step`、`format` |
| 单选导航 | `Tabs`、`Segmented`、`RadioGroup` | 字符串 `model`、`items`，每项包含唯一 `key` 和 `text` |
| 列表选择 | `Select` | 字符串 `model`、布尔 `expanded`、`items`、`maxVisible` |
| 翻页 | `Pagination` | 从 1 开始的页码 `model`、`pages`、`loop` |
| 输入文本 | `Field`、`Search`、`TextArea` | 字符串 `model`、`placeholder`、`title`、`hint`、`invalid` |
| 布尔值 | `Checkbox`、`Switch` | 布尔 `model`，方框支持 `text`，开关需传 `label` |
| 颜色 | `Swatch` | 字符串 `model`、选项 `value`、`color`、`label` |
| 内容层级 | `Text`、`Rule`、`Card` | 文字 `role`，分隔线 `vertical`，卡片 `title`、`action` 与子节点 |
| 人物与图形 | `Avatar`、`Icon`、`Facet` | 首字或图标、矢量图标名称、可缩放的折光画面 |
| 反馈 | `Badge`、`Notice`、`Empty` | 文字、语气 `tone`，提示和空状态可放入 `action` |
| 折叠 | `Disclosure` | 布尔 `model`、`title` 与子节点 |
| 数据与等待 | `Progress`、`Spinner`、`Sparkline` | `value`、`running`、至少两个有限数值组成的 `values` |

## 新增的自适应与交互组件

| 场景 | 组件 | 主要参数 |
|---|---|---|
| 响应式布局 | `Adaptive`、`SafeArea` | `width`、`height` 和 `insets`。前者选择渲染函数，后者留出四周空间 |
| 画廊布局 | `AutoGrid`、`SplitView` | `minWidth`、`gap`、`maxColumns` 控制网格。双栏设置 `master`、`detail`、`splitAt` 和 `showDetail` |
| 顶部与底部导航 | `NavigationBar`、`TabBar` | 返回与右侧操作用 `onBack`、`onAction`。底栏接收 2 至 5 项，每项含 `key`、`text`、`icon` |
| 触控选择 | `ListRow`、`PickerList`、`PageControl` | 列表项提供 `title`、`subtitle` 和 `onClick`。单选列表绑定键名，分页圆点绑定从 1 开始的页码 |
| 面板 | `BottomSheet`、`ActionSheet` | `open` 是布尔状态，前者接受子节点，后者需要 `items` 与 `onSelect`。关闭时触发 `onDismiss` |
| 数字键盘 | `Keypad` | 字符串 `model`，可选 `decimal`、`maxLength`。字符串保留前导零 |
| 路径与步骤 | `Breadcrumb`、`Steps`、`SideNav` | 路径点击调用 `onSelect(key)`，步骤和侧栏使用字符串 `model` |
| 工具与命令 | `Toolbar`、`CommandPalette`、`Accordion` | 工具按钮传 `icon` 和 `label`，命令面板提供 `query` 字符串状态，折叠组用 `model` 保存展开项的键 |
| 日期与时间 | `DatePicker`、`TimePicker` | 有效日期 `YYYY-MM-DD`、24 小时制 `HH:MM`。`minuteStep` 为小于 60 且能整除 60 的正整数 |
| 多选与标签 | `FilterChips`、`TagInput` | `model` 保存字符串数组。标签输入另传 `draft=ui.state("")` |
| 编辑 | `NumberField`、`InlineEdit`、`Rating` | 前两者接收 `draft=ui.state(nil :: string?)` 和独立的 `model`。评分可传 `max`、`clearable` |
| 指标 | `Statistic`、`Meter`、`ProgressRing` | 统计值和变化量、分段仪表、圆环进度。使用 `value` 和单位、范围或标签 |
| 记录与字段 | `Timeline`、`DescriptionList` | 事件含 `time`、`title` 与可选 `detail`。字段含 `label` 和 `value` |
| 操作与查询反馈 | `Toast`、`QueryState` | `open`、`onAction` 处理提示。`result` 可接收 `query` 包的查询快照状态，传 `render` 和可选的 `retry` |

## 适配容器

`P.layout{width=width, height=height, insets=insets}` 返回可用宽高、方向、`size`、建议列数和边距。`width`、`height` 和安全区的各边能传数字、状态或绑定。`P.Adaptive` 在布局分支缺省时回退到更窄的分支。默认分界点 `regularAt=600` 和 `expandedAt=960` 可以覆盖。`SplitView` 单独使用时默认在 680 展开。小窗口通过 `showDetail` 选择要显示的一栏。

`Adaptive` 的 `insets` 用于计算可用空间，实际留白由宿主或 `SafeArea` 布置。使用 `SafeArea.render(box)` 时，内层直接使用 `box.width` 和 `box.height`，避免重复扣除边距。应用状态放在布局分支外，宽度变化后依然可以读取同一份选择、收藏和表单数据。见 [Pocket 示例](../../examples/pocket)。

`BottomSheet` 和 `ActionSheet` 在页面布局内展开，关闭由调用方的 `open` 控制。可以将它们放在可滚动区域内。当前没有系统模态、手势拖拽或原生 iOS 宿主。

## 状态约定

- 在初始化阶段创建 `ui.state`，通过 `model` 传入。`ui.binding` 用于只读属性。不要在渲染或绑定函数内写状态。事件回调中的 `onChange(value)` 能读到已经更新的值。
- 给交互控件提供稳定的 `id`。组合控件用点号派生子 ID，如 `people.plus`、`section.map`、`room.item.painting` 和 `query.clear`。`Search` 和 `Select` 的容器分别使用 `<id>.search-frame` 和 `<id>.select-frame`，页面中要避免重名。
- [`Search`](https://linghechen.github.io/louvre-prisme/#component/Search) 由容器统一绘制边框，`model` 保存查询词。设置 `clearable=false` 隐藏清除操作，`clearLabel` 用于指定清除按钮的无障碍名称。`onChange` 同时处理文字编辑与点击清除。
- `Select` 在布局内展开。父容器应预留空间或可滚动。`expanded` 独立于当前选项，外部随时可以收起列表。
- `P.Card{...}`、`P.Disclosure{...}` 的数字索引位置接收节点。控件沿用原生输入、焦点及禁用行为。`P.IconButton` 要有能描述动作的 `label`。
- `P.Button` 与 `P.IconButton` 可用 `sm`、`md`、`lg` 三档。外观为 `primary`、`ink`、`outline`、`soft`、`quiet`、`danger`。`Badge` 与 `Notice` 的 `tone` 有 `accent`、`neutral`、`success`、`warning`、`danger`。
- `P.icons` 列出图标名。`solid=true` 仅适用于 `heart`、`bookmark`、`diamond`、`star`、`play`。`P.typeScale` 可查字阶。普通样式中的 `$accent`、`$text` 等跟随全局主题。

## 主题

`require("prisme")` 不会更改应用。`P.palette(options)` 返回只读色板，`P.theme(options)` 则调用 `ui.theme` 设置窗口所属运行时的主题。默认是浅色群青。

```luau
local P = require("prisme")
local red = P.palette{scheme="grenat", mode="dark"}
P.theme{scheme="malachite", mode="light"}
```

主色有 `outremer`、`grenat`、`malachite`，明暗可选 `light` 或 `dark`。如果需要改色，先用 `table.clone(P.palette())` 复制，再交给 `ui.theme`。同时检查 `onAccent` 与三种主色状态的对比度。
