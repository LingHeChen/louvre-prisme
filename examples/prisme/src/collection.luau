--!strict
local ui = require("ui")
local P = require("prisme")
local M = require("./studio")
local panel = require("./panels")
local views: {[string]:ui.Node} = require("./samples") :: any
local snippets: {[string]:string} = require("./snippets") :: any

local groups={"操作与导航","选择与表单","布局与内容","状态与图形","自适应布局","移动与触控","导航与命令","编辑与筛选","数据与反馈"}
local catalog={
    {key="Button", title="按钮", group=1,
        description="用文字和图标表达动作。试着加入几件作品，再清空清单。", props="variant · size · icon · trailing · onClick"},
    {key="IconButton", title="图标按钮", group=1,
        description="只显示图形的动作要提供可读的 label。点一下爱心切换收藏。", props="icon · label · round · solid · onClick"},
    {key="Stepper", title="步进器", group=1,
        description="用加减按钮微调数值。到达上下限时，对应按钮自动禁用。", props="model · min · max · step · format"},
    {key="Tabs", title="标签导航", group=1,
        description="用下划线标记当前位置。每一个选项都可以拥有独立快捷键。", props="model · items · width · gap · surface"},
    {key="Segmented", title="分段选择", group=1,
        description="在少量互斥的视图或选项之间切换。标题和图标可以组合使用。", props="model · items · width · height · onChange"},
    {key="Pagination", title="分页器", group=1,
        description="页码从 1 开始。列表有首尾边界，轮播画册可以开启 loop。", props="model · pages · loop · showCount"},
    {key="Field", title="单行输入", group=2,
        description="原生输入框可以组合标题、占位文字、错误和帮助提示。", props="model · title · hint · invalid · onSubmit"},
    {key="Search", title="搜索框", group=2,
        description="输入后显示清除按钮。点击清除和键盘编辑更新同一个状态。", props="model · placeholder · clearable · onChange"},
    {key="TextArea", title="多行输入", group=2,
        description="用多行文本记录内容，支持换行和原生选区操作。", props="model · title · height · placeholder"},
    {key="Checkbox", title="复选框", group=2,
        description="用于独立选择项。点击文字或方框都可以改变同一个布尔值。", props="model · text · label · disabled"},
    {key="Switch", title="开关", group=2,
        description="设置变更立即生效。通过 label 明确开关控制的对象。", props="model · label · onChange · disabled"},
    {key="RadioGroup", title="单选组", group=2,
        description="从多个选项中选择一项，选中的值始终对应选项的 key。", props="model · items · gap · wrap · onChange"},
    {key="Select", title="下拉选择", group=2,
        description="在布局内展开列表，选中后自动收起。选择与展开状态可以分别控制。", props="model · expanded · items · maxVisible"},
    {key="Slider", title="滑杆", group=2,
        description="拖动滑块调节连续数值，用绑定在旁边同步显示结果。", props="model · min · max · label · onChange"},
    {key="Swatch", title="色样选择", group=2,
        description="圆环标记选中项。色值和选中的业务值可以分别设置。", props="model · value · color · label · size"},
    {key="Text", title="文字", group=3,
        description="用角色定义层级。字号、字重和颜色也可以分别指定。", props="text · role · color · size · weight"},
    {key="Icon", title="图标", group=3,
        description="基于 24 单位网格绘制的矢量图标。完整图谱收录在设计规范中。", props="name · size · color · stroke · solid"},
    {key="Facet", title="折光图案", group=3,
        description="用矢量切面和日轮构成封面图案。默认跟随主题，也可以单独指定颜色。", props="color · foreground · shadow · width · height"},
    {key="Rule", title="分隔线", group=3,
        description="水平线默认占满容器。设置 vertical 后可在同一行分隔不同信息。", props="vertical · length · color"},
    {key="Card", title="卡片", group=3,
        description="以一条细线收拢相关内容。标题、操作区和正文均可组合。", props="title · action · padding · gap · width"},
    {key="Avatar", title="头像", group=3,
        description="用首字、缩写或图标表示人物与机构。建议控制在一到两个字符。", props="text · icon · size · background · color"},
    {key="Disclosure", title="折叠面板", group=3,
        description="点击标题展开或收起正文。展开状态由外部持有。", props="model · title · shortcut · gap"},
    {key="Badge", title="状态标记", group=4,
        description="用短文字呈现状态。圆点和颜色只是额外提示。", props="text · tone · dot · round"},
    {key="Notice", title="提示条", group=4,
        description="将重要信息放在相关内容附近，可附带一个纠正操作。", props="title · text · tone · action · icon"},
    {key="Empty", title="空状态", group=4,
        description="说明当前为空的原因，必要时提供下一个可执行动作。", props="title · text · icon · action"},
    {key="Progress", title="进度条", group=4,
        description="用于有明确总量的操作。传入数值、状态或计算结果。", props="value · min · max · label · color"},
    {key="Spinner", title="加载指示", group=4,
        description="用于时长未知的任务。试着关闭动画，检查静止时的反馈。", props="id · running · label · color · size"},
    {key="Sparkline", title="迷你趋势图", group=4,
        description="等距采样，以圆点强调最近一次数值。等值序列画在中线。", props="values · label · width · height · color"},
    {key="Adaptive", title="响应式视图", group=5,
        description="拖动预览宽度切换布局。按容器可用宽度选择渲染函数，不依赖设备型号。", props="width · compact · regular · expanded · regularAt"},
    {key="AutoGrid", title="流式网格", group=5,
        description="宽度变化时按最小列宽重新分栏，末行保留相同列宽。", props="width · minWidth · maxColumns · gap · children"},
    {key="SplitView", title="主从布局", group=5,
        description="宽屏并排显示，窄屏只保留当前面板。试着缩小宽度再打开详情。", props="width · splitAt · master · detail · showDetail"},
    {key="SafeArea", title="安全区域", group=5,
        description="由宿主传入四边留白，示例中的浅色区域代表不可放置内容的边缘。", props="width · height · insets · render · background"},
    {key="NavigationBar", title="顶部导航栏", group=6,
        description="返回和操作按钮各占 44 个单位。点书签切换收藏，返回时恢复展厅标题。", props="title · onBack · icon · actionLabel · onAction"},
    {key="TabBar", title="底部标签栏", group=6,
        description="用 2 到 5 个带图标的目的地切换主页面。与桌面侧栏绑定同一个选中值。", props="model · items · width · disabled · onChange"},
    {key="ListRow", title="触控列表行", group=6,
        description="图标、标题和辅助文字属于同一个点击区域。按一下切换导览状态。", props="title · subtitle · value · icon · onClick"},
    {key="PickerList", title="勾选列表", group=6,
        description="适用于少量互斥选项，整行响应触控。勾号和颜色共同标记选中项。", props="model · items · width · disabled · onChange"},
    {key="PageControl", title="分页圆点", group=6,
        description="每个指示点可独立点选。页数较多时，显示区间随当前页移动。", props="model · pages · visible · labels · onChange"},
    {key="BottomSheet", title="底部面板", group=6,
        description="把受控面板放进页面底部的布局槽。关闭再打开，选择仍然保留。", props="open · title · width · onDismiss · children"},
    {key="ActionSheet", title="操作面板", group=6,
        description="点选一项会收起面板并返回对应的 key。取消只关闭，危险动作由调用方确认。", props="open · title · items · onSelect · onDismiss"},
    {key="Keypad", title="数字键盘", group=6,
        description="票号以字符串保存，可保留前导零。达到长度上限后仍能清空和退格。", props="model · maxLength · decimal · disabled · onChange"},
    {key="Breadcrumb", title="面包屑", group=7,
        description="点击上级路径返回对应层级，末级名称只用于指示当前位置。", props="items · width · disabled · onSelect"},
    {key="Steps", title="步骤导航", group=7,
        description="用编号和勾号区分当前步骤与已完成的步骤。线性模式只允许前进一步。", props="model · items · linear · width · onChange"},
    {key="SideNav", title="侧边导航", group=7,
        description="将文字、图标、计数和快捷键组合成同一条导航。选中项通过 key 持久化。", props="items · model · detail · width · onChange"},
    {key="Toolbar", title="工具栏", group=7,
        description="给一组操作统一分派命令，用分隔线区分用途。每个图标都提供可读的动作名称。", props="items · onSelect · height · divider · disabled"},
    {key="CommandPalette", title="命令面板", group=7,
        description="按名称或别名筛选，按回车执行第一条可用命令。禁用项可见但不会被提交。", props="query · items · keywords · limit · onSelect"},
    {key="Accordion", title="手风琴", group=7,
        description="多组内容共用一个展开状态。再次点击当前标题可收起，也可指定始终展开一项。", props="model · items · content · required · onChange"},
    {key="DatePicker", title="日期选择", group=8,
        description="日期用 YYYY-MM-DD 保存。更改月份或年份时自动调整到有效日期，试试闰年的 2 月 29 日。", props="model · width · disabled · onChange"},
    {key="TimePicker", title="时间选择", group=8,
        description="时间用 24 小时制 HH:MM 保存。分钟进位会更新小时，跨过午夜后从零时开始。", props="model · minuteStep · width · onChange"},
    {key="FilterChips", title="多选筛选", group=8,
        description="点击标签可以追加或移除筛选项。达到上限会禁用其余选项，已选项仍可取消。", props="model · items · max · width · onChange"},
    {key="TagInput", title="标签输入", group=8,
        description="输入文字并回车。空白和已有标签不会重复加入，点击标签即可移除。", props="model · draft · max · placeholder · onChange"},
    {key="Rating", title="星级评分", group=8,
        description="用整颗星评分。允许清空时，再次点击当前星级即可撤销评分。", props="model · max · clearable · disabled · onChange"},
    {key="NumberField", title="数值输入", group=8,
        description="可直接输入或步进调整。按回车提交，超出范围的值会限制在边界，非法输入会恢复原值。", props="model · draft · min · max · step"},
    {key="InlineEdit", title="行内编辑", group=8,
        description="先编辑草稿，确认后才更新原文。空白内容无法保存，取消会完整保留原值。", props="model · draft · label · disabled · onChange"},
    {key="Statistic", title="指标数字", group=9,
        description="展示格式化数值、单位和同比变化。增减幅度同时提供符号和配色。", props="value · unit · delta · deltaUnit · caption"},
    {key="Meter", title="分段仪表", group=9,
        description="在有限容量下展示占用率。达到预警值后改变颜色，旁边保留精确百分比。", props="value · min · max · segments · warningAt"},
    {key="ProgressRing", title="环形进度", group=9,
        description="从正上方开始绘制进度弧，超过上下限时保持在 0% 和 100% 之间。", props="value · min · max · stroke · size"},
    {key="Timeline", title="时间线", group=9,
        description="串联参观行程，标注当前站点。可用状态绑定当前标记和辅助说明。", props="items · time · title · current · detail"},
    {key="DescriptionList", title="信息清单", group=9,
        description="在两列间分配标签和内容宽度，适合展品属性、订单详情和设置摘要。", props="items · labelWidth · dividers · width"},
    {key="Toast", title="操作回执", group=9,
        description="消息由应用决定何时出现和关闭。可以提供可撤销的动作，不在包内启动定时器。", props="open · text · onDismiss · actionLabel · onAction"},
    {key="QueryState", title="请求状态", group=9,
        description="直接绑定 query.result。预览使用本地快照，点击重试进入成功分支，无需网络。", props="result · render · retry · loading · cancelled"},
}
local expanded=ui.state(false)
local function current():number
    for i,row in ipairs(catalog) do
        if row.key==M.selected:get() then return i end
    end
    return 1
