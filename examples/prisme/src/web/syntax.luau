--!strict
-- Color the gallery's own Luau samples. Preserve every byte for selection,
-- copying and downloading. Text tokens never turn into browser markup.
local ui=require("ui")
local keyword:{[string]:boolean}={}
for word in ("and break continue do else elseif end false for function if in local nil not or repeat return then true until while"):gmatch("%S+") do
    keyword[word]=true
end
local function runs(source:string, size:number):ui.Node
    local ink="#F2F1F4"
    local function token(s:string, color:string):ui.Node
        return ui.Text{text=s,style={font_size=size,font_weight=430,color=color},
            web={style={display="inline",font_family="inherit",line_height="inherit",white_space="inherit"}}}
    end
    local result:any={web={tag="code",style={display="inline",font_family="inherit",line_height="inherit"}}}
    local i, plain=1,1
    while i<=#source do
        local c=source:sub(i,i)
        local nextAt=i+1
        local color:string?=nil
        if source:sub(i,i+1)=="--" then
            nextAt=source:find("\n",i,true) or #source+1
            color="#A7B0BB"
        elseif c=='"' or c=="'" then
            while nextAt<=#source do
                local ch=source:sub(nextAt,nextAt)
                nextAt+=1
                if ch=="\\" then nextAt+=1
                elseif ch==c then break end
            end
            color="#B4DCC8"
        elseif c:match("[%a_]") then
            local word=source:match("^[%a_][%w_]*",i) or c
            nextAt=i+#word
            if keyword[word] then color="#C1B8FF"
            elseif word=="ui" or word=="P" then color="#8BCBFF"
            elseif source:sub(nextAt,nextAt)=="(" or source:sub(nextAt,nextAt)=="{" then color="#FFD298" end
        elseif c:match("%d") then
            nextAt=i+#(source:match("^%d+%.?%d*",i) or c)
            color="#FFAFA1"
        end
        if color then
            if i>plain then table.insert(result,token(source:sub(plain,i-1),ink)) end
            table.insert(result,token(source:sub(i,nextAt-1),color))
            plain=nextAt
        end
        i=nextAt
    end
    if plain<=#source then table.insert(result,token(source:sub(plain),ink)) end
    return ui.Div(result)
end
return runs
