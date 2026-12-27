--!strict
-- Prisme is opt-in. Requiring the library must not change an existing app.
local ui = require("ui")

type Mode = "light" | "dark"
type Scheme = "outremer" | "grenat" | "malachite"
type Options = { mode: Mode?, scheme: Scheme? }
type Tokens = { [string]: string }

local paper: Tokens = {
    mode="light", background="#F8F7F3", surface="#FFFFFF", text="#1C1C20",
    muted="#66656A", border="#DCDAD4", onAccent="#FFFFFF",
}
local ink: Tokens = {
    mode="dark", background="#151516", surface="#202023", text="#F5F3ED",
    muted="#BBB9B4", border="#404044", onAccent="#111113",
}

-- Hover and press stay legible on the same foreground in either mode.
local colors: { [string]: { [string]: Tokens } } = {
    outremer = {
        light = { accent="#283DE0", hover="#1D31C6", pressed="#172598", soft="#E9EDFF", focus="#5366E8" },
        dark = { accent="#A4B2FF", hover="#BBC6FF", pressed="#879AFF", soft="#292D48", focus="#899EFF" },
    },
    grenat = {
        light = { accent="#A31B36", hover="#8A152C", pressed="#671228", soft="#FBE8EC", focus="#BF465F" },
        dark = { accent="#FFA5B2", hover="#FFBDCA", pressed="#F08096", soft="#42272E", focus="#EE899B" },
    },
    malachite = {
        light = { accent="#006B51", hover="#005B47", pressed="#004130", soft="#DDF3EB", focus="#188965" },
        dark = { accent="#80DEBF", hover="#A2EACF", pressed="#53C7A1", soft="#193B33", focus="#6DDAB3" },
    },
}

local function palette(options: Options?): Tokens
    local mode = if options and options.mode then options.mode else "light"
    local scheme = if options and options.scheme then options.scheme else "outremer"
    local collection = assert(colors[scheme], "prisme: unknown scheme " .. tostring(scheme))
    local accents = assert(collection[mode], "prisme: mode must be light or dark")
    local result = table.clone(if mode == "light" then paper else ink)
    for k, value in pairs(accents) do result[k] = value end
    return table.freeze(result)
end

local function theme(options: Options?)
    ui.theme(palette(options))
end

return table.freeze({palette=palette, theme=theme})