end
local function selectEntry(i:number)
    M.selected:set(catalog[i].key)
    expanded:set(false)
end
local function matched():{number}
    local q=string.lower(M.filter:get()):match("^%s*(.-)%s*$") or ""
    local result:{number}={}
    for i,item in ipairs(catalog) do
        local haystack=string.lower(item.key.." "..item.title.." "..groups[item.group].." "..item.props)
        local matches=true
        for word in string.gmatch(q,"%S+") do
            if not string.find(haystack,word,1,true) then
                matches=false
                break
            end
        end
        if matches then table.insert(result,i) end
    end
    return result
end

local function itemButton(w:number,index:number):ui.Node
    local item=catalog[index]
    local key=item.key
    local active=key==M.selected:get()
    local ink=if active then "$accent" else "$text"
    return ui.Button{id="entry."..key,label=key.." "..item.title,
        onClick=function() selectEntry(index) end,
        style={height=if w<205 or w>250 then 44 else 38,width=w,padding=0,flex_direction="row",align_items="center",
            background=if active then "$soft" else "$background",color=ink,
            hover_background="$soft",active_background="$border",border_radius=5,focus_color="$focus"},
        M.h(11),P.Text{text=key,size=if w<220 then 13 else 14,weight=if active then 610 else 465,color=ink},ui.Spacer(),
        P.Text{text=item.title,role="caption",color=if active then "$accent" else "$muted"},M.h(12),
    }
