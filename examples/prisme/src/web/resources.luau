--!strict
-- Generated from Pocket and the lockfile by scripts/check_prisme.py --write.
local ui = require("ui")
local P = require("prisme")

-- The gallery embeds this exact view. Only the standalone entry below imports window.
local function pocket(width:ui.State<number>,height:ui.State<number>,insets:P.Insets?):ui.Node
    local page=ui.state("rooms")
    local selected=ui.state(1)
    local opened=ui.state(false)
    local saved=ui.state({} :: {[number]:boolean})
    local showTimes=ui.state(false)
    local slot=ui.state("10:30")
    local tabItems:{P.Item}={
        {key="rooms",text="展厅",icon="grid"},
        {key="saved",text="收藏",icon="heart"},
        {key="visit",text="行程",icon="ticket"},
    }
    local rooms={
        {title="光的形状",subtitle="中庭 · 玻璃装置",icon="prism" :: P.IconName,code="01",
            note="日光穿过切面，在地面投下不断移动的蓝色三角形。"},
        {title="石与风",subtitle="东翼 · 大理石",icon="layers" :: P.IconName,code="02",
            note="绕到雕像的侧面，看石材如何呈现衣褶和风的方向。"},
        {title="时间花园",subtitle="西翼 · 绘画",icon="image" :: P.IconName,code="03",
            note="退后几步。散落的笔触会逐渐连成一片黄昏的花园。"},
    }
    local function home()
        opened:set(false)
        showTimes:set(false)
    end
    local function toggle()
        local index=selected:get()
        local nextSaved=table.clone(saved:get())
        nextSaved[index]=not nextSaved[index]
        saved:set(nextSaved)
        if page:get()=="saved" and not nextSaved[index] then home() end
    end
    local function enter(index:number)
        selected:set(index)
        opened:set(true)
    end
    local function list(w:number,wide:boolean):ui.Node
        local favorites=page:get()=="saved"
        local body:any={gap=5,style={width=w}}
        if wide then
            table.insert(body,P.SideNav{id="pocket.rail",width=w,model=page,onChange=home,items={
                {key="rooms",text="展厅",icon="grid"},{key="saved",text="收藏",icon="heart"},
                {key="visit",text="行程",icon="ticket"}}})
            table.insert(body,P.Rule{length=w})
        end
        if not wide then
            table.insert(body,P.Facet{width=w,height=math.min(122,math.floor(w*0.34)),label="庭院的光影"})
        end
        if page:get()=="visit" then return ui.Column(body) end
        local count=0
        for i,room in ipairs(rooms) do
            if not favorites or saved:get()[i] then
                count+=1
                table.insert(body,P.ListRow{id="pocket.room."..i,title=room.title,
                    subtitle=room.subtitle,width=w,icon=room.icon,selected=if wide then selected:get()==i else nil,
                    onClick=function() enter(i) end})
            end
        end
        if count==0 then
            table.insert(body,P.Empty{title="还没有收藏",icon="heart",
                action=P.Button{id="pocket.explore",text="去展厅",height=44,onClick=function()
                    page:set("rooms")
                    home()
                end}})
        end
        return ui.Column(body)
    end
    local function detail(w:number):ui.Node
        local i=selected:get()
        local room=rooms[i]
        local liked=saved:get()[i]
        return ui.Column{gap=13,style={width=w},
            P.Facet{width=w,height=math.min(165,math.floor(w*0.42)),label=room.subtitle},
            P.Text{role="eyebrow",text="Nº "..room.code.."    /    "..room.subtitle},
            P.Text{text=room.title,role="heading"},
            P.Text{text=room.note,width=w,size=16,color="$muted"},
            P.Button{id="pocket.save",width=w,height=46,icon="heart",solid=liked==true,
                variant=if liked then "soft" else "primary",text=if liked then "取消收藏" else "加入收藏",
                onClick=toggle},
        }
    end
    local function visit(w:number):ui.Node
        if showTimes:get() then
            return P.BottomSheet{id="pocket.schedule",width=w,open=showTimes,title="选择到馆时间",
                P.TimePicker{id="pocket.slot",model=slot,width=w-22,minuteStep=15},
                P.Button{id="pocket.done",text="完成",width=w-22,height=46,
                    onClick=function() showTimes:set(false) end}}
        end
        local count=0
        for _,v in pairs(saved:get()) do if v then count+=1 end end
        return ui.Column{gap=20,style={width=w},
            P.Facet{width=w,height=98,label="行程封面"},
            P.DescriptionList{width=w,items={
                {label="参观入口",value="玻璃金字塔"},
                {label="到馆时间",value=slot},
                {label="收藏作品",value=tostring(count).." 件"}}},
            P.Button{id="pocket.edit",text="调整时间",height=46,width=w,icon="clock",
                onClick=function() showTimes:set(true) end},
        }
    end
    local function render(box:P.Layout):ui.Node
        local wide=box.size~="compact"
        local w=box.width
        local inside=w-32
        local planning=page:get()=="visit"
        local favorites=page:get()=="saved"
        local showBack=not wide and opened:get() and not planning
        local title=if planning then "我的行程" elseif showBack then "作品详情"
            elseif favorites then "我的收藏" else "参观导览"
        local body:ui.Node
        if wide then
            body=P.SplitView{width=inside,splitAt=568,masterWidth=218,gap=24,
                master=function(size) return list(size,true) end,
                detail=function(size)
                    if planning then return visit(size) end
                    if favorites and not saved:get()[selected:get()] then
                        return P.Empty{title="从左侧选择一件作品",icon="heart"}
                    end
                    return detail(size)
                end}
        elseif planning then
            body=visit(inside)
        elseif showBack then
            body=detail(inside)
        else
            body=list(inside,false)
        end
        return ui.Column{style={width=w,grow=true,background="$surface"},
            P.NavigationBar{id="pocket.nav",width=w,title=title,onBack=if showBack then home else nil,
                backLabel=if favorites then "返回收藏" else "返回展厅"},
            ui.Scroll{id="pocket.scroll."..page:get()..(if showBack then ".detail" else ".list"),
                style={width=w,grow=true,align_items="center"},
                ui.Div{style={height=8}},body,ui.Div{style={height=14}}},
            if wide then ui.Div{style={height=0}}
                else P.TabBar{id="pocket.tab",width=w,items=tabItems,model=page,onChange=home},
        }
    end
    return P.SafeArea{width=width,height=height,grow=true,insets=insets,background="$surface",render=render}
