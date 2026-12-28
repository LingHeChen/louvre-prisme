--!strict
local ui=require("ui")
local M=require("../studio")
M.paint()

local W=require("./layout")
local B=require("./model")
local hall=require("./hall")
local collection=require("./collection")
local chapters=require("./chapters")
B.start()

return ui.app{title="Prisme · Louvre UI 组件图录",
    root=ui.Column{web={style={width="100%",font_family='-apple-system,BlinkMacSystemFont,"Segoe UI","PingFang SC","Microsoft YaHei",sans-serif'}},style={background="$background",align_items="center"},
        W.component("header",hall.header),
        ui.Column{web={tag="main"},
            W.component("hero",hall.hero),
            W.component("collection",collection.collection),
            W.component("mobile",chapters.mobile),
            W.component("design",chapters.design),
            W.component("guide",chapters.guide)},
        W.component("footer",chapters.footer),
        W.component("feedback",function()
            return if B.detail:get()=="" then W.feedback() else ui.Div{web={hidden=true}}
        end),W.component("modal",collection.modal)}}
