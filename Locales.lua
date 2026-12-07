-- Trainer Advisor: translations.
-- Every piece of text the addon shows goes through ns.L. The English text
-- itself is the key, so a missing translation simply shows English.
--
-- To add a language, copy Locales/enUS.lua to Locales/<code>.lua (for
-- example deDE.lua), change the code on its first line, replace each
-- "true" with the translated text, and add the file to TrainerAdvisor.toc
-- after Locales/enUS.lua. Codes: deDE, frFR, esES, esMX, ptBR, ruRU,
-- itIT, koKR, zhCN, zhTW.

local _, ns = ...

ns.locale = (GetLocale and GetLocale()) or "enUS"

ns.L = setmetatable({}, {
    __index = function(_, key) return key end,
})

-- Called by each language file. Only the player's own language is kept.
-- Entries left as true (not translated yet) fall back to English.
function ns.AddLocale(code, strings)
    if code ~= ns.locale or code == "enUS" then return end
    for key, text in pairs(strings) do
        if type(text) == "string" and text ~= "" then
            rawset(ns.L, key, text)
        end
    end
end
