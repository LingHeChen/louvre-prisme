--!strict
local ui = require("ui")
local P = require("prisme")
local M = require("./studio")

local function heading(w:number, title:string, note:string):ui.Node
    return M.column(w,8,{
        P.Text{text=title,role="display",size=if w<500 then 28 else 35},
        P.Text{text=note,color="$muted",width=w},
    })
end

-- Copy a working Luau entry point including the selected theme. The preview
-- itself uses native nodes from samples.luau, never code evaluation.
local prelude=[=[local ui = require("ui")
local P = require("prisme")
P.theme{scheme="%s", mode="%s"}

]=]
local epilogue=[=[

return ui.app{title="Prisme", width=480, height=320,
    root=ui.Column{style={grow=true, background="$surface",
        align_items="center", justify_content="center"}, view}}
]=]
local function script(code:string):string
    return string.format(prelude,M.scheme:get(),M.mode:get())..code..epilogue
end

local function block(w:number, id:string, title:string, code:string, full:(()->string)?):ui.Node
    local pad=if w<430 then 14 else 21
    local inside=w-pad*2
    local small=w<420
    local bg=ui.binding(function() return if M.isDark:get() then "#101012" else "#1E1E23" end)
    local row:any={style={width=w,padding=pad,background=bg,border_radius=9},gap=12,
        M.row(inside,10,{
            P.Icon{name="code",size=18,color="#B9C5FF"},
            P.Text{text=title,role="label",color="#F8F6F2"},ui.Spacer(),
            P.Button{id=id,text=if full and not small then "复制完整脚本" else "复制",
                icon="copy",size="sm",variant="quiet",
                style={background="#313137",color="#F8F6F2",hover_background="#464752",active_background="#595A66"},
                onClick=function() M.copy(if full then full() else code) end},
        }),
        P.Rule{color="#3D3D43"},
    }
    local lines:any={gap=3,style={width=inside}}
    for line in string.gmatch(code.."\n","(.-)\n") do
        local ink=if line:find("^local ") then "#BEC9FF" elseif line:find("^%s*%-%-") then "#BFBFC6" else "#F3F1ED"
        table.insert(lines,P.Text{text=if line=="" then " " else line,
            width=inside,size=if small then 12 else 14,weight=460,color=ink})
    end
    table.insert(row,ui.Column(lines))
    return ui.Column(row)
end

return table.freeze({heading=heading,script=script,block=block})