end

local function rail(w:number, compact:boolean):ui.Node
    local function menu():ui.Node
        local matches=matched()
        if #matches==0 then
            return P.Empty{id="no.results",icon="search",title="没有匹配项",action=P.Button{
                id="show.all",text="清除筛选",variant="soft",size="sm",onClick=function() M.filter:set("") end}}
        end
        local size=if compact then 218 else math.clamp(M.height:get()-242,230,900)
        local entries:any={id=if M.filter:get()=="" then "index" else "filtered",
            gap=1,style={height=size,width=w}}
        local last=0
        for _,i in ipairs(matches) do
            local group=catalog[i].group
            if group~=last then
                table.insert(entries,(M.v(if last==0 then 3 else 16)))
                table.insert(entries,ui.Row{style={align_items="center",height=25},
                    M.h(10),P.Text{text=groups[group],size=12,color="$muted",weight=560}})
                table.insert(entries,(M.v(3)))
                last=group
            end
            table.insert(entries,itemButton(w,i))
        end
        return ui.Scroll(entries)
    end
    return M.column(w,14,{
        P.Search{id="filter",width=w,model=M.filter,placeholder="搜索组件或属性",
            onSubmit=function()
                local index=matched()[1]
                if index then selectEntry(index) end
            end},
        ui.binding(menu),
    })
