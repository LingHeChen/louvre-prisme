--!strict
-- Routes, search, and history are application state. The Web backend knows
-- only about fragments, focus and scrolling. Views share the desktop models.
local ui = require("ui")
local web = require("web")
local M = require("../studio")
local catalog = require("../catalog")
local snippets:{[string]:string} = require("../snippets") :: any
local script = require("../panels").script
local resources = require("./resources")

local B = {} :: any
B.section = ui.state("top")
B.group = ui.state(0)
B.expanded = ui.state(false)
B.detail = ui.state("")
B.legal = ui.state(false)
B.source = ui.state("github")
B.device = ui.state("auto")
B.query = M.filter
B.groups = table.clone(catalog.groups)
B.groups[0] = "全部"
B.slugs = {[0]="", "actions", "forms", "content", "status", "layout", "mobile", "navigation", "editing", "data"}
B.chapters = {
    {"top","展厅","展厅"}, {"collection","组件库","组件"}, {"mobile","移动端","移动端"},
    {"design","设计规范","规范"}, {"guide","使用指南","指南"},
}
B.entries = catalog.entries
B.byKey = {}
local index:{[string]:string}={}
local order={"Button","Segmented","Slider","Stepper","Search","Switch",
    "TabBar","ProgressRing","DatePicker","CommandPalette","TagInput","Facet"}
B.limit = #order
for i,item in ipairs(catalog.entries) do
    B.byKey[item.key]=item
    index[item.key]=(item.key.." "..item.title.." "..item.props.." "..catalog.groups[item.group]):lower()
    if not table.find(order,item.key) then table.insert(order,item.key) end
end

function B.number(n:number):string return string.format("%02d",n) end
B.results = ui.computed(function()
    local term = string.lower(M.filter:get()):match("^%s*(.-)%s*$") or ""
    local group = B.group:get()
    local hits, counts = {} :: {string}, table.create(#catalog.groups,0)
    counts[0]=0
    for _,id in ipairs(order) do
        local ok=true
        for word in term:gmatch("%S+") do
            if not string.find(index[id],word,1,true) then
                ok=false
                break
            end
        end
        if ok then
            local g=B.byKey[id].group
            counts[0]+=1
            counts[g]+=1
            if group==0 or g==group then table.insert(hits,id) end
        end
    end
    return {keys=hits,counts=counts,limited=group==0 and term==""}
end)
local function groupHash():string
    return "#collection"..(if B.group:get()==0 then "" else "/"..B.slugs[B.group:get()])
end
local function section(name:string, smooth:boolean?)
    B.section:set(name)
    web.scrollTo("chapter."..name,smooth)
end
function B.go(name:string)
    if name=="collection" then
        B.group:set(0)
        B.expanded:set(false)
        M.filter:set("")
    end
    web.navigate("#"..name)
    section(name,true)
end
function B.filter(group:number)
    B.group:set(group)
    B.expanded:set(false)
    web.navigate(groupHash(),"replace")
    section("collection")
end
function B.clear()
    M.filter:set("")
    web.focus("book.query")
end
function B.reset()
    if B.results:get().counts[0]==0 then M.filter:set("") end
    B.filter(0)
    web.focus("book.query")
end
function B.toggle()
    B.expanded:set(not B.expanded:get())
    if not B.expanded:get() then section("collection") end
end

local pushed = false
local origin = ""
local function detail(key:string)
    B.detail:set(key)
    web.setTitle(if key=="" then "Prisme · Louvre UI 组件图录" else key.." · "..B.byKey[key].title.." · Prisme")
end
local function reveal(key:string)
    local item=B.byKey[key]
    if not item then return end
    if not table.find(B.results:get().keys,key) then
        B.group:set(item.group)
        M.filter:set("")
    end
    if B.results:get().limited then B.expanded:set(true) end
    detail(key)
end
function B.open(key:string,from:string?)
    if not B.byKey[key] then return end
    pushed=true
    origin=from or "code."..key
    -- Install a stable return address even if the page was reached by scrolling.
    if web.location().hash~=groupHash() then web.navigate(groupHash(),"replace") end
    detail(key)
    web.navigate("#component/"..key)
end
function B.enter()
    local key=B.results:get().keys[1]
    if key then B.open(key,"book.query") end
end
function B.move(delta:number)
    local keys=B.results:get().keys
    local at=table.find(keys,B.detail:get()) or 1
    local key=keys[(at-1+delta)%#keys+1]
    detail(key)
    web.navigate("#component/"..key,"replace")
    web.scrollTo("detail.head")
end
local function dismiss()
    local key=B.detail:get()
    detail("")
    if origin~="" then web.focus(origin)
    else section("collection");web.focus("code."..key) end
end
function B.close()
    if pushed then web.back()
    else
        web.navigate(groupHash(),"replace")
        dismiss()
    end
end
function B.share()
    local base=web.location().base
    if not base:match("^https?://") then base="https://linghechen.github.io/louvre-prisme/" end
    M.copy(base.."#component/"..B.detail:get())
end
local function route(hash:string)
    local key=hash:match("^#component/(%w+)$")
    if key and B.byKey[key] then
        if B.detail:get()=="" and not pushed then B.group:set(B.byKey[key].group) end
        reveal(key)
        section("collection")
        return
    end
    if B.detail:get()~="" then
        local restore=hash==groupHash()
        dismiss()
        pushed=false
        if restore then return end
    end
    local slug=hash:match("^#collection/(%w+)$")
    if slug then
        B.group:set(table.find(B.slugs,slug) or 0)
        B.expanded:set(false)
        section("collection")
        return
    end
    for _,chapter in ipairs(B.chapters) do
        if hash=="#"..chapter[1] then
            if hash=="#collection" then B.group:set(0) end
            section(chapter[1])
            return
        end
    end
    if hash=="" then section("top") end
end
function B.start()
    web.on("hashchange",route)
    web.on("section",function(id:string)
        if B.detail:get()=="" then B.section:set(id:sub(9)) end
    end)
    route(web.location().hash)
end

function B.script(key:string):string return script(snippets[key]) end
function B.palette():string
    return string.format('local ui = require("ui")\nlocal P = require("prisme")\nP.theme{scheme="%s", mode="%s"}', M.scheme:get(),M.mode:get())
end
function B.manual()
    local parts={resources.intro}
    local fence=string.rep(string.char(96),3)
    for _,item in ipairs(catalog.entries) do
        table.insert(parts,"## "..item.key.." · "..item.title)
        table.insert(parts,item.description)
        table.insert(parts,"常用属性  "..item.props)
        table.insert(parts,fence.."luau\n"..(B.script(item.key):gsub("%s+$","")).."\n"..fence)
    end
    web.download("Prisme.md",table.concat(parts,"\n\n").."\n")
end
function B.pocket()
    local theme=string.format('P.theme{scheme="%s",mode="%s"}',M.scheme:get(),M.mode:get())
    web.download("main.luau",(resources.source:gsub("P%.theme%(%)",theme)))
end
function B.commands():string
    local source=B.source:get()
    local install=if source=="github" then resources.install elseif source=="prebuilt" then resources.prebuilt
        else "louvre add prisme --path ../"..resources.archive
    return "louvre new prisme-demo\ncd prisme-demo\n"..install
end

return B
