--!strict
local ui = require("ui")
local P = require("prisme")
local M = require("./studio")
local panel = require("./panels")
local views: {[string]:ui.Node} = require("./samples") :: any
local snippets: {[string]:string} = require("./snippets") :: any

local book=require("./catalog")
local groups,catalog=book.groups,book.entries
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