end

return {
    pocket=pocket,
    version=[==[0.2.1]==],
    digest=[==[b72e33ae53492aa0dcf341ff38df111cd9325ebbde3e7a0ff4907d15dd04aed3]==],
    repo=[==[LingHeChen/louvre-prisme]==],
    install=[==[louvre add prisme --github LingHeChen/louvre-prisme@v0.2.1 --source]==],
    prebuilt=[==[louvre add prisme --github LingHeChen/louvre-prisme@v0.2.1 --prebuilt]==],
    archive=[==[prisme-0.2.1.lvpk]==],
    intro=[==[# Prisme 0.2.1 · Louvre UI 0.6.0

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

组件包 SHA-256  `b72e33ae53492aa0dcf341ff38df111cd9325ebbde3e7a0ff4907d15dd04aed3`]==],
    source=[==[--!strict
local ui = require("ui")
local P = require("prisme")

-- The gallery embeds this exact view. Only the standalone entry below imports window.
local function pocket(width:ui.State<number>,height:ui.State<number>,insets:P.Insets?):ui.Node
    local page=ui.state("rooms")
    local selected=ui.state(1)
    local opened=ui.state(false)
    local saved=ui.state({} :: {[number]:boolean})
    local showTimes=ui.state(false)
    local slot=ui.state("10:30")
    local tabItems:{P.Item}={
        {key="rooms",text="展厅",icon="grid"},
        {key="saved",text="收藏",icon="heart"},
        {key="visit",text="行程",icon="ticket"},
    }
    local rooms={
        {title="光的形状",subtitle="中庭 · 玻璃装置",icon="prism" :: P.IconName,code="01",
            note="日光穿过切面，在地面投下不断移动的蓝色三角形。"},
        {title="石与风",subtitle="东翼 · 大理石",icon="layers" :: P.IconName,code="02",
            note="绕到雕像的侧面，看石材如何呈现衣褶和风的方向。"},
        {title="时间花园",subtitle="西翼 · 绘画",icon="image" :: P.IconName,code="03",
            note="退后几步。散落的笔触会逐渐连成一片黄昏的花园。"},
    }
    local function home()
        opened:set(false)
        showTimes:set(false)
    end
    local function toggle()
        local index=selected:get()
        local nextSaved=table.clone(saved:get())
        nextSaved[index]=not nextSaved[index]
        saved:set(nextSaved)
        if page:get()=="saved" and not nextSaved[index] then home() end
    end
    local function enter(index:number)
        selected:set(index)
        opened:set(true)
    end
    local function list(w:number,wide:boolean):ui.Node
        local favorites=page:get()=="saved"
        local body:any={gap=5,style={width=w}}
        if wide then
            table.insert(body,P.SideNav{id="pocket.rail",width=w,model=page,onChange=home,items={
                {key="rooms",text="展厅",icon="grid"},{key="saved",text="收藏",icon="heart"},
                {key="visit",text="行程",icon="ticket"}}})
            table.insert(body,P.Rule{length=w})
        end
        if not wide then
            table.insert(body,P.Facet{width=w,height=math.min(122,math.floor(w*0.34)),label="庭院的光影"})
        end
        if page:get()=="visit" then return ui.Column(body) end
        local count=0
        for i,room in ipairs(rooms) do
            if not favorites or saved:get()[i] then
                count+=1
                table.insert(body,P.ListRow{id="pocket.room."..i,title=room.title,
                    subtitle=room.subtitle,width=w,icon=room.icon,selected=if wide then selected:get()==i else nil,
                    onClick=function() enter(i) end})
            end
        end
        if count==0 then
            table.insert(body,P.Empty{title="还没有收藏",icon="heart",
                action=P.Button{id="pocket.explore",text="去展厅",height=44,onClick=function()
                    page:set("rooms")
                    home()
                end}})
        end
        return ui.Column(body)
    end
    local function detail(w:number):ui.Node
        local i=selected:get()
        local room=rooms[i]
        local liked=saved:get()[i]
        return ui.Column{gap=13,style={width=w},
            P.Facet{width=w,height=math.min(165,math.floor(w*0.42)),label=room.subtitle},
            P.Text{role="eyebrow",text="Nº "..room.code.."    /    "..room.subtitle},
            P.Text{text=room.title,role="heading"},
            P.Text{text=room.note,width=w,size=16,color="$muted"},
            P.Button{id="pocket.save",width=w,height=46,icon="heart",solid=liked==true,
                variant=if liked then "soft" else "primary",text=if liked then "取消收藏" else "加入收藏",
                onClick=toggle},
        }
    end
    local function visit(w:number):ui.Node
        if showTimes:get() then
            return P.BottomSheet{id="pocket.schedule",width=w,open=showTimes,title="选择到馆时间",
                P.TimePicker{id="pocket.slot",model=slot,width=w-22,minuteStep=15},
                P.Button{id="pocket.done",text="完成",width=w-22,height=46,
                    onClick=function() showTimes:set(false) end}}
        end
        local count=0
        for _,v in pairs(saved:get()) do if v then count+=1 end end
        return ui.Column{gap=20,style={width=w},
            P.Facet{width=w,height=98,label="行程封面"},
            P.DescriptionList{width=w,items={
                {label="参观入口",value="玻璃金字塔"},
                {label="到馆时间",value=slot},
                {label="收藏作品",value=tostring(count).." 件"}}},
            P.Button{id="pocket.edit",text="调整时间",height=46,width=w,icon="clock",
                onClick=function() showTimes:set(true) end},
        }
    end
    local function render(box:P.Layout):ui.Node
        local wide=box.size~="compact"
        local w=box.width
        local inside=w-32
        local planning=page:get()=="visit"
        local favorites=page:get()=="saved"
        local showBack=not wide and opened:get() and not planning
        local title=if planning then "我的行程" elseif showBack then "作品详情"
            elseif favorites then "我的收藏" else "参观导览"
        local body:ui.Node
        if wide then
            body=P.SplitView{width=inside,splitAt=568,masterWidth=218,gap=24,
                master=function(size) return list(size,true) end,
                detail=function(size)
                    if planning then return visit(size) end
                    if favorites and not saved:get()[selected:get()] then
                        return P.Empty{title="从左侧选择一件作品",icon="heart"}
                    end
                    return detail(size)
                end}
        elseif planning then
            body=visit(inside)
        elseif showBack then
            body=detail(inside)
        else
            body=list(inside,false)
        end
        return ui.Column{style={width=w,grow=true,background="$surface"},
            P.NavigationBar{id="pocket.nav",width=w,title=title,onBack=if showBack then home else nil,
                backLabel=if favorites then "返回收藏" else "返回展厅"},
            ui.Scroll{id="pocket.scroll."..page:get()..(if showBack then ".detail" else ".list"),
                style={width=w,grow=true,align_items="center"},
                ui.Div{style={height=8}},body,ui.Div{style={height=14}}},
            if wide then ui.Div{style={height=0}}
                else P.TabBar{id="pocket.tab",width=w,items=tabItems,model=page,onChange=home},
        }
    end
    return P.SafeArea{width=width,height=height,grow=true,insets=insets,background="$surface",render=render}
end

-- Standalone host
local window = require("window")
local width,height = ui.state(390),ui.state(640)
local top,right,bottom,left=ui.state(0),ui.state(0),ui.state(0),ui.state(0)
local safe:P.Insets={top=top,right=right,bottom=bottom,left=left}
window.on("resize",function(info)
    if info.width>0 and info.height>0 then
        width:set(math.clamp(math.floor(info.width),248,940))
        height:set(math.max(math.floor(info.height),168))
        -- Resize reports CSS safe-area insets on Web and content bounds on desktop.
        local edges=info.safeArea or {}
        top:set(edges.top or 0)
        right:set(edges.right or 0)
        bottom:set(edges.bottom or 0)
        left:set(edges.left or 0)
    end
end)
P.theme()
return ui.app{title="Prisme Pocket",width=390,height=640,
    root=ui.Column{web={tag="main"},style={grow=true,align_items="center"},pocket(width,height,safe)}}
]==],
}
