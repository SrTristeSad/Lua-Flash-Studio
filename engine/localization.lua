-- Explicit stable translation keys, literal fallback, no expression execution.
local Text=require("engine.text")
local Locale={}
Locale.__index=Locale
function Locale.new(catalog,language,fallback)
  assert(type(catalog)=="table" and type(language)=="string")
  for lang,entries in pairs(catalog) do
    assert(type(lang)=="string" and type(entries)=="table")
    for k,v in pairs(entries) do assert(type(k)=="string","invalid translation");Text.validate(v) end
  end
  assert(catalog[language],"unknown language")
  assert(not fallback or catalog[fallback],"unknown fallback")
  return setmetatable({catalog=catalog,language=language,fallback=fallback},Locale)
end
function Locale:setLanguage(language)
  assert(self.catalog[language],"unknown language")
  self.language=language
end
function Locale:text(key,literal)
  if not key then return literal or "" end
  return self.catalog[self.language][key] or
    (self.fallback and self.catalog[self.fallback][key]) or literal or key
end
function Locale:line(node) return self:text(node.textKey,node.text) end
function Locale:speaker(node) return self:text(node.speakerKey,node.speaker) end
return Locale