end

local heights:{[string]:number}={
    Empty=174,Card=178,Select=185,DatePicker=174,AutoGrid=226,BottomSheet=210,
    Keypad=245,ActionSheet=278,SideNav=160,CommandPalette=178,PickerList=190,TagInput=224,
}
local function detail(w:number, small:boolean):ui.Node
    local i=current()
    local item=catalog[i]
    local name,title=item.key,item.title
    local code=snippets[name]
    local tight=w<450
    local padding=if tight then 14 else 22
    local inner=w-padding*2-2
    local head=M.row(w,12,{
        P.Text{id="specimen.name",text=name,role="display",size=if tight then 24 else 35},
        P.Text{text=title,role="title",size=if tight then 14 else 17,color="$muted"},ui.Spacer(),
        M.compactButton("specimen.previous","left","上一组件",function() selectEntry((i-2)%#catalog+1) end),
        M.compactButton("specimen.next","right","下一组件",function() selectEntry(i%#catalog+1) end),
    })
    if tight then
        head=M.column(w,6,{
            M.row(w,8,{P.Text{id="specimen.name",text=name,role="heading",size=23},ui.Spacer(),
                M.compactButton("specimen.previous","left","上一组件",function() selectEntry((i-2)%#catalog+1) end),
                M.compactButton("specimen.next","right","下一组件",function() selectEntry(i%#catalog+1) end)}),
            P.Text{text=title,role="label"},
        })
    end
    return M.column(w,0,{
        M.row(w,9,{P.Text{text=string.format("%02d   /   %02d",i,#catalog),role="eyebrow"},
            P.Rule{length=28,color="$accent"},P.Text{text=groups[item.group],role="caption"}}),
        M.v(9),head,M.v(7),P.Text{text=item.description,color="$muted",width=w},M.v(22),
        P.Card{padding=padding,width=w,gap=12,
            M.row(inner,9,{P.Text{text="交互预览",role="label"},ui.Spacer(),
                P.Badge{text="LIVE",tone="success",dot=true,round=true}}),
            ui.Column{style={width=inner,height=heights[name] or 138,
                align_items="center",justify_content="center"},views[name]},
            P.Rule(),P.Text{text=item.props,role="small",width=inner},
        },
        M.v(18),panel.block(w,"copy.script","Luau",code,function() return panel.script(code) end),
        M.v(if small then 24 else 44),
    })
end

return function(w:number):ui.Node
    local compact=w<740
    if compact then
        return M.column(w,15,{M.v(2),
            M.row(w,10,{M.lead("组件库","",true),ui.Spacer(),
                P.Button{id="directory",variant="outline",size="sm",icon="list",
                    text=ui.binding(function() return if expanded:get() then "收起目录" else "全部组件" end),
                    onClick=function() expanded:set(not expanded:get()) end}}),
            ui.binding(function() return if expanded:get() then rail(w,true) else M.v(0) end),
            ui.binding(function() return detail(w,true) end),
        })
    end
    local left=if w<930 then 206 else 238
    local gap=if w<930 then 30 else 52
    local side=M.column(left,19,{
        M.row(left,8,{M.lead("组件库",""),ui.Spacer(),P.Badge{text=tostring(#catalog),round=true}}),
        rail(left,false),
    })
    return M.column(w,0,{M.v(32),ui.Row{gap=gap,style={width=w},side,
        ui.binding(function() return detail(w-left-gap,false) end)}})
end
