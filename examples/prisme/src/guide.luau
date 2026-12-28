--!strict
local ui = require("ui")
local P = require("prisme")
local M = require("./studio")
local panel = require("./panels")
local snippet = require("./snippets")

local install = [[louvre new prisme-demo
cd prisme-demo
louvre add prisme --github LingHeChen/louvre-prisme@v0.2.1 --source]]
local run = [[louvre check .
louvre dev .]]
local questions = {
    {title="可以只安装组件吗？",model=ui.state(true),
        text="可以。prisme 只包含 Luau 代码、类型和许可。展厅图片与剪贴板权限都属于示例应用。"},
    {title="怎样切换主题？",model=ui.state(false),
        text='在事件中调用 P.theme{scheme="grenat", mode="dark"}。使用 P.palette 读取配色不会改变应用。'},
    {title="怎样离线安装？",model=ui.state(false),
        text="把 prisme-0.2.1.lvpk 放进项目目录，再运行 louvre add prisme --path prisme-0.2.1.lvpk。"},
    {title="怎样生成桌面应用？",model=ui.state(false),
        text="关闭预览后运行 louvre build .，默认按当前桌面平台打包。随应用分发时请保留 MITNC-1.0 许可。"},
}

local function step(n:string,title:string):ui.Node
    return ui.Row{gap=11,style={align_items="center"},
        P.Text{text=n,color="$accent",size=14,weight=600},
        P.Text{text=title,role="title"},
    }
end

local function help(w:number):ui.Node
    local width=w-42
    local entries:any={width=w,padding=20,title="常见问题",gap=6}
    for i,entry in ipairs(questions) do
        table.insert(entries,P.Rule())
        table.insert(entries,P.Disclosure{id="answer."..i,model=entry.model,title=entry.title,
            P.Text{text=entry.text,role="small",width=width},M.v(5),
        })
    end
    local function row(keys:string,title:string)
        return M.row(width,12,{P.Text{text=title,role="small"},ui.Spacer(),P.Badge{text=keys,tone="neutral"}})
    end
    return M.column(w,16,{
        P.Card{width=w,title="展厅快捷键",padding=20,gap=13,
            row("⌘ / Ctrl  +  1 – 5","切换页面"),
            row("⌘ / Ctrl  +  7 – 9","切换主色"),
            row("⌘ / Ctrl  +  D","明暗模式"),
        },
        P.Card(entries),
        P.Button{id="to.catalog",variant="outline",text="浏览所有示例",trailing="right",
            width=w,onClick=function() M.open("Button") end},
    })
end

return function(w:number):ui.Node
    local wide=w>=830
    local gap=if wide then 34 else 20
    local side=if wide then math.max(305,math.floor(w*0.32)) else w
    local left=if wide then w-side-gap else w
    local guide=M.column(left,0,{
        step("01","安装 Prisme"),M.v(8),
        P.Text{text="安装 Louvre CLI 后，从 GitHub 导入指定版本。已有项目只需在项目目录运行最后一行。",
            color="$muted",width=left},M.v(14),
        panel.block(left,"install","Terminal",install),M.v(25),
        step("02","放入第一个组件"),M.v(8),
        P.Text{text="复制完整脚本，替换新项目里的 src/main.luau。脚本会带上当前配色。",
            color="$muted",width=left},M.v(14),
        panel.block(left,"copy.first","Luau",snippet.Stepper,function()
            return panel.script(snippet.Stepper)
        end),M.v(25),
        step("03","启动本地预览"),M.v(10),
        panel.block(left,"develop","Terminal",run),M.v(18),
        P.Text{role="small",width=left,text="现在可以改动参数并保存文件。关闭预览后，用 louvre build . 打包。"},
    })
    return M.column(w,0,{
        M.v(if wide then 30 else 20),
        panel.heading(w,"快速开始","Prisme 0.2.1    /    Louvre UI 0.6.0    /    MITNC-1.0"),
        M.v(25),
        ui.Row{gap=gap,style={width=w,wrap=true},guide,help(side)},
        M.v(36),
    })
end
