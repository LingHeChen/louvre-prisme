--!strict
-- This integration uses the GitHub packages at the revisions in louvre.lock.
-- All sample data stays in memory. No file, network or native permissions.
local ui = require("ui")
local task = require("task")
local statekit = require("statekit")
local forms = require("forms")
local datagrid = require("datagrid")
local treeview = require("treeview")
local history = require("history")
local query = require("query")

local scope=statekit.scope("prisme-studio")
local useLibrary=statekit.define("library",function(ctx:statekit.Context)
    local dark=ctx:state("dark",false)
    local filter=ctx:state("filter","")
    return {dark=dark,filter=filter}
end)
local session=useLibrary(scope)

type Titles = {[string]:string}
local titles:Titles={
    A01="月下庭院",A02="折光练习",A03="镜中之城",A04="风的方向",
    A05="玻璃花园",A06="光谱档案",A07="静物与黄铜",A08="海的记忆",
}
local rooms={"中庭","东翼","西翼"}
local versions=history.new(table.freeze(titles),{limit=24})
local current=ui.state("A01")
local function editor(key:string):forms.Form
    return forms.new({title=(versions.current:get() or titles)[key]},{
        title=function(value:string)
            if not value:find("%S") then return "请输入作品名称" end
            if (utf8.len(value) or 0)>12 then return "最多 12 个字" end
            return nil
        end,
    })
end
local draft=ui.state(editor(current:get()))
local visitors=query.new(function(key:string,_attempt:number)
    return task.defer(function():{number}
        local n=assert(tonumber(key:sub(2)))
        return {12+n*3,38,25+n,59,44+n*4,56,81-n*2}
    end)
end,{maxEntries=8})
local function selectKey(key:string)
    current:set(key)
    draft:set(editor(key))
    visitors:fetch(key)
end
local grid=datagrid.new{
    pageSize=4,
    columns={{title="编号",width=66},{title="作品",width=176},{title="位置",width=68}},
    load=function(spec)
        return task.defer(function()
            local values=versions.current:get() or titles
            local rows:{datagrid.Row}={}
            for i=1,8 do
                local key=string.format("A%02d",i)
                table.insert(rows,{key=key,cells={key,values[key],rooms[(i-1)%#rooms+1]}})
            end
            return datagrid.localPage(rows,spec)
        end)
    end,
    onSelect=function(row) selectKey(row.key) end,
}

local function search(text:string)
    session.filter:set(text)
    grid:search(text)
end

local tree=treeview.new{
    roots={{key="all",label="所有展厅",branch=true}},
    load=function(_entry)
        return task.defer(function():{treeview.Entry}
            local entries:{treeview.Entry}={}
            for _,room in ipairs(rooms) do table.insert(entries,{key=room,label=room}) end
            return entries
        end)
    end,
    onSelect=function(item) search(if item.key=="all" then "" else item.label) end,
}

local function apply()
    local form=draft:get()
    if not form:validate() or not form.dirty:get() or versions.busy:get() then return end
    local copy=table.clone(versions.current:get() or titles)
    copy[current:get()]=form:values().title
    versions:push(table.freeze(copy))
    draft:set(editor(current:get()))
    grid:refresh()
end

local function travel(back:boolean)
    async(function()
        local action=if back then versions:undo() else versions:redo()
        if await(action) then
            draft:set(editor(current:get()))
            -- A later search can supersede this refresh. The grid owns cancellation.
            grid:refresh()
        end
    end)
end

local function start()
    visitors:fetch(current:get())
    tree:expand("all")
    grid:restore({page=1,filter=session.filter:get(),descending=false,key=current:get()})
end

local function close()
    grid:cancel()
    draft:get():cancel()
    tree:dispose()
    visitors:dispose()
    versions:dispose()
    scope:dispose()
end

return {grid=grid,tree=tree,session=session,visitors=visitors,draft=draft,current=current,
    versions=versions,apply=apply,travel=travel,start=start,close=close,search=search,
    title=function():string return (versions.current:get() or titles)[current:get()] end}
