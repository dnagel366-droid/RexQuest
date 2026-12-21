-- RexQuest, 2026-12-20, GPL-3.0-only. Manual Discord sharing without a report history; no automatic transmission.
local _, n = ...
local UI, W, Theme = n.UI, n.Widgets, n.Theme
local function T(de,en) return n.Names.Language()=="deDE" and de or en end
local function safe(v,limit)
 local s=tostring(v or ""):gsub("|","/"):gsub("[%z\001-\008\011\012\014-\031]","")
 local max=limit or 300
 if #s>max then s=s:sub(1,max):gsub("[\192-\255][\128-\191]*$","") end
 return s
end
local function context()
 local g=n.Engine.GetGuide()
 local target=n.Nav.GetTarget()
 local build=GetBuildInfo and select(2,GetBuildInfo()) or "?"
 return table.concat({
  "RexQuest "..safe(n.version,50).." / WoW "..safe(build,50),
  "Guide: "..safe(g and g.id or "-").." / Step: "..safe(n.Engine.GetStepIndex(),30),
  "Zone: "..safe(GetZoneText and GetZoneText() or "-"),
  "Faction: "..safe(n.Compat.GetPlayerFaction(),30).." / Level: "..safe(n.Compat.GetPlayerLevel(),10),
  "Target: "..safe(target and target.label or "-")
 },"\n")
end
local F, selected
local kinds={T("Fehler","Bug"),T("Quest / Guide","Quest / Guide"),T("Route / Navigation","Route / Navigation"),T("UI / Design","UI / Design"),T("Vorschlag","Suggestion")}
local function share(text,title)
 UI.ShowCopy(title or T("Report für Discord","Report for Discord"),text,{
  manual=true,link=n.DiscordURL,icon="discord",iconColor="discord",
  hint=T("Oben den Discord-Link, unten den Report markieren und einzeln mit Strg+C kopieren. Es wird nichts automatisch gesendet.","Select the invite above or the report below, then copy each separately with Ctrl+C. Nothing is sent automatically.")})
end
local function build()
 F=CreateFrame("Frame","RexQuestLocalReport",n.UIParent)
 F:Hide(); F:SetSize(460,336); F:SetPoint("CENTER"); F:SetFrameStrata("DIALOG"); F:EnableMouse(true); F:SetClampedToScreen(true); F:SetMovable(true)
 Theme.Skin(F,"window")
 local h=W.Text(F,"title","text"); h:SetPoint("TOPLEFT",18,-18); h:SetText(T("RexQuest – Report","RexQuest – Report"))
 local close=W.IconButton(F,"close",26,n.L["Close"],function() F:Hide() end,14); close:SetPoint("TOPRIGHT",-12,-12)
 local pick=W.Button(F,kinds[1],function(self)
  local items={}
  for i,s in ipairs(kinds) do
   local k=i
   items[#items+1]={text=s,checked=selected==k,onClick=function() selected=k; W.SetButtonText(self,kinds[k]) end}
  end
  W.ShowMenu(self,items)
 end,{width=424,height=30}); pick:SetPoint("TOPLEFT",18,-55)
 selected=1
 local label=W.Text(F,"label","textDim"); label:SetPoint("TOPLEFT",18,-98); label:SetText(T("Beschreibe das Problem oder deinen Vorschlag:","Describe the problem or suggestion:"))
 local well=CreateFrame("Frame",nil,F)
 well:SetPoint("TOPLEFT",18,-120); well:SetSize(424,105); Theme.Skin(well,"editbox")
 local sf=W.Scroll(well); sf:SetPoint("TOPLEFT",0,-8); sf:SetPoint("BOTTOMRIGHT",0,8)
 local ed=W.ScrollChild(sf,CreateFrame("EditBox",nil,sf))
 ed:SetWidth(408); ed:SetHeight(89); ed:SetMultiLine(true); ed:SetAutoFocus(false); ed:SetMaxLetters(1200); ed:SetTextInsets(10,10,0,0)
 Theme.Font(ed,"label"); W.Color(ed,"text")
 local measure=W.Text(F,"label","text"); measure:SetWidth(388); measure:SetWordWrap(true); measure:SetNonSpaceWrap(true); measure:Hide()
 local last
 local function resize()
  local s=ed:GetText() or ""
  if last==s then return end
  last=s; measure:SetText((s:gsub("\n$","\n ")))
  W.SetScrollContent(sf,math.max(89,math.ceil(measure:GetStringHeight())),89)
 end
 ed:SetScript("OnTextChanged",resize)
 ed:SetScript("OnCursorChanged",function(_,_,y,_,h)
  resize(); local at=sf:GetVerticalScroll();local top=-(y or 0)
  if top<at then W.ScrollTo(sf,top) elseif top+(h or 16)>at+89 then W.ScrollTo(sf,top+(h or 16)-89) end
 end)
 ed:EnableMouseWheel(true);ed:SetScript("OnMouseWheel",function(_,delta) sf:GetScript("OnMouseWheel")(sf,delta) end)
 well:EnableMouse(true);well:SetScript("OnMouseUp",function() ed:SetFocus() end)
 ed:SetScript("OnEditFocusGained",function() Theme.SetFocused(well,true) end)
 ed:SetScript("OnEditFocusLost",function() Theme.SetFocused(well,false) end)
 ed:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
 F.ed=ed
 local note=W.Text(F,"note","textDim"); note:SetWidth(424); note:SetPoint("TOPLEFT",18,-233); note:SetJustifyH("LEFT"); note:SetWordWrap(true)
 note:SetText(T("Version, Guide und Zone werden ergänzt. Senden zeigt den Discord-Link und deinen Report zum Kopieren.","Version, guide and zone are included. Send shows the Discord invite and your report for copying."))
 local send=W.Button(F,T("Senden","Send"),function()
  local s=safe(ed:GetText(),4800)
  if not s:find("%S") then n.Print(T("Bitte eine Beschreibung eingeben.","Please enter a description.")); return end
  local text=kinds[selected].."\n"..F.context.."\n\n"..s
  ed:ClearFocus(); F:Hide()
  share(text)
 end,{primary=true,width=424,height=30}); send:SetPoint("BOTTOMLEFT",18,16)
 n.CloseOnEscape("RexQuestLocalReport")
end
function UI.ShowReport()
 if not F then build() end
 if not F:IsShown() then F.context=context() end
 F:Show(); F:Raise(); F.ed:SetFocus()
end
