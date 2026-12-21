-- RexQuest 0.1.0-beta.5.2, 2026-12-20, GPL-3.0-only
local _,n=...
local N,P,E=n.Nav,n.Party,n.Engine
local function T(de,en) return n.Names.Language()=="deDE" and de or en end
local function db()
 local c=n.CharState()
 c.community52=c.community52 or {mode=1,legs={},reports={}}
 return c.community52
end
local live,queue,seen={}, {}, {}
local prefix="RQT52"
local function group() return IsInGroup() and not IsInRaid() end
local function units(fn)
 for i=1,GetNumSubgroupMembers() do
  local u="party"..i
  local key=n.Compat.UnitFullName(u)
  if key and fn(u,key) then return true end
 end
end
local function valid(k)
 local a,b=k:match("^(%d+)%-(%d+)$")
 if a then
  a,b=tonumber(a),tonumber(b)
  if not a or not b or a==b or k~=a.."-"..b then return false end
  local f=N.GetTravelData().flights[a] or {}
  for i=1,#f,2 do if f[i]==b then return true end end
 else
  local d=N.GetTravelData()
  for _,list in ipairs({d.transports,d.portals}) do
   for _,v in ipairs(list) do
    if k==v.id.."-a" or (list==d.transports and k==v.id.."-b") then return true end
   end
  end
 end
end
local function enqueue(k,r)
 if db().exchange and group() and r.own and not seen[k] and #queue<100 then
  queue[#queue+1]=k
  seen[k]=true
 end
end
local function record(msg,remote)
 if type(msg)~="string" or #msg>110 then return false end
 local k,p,s,w=msg:match("^([%w%-]+) (%d+) (%d+) (%d+)$")
 p,s,w=tonumber(p),tonumber(s),tonumber(w)
 if not w or p>1000000 or s<1 or s>3600 or w>1200 or not valid(k) then return false end
 local d=db()
 local old=d.legs[k]
 if old and (remote or (old.own and old.p==p and old.s==s and old.w==w)) then return false end
 if remote then
  local count=0
  for _,v in pairs(d.legs) do if not v.own then count=count+1 end end
  if count>=200 then return false end
 end
 local r={p=p,s=s,w=w,own=not remote}
 d.legs[k]=r
 if not remote then seen[k]=nil enqueue(k,r) end
 N.RQRefresh()
 return true
end
-- One automatic policy. Legacy manual observations remain saved, but are
-- not used as verified samples. Flight prices observed on the current map
-- take precedence over a conservative estimate for unknown fares.
local function price(k,s,flight,rideBase)
 local p=live[k] or (flight and N.RQLearnedFare and N.RQLearnedFare(k)) or (flight and 1000 or 0)
 local duration=s
 if N.RQLearningEstimate then
  if rideBase then duration=math.max(1,s-rideBase+N.RQLearningEstimate(k,rideBase))
  else duration=N.RQLearningEstimate(k,s) end
 end
 return duration,p*.1
end
N.RQPrice=price
local function taxi()
 if not (NumTaxiNodes and TaxiNodeCost and TaxiNodeName and TaxiNodeGetType) then return end
 local from
 for i=1,NumTaxiNodes() do
  if TaxiNodeGetType(i)=="CURRENT" then from=N.FindTaxiNode(TaxiNodeName(i)) end
 end
 if not from then return end
 for i=1,NumTaxiNodes() do
  if TaxiNodeGetType(i)=="REACHABLE" then
   local id=N.FindTaxiNode(TaxiNodeName(i))
   local cost=TaxiNodeCost(i)
   if id and type(cost)=="number" and cost>=0 then live[from.."-"..id]=cost end
  end
 end
 N.RQRefresh()
end
local positions={}
local function restore()
 local d=db()
 if not d.session or InCombatLockdown() then return end
 local g=E.GetGuide()
 if d.previous then
  if not E.OpenTab(d.previous) then return end
 elseif g and g.id==d.last then
  for i,t in ipairs(E.TabLiveSteps()) do if t.guide.id==g.id then E.CloseTab(i) break end end
 end
 d.previous,d.session,d.last=nil,nil,nil
end
local function follow()
 local d=db()
 if not d.follow or not group() then restore() return end
 if UnitIsGroupLeader("player") then return end
 if InCombatLockdown() or not n.Get("party.show") then return end
 units(function(u,key)
  if not UnitIsGroupLeader(u) or not UnitIsConnected(u) then return end
  local pos=positions[key]
  if not pos then return end
  local g=E.GetGuide()
  if g and g.id==pos.guide then return end
  local free=n.Free.IsGuide(pos.guide)
  if not free then
   local guide=n.Guides.Get(pos.guide)
   local me=n.Compat.GetPlayerInfo()
   if not guide or not (n.Guides.GuideMatches(guide,me) or n.Guides.OtherStart(guide,me)) then return end
  end
  local previous=g and g.id
  local ok
  if free then ok=n.Free.Start() else ok=E.OpenTab(pos.guide) end
  if ok then
   if not d.session then d.previous=previous end
   d.session,d.last=true,pos.guide
  end
 end)
end
function P.RQPosition(key,pos)
 positions[key]=pos
 if db().follow then n.After(.2,follow) end
end
local function refill()
 queue,seen={},{}
 if db().exchange and group() then
  for k,r in pairs(db().legs) do enqueue(k,r) end
 end
end
local members=""
local function roster()
 if not group() then positions={} end
 local list,active={},{}
 units(function(u,k) list[#list+1]=k active[k]=true end)
 for k in pairs(positions) do if not active[k] then positions[k]=nil end end
 table.sort(list)
 local id=table.concat(list,"|")
 if members~=id then members=id refill() end
 follow()
end
local budget=10
local function receive(_,channel,msg,dist,sender)
 if channel~=prefix or dist~="PARTY" or not db().exchange or not group() or budget<=0 then return end
 if not units(function(u,key) return sender==key end) then return end
 budget=budget-1
 record(msg,true)
end
local f=CreateFrame("Frame")
for _,e in ipairs({"PLAYER_LOGIN","GROUP_ROSTER_UPDATE","GROUP_LEFT","PLAYER_REGEN_ENABLED","CHAT_MSG_ADDON","TAXIMAP_OPENED"}) do f:RegisterEvent(e) end
f:SetScript("OnEvent",function(_,event,...)
 if event=="CHAT_MSG_ADDON" then receive(event,...) return end
 if event=="TAXIMAP_OPENED" then taxi() return end
 if event=="PLAYER_LOGIN" then
  C_ChatInfo.RegisterAddonMessagePrefix(prefix)
  n.NewTicker(2,function()
   budget=10
   if not queue[1] or not db().exchange or not group() then return end
   local k=table.remove(queue,1)
   local r=db().legs[k]
   if r and r.own then C_ChatInfo.SendAddonMessage(prefix,table.concat({k,r.p,r.s,r.w}," "),"PARTY") end
  end)
 end
 if IsLoggedIn() then n.After(.5,roster) end
end)

local panel
local function show()
 if panel then panel:Show() return end
 local a=CreateFrame("Frame","RexQuestCommunity52",UIParent,"BasicFrameTemplateWithInset")
 panel=a
 a:SetSize(610,507)
 a:SetPoint("CENTER")
 a:SetFrameStrata("DIALOG")
 a:EnableMouse(true)
 a:SetMovable(true)
 a:RegisterForDrag("LeftButton")
 a:SetScript("OnDragStart",a.StartMoving)
 a:SetScript("OnDragStop",a.StopMovingOrSizing)
 local function label(y,text)
  local l=a:CreateFontString(nil,"OVERLAY","GameFontNormal")
  l:SetPoint("TOPLEFT",16,-y)
  l:SetText(text)
 end
 label(5,"RexQuest   /   "..n.version)
 local function button(x,y,w,title,fn)
  local b=CreateFrame("Button",nil,a,"UIPanelButtonTemplate")
  b:SetPoint("TOPLEFT",x,-y)
  b:SetSize(w,26)
  b:SetText(title)
  b:SetScript("OnClick",fn)
  return b
 end
 local scroll=CreateFrame("ScrollFrame",nil,a,"UIPanelScrollFrameTemplate")
 scroll:SetPoint("TOPLEFT",20,-257)
 scroll:SetSize(542,190)
 local out=CreateFrame("EditBox",nil,scroll)
 out:SetFontObject(ChatFontNormal)
 out:SetWidth(536)
 out:SetMultiLine(true)
 out:SetAutoFocus(false)
 scroll:SetScrollChild(out)
 local function display(t)
  out:SetText(t)
  out:SetCursorPosition(0)
  scroll:SetVerticalScroll(0)
 end
 local d=db()
 local function state(v) return v and T("An","On") or T("Aus","Off") end
 local function mode() return T("Automatische Reiseplanung","Automatic travel planning") end
 button(14,36,180,mode(),function() if n.RexLearning then n.RexLearning.Start() end end)
 local function exchange() return T("Reisedaten teilen · ","Share travel data · ")..state(d.exchange) end
 button(198,36,195,exchange(),function(b)
  d.exchange=not d.exchange refill() b:SetText(exchange())
 end)
 local function sync() return T("Anführer folgen · ","Follow leader · ")..state(d.follow) end
 button(397,36,198,sync(),function(b)
  d.follow=not d.follow b:SetText(sync()) follow()
  if d.follow and not n.Get("party.show") then display(T("Gruppenanzeige aktivieren.","Enable party display.")) end
 end)
 label(75,T("Verbindung   Kupfer   Fahrt (s)   Warten (s)    •    Beispiel  2-4 60 90 5","Connection   Copper   Ride (s)   Wait (s)    •    Example  2-4 60 90 5"))
 local input=CreateFrame("EditBox",nil,a,"InputBoxTemplate")
 input:SetSize(566,28) input:SetPoint("TOPLEFT",23,-94) input:SetAutoFocus(false)
 input:SetMaxLetters(800)
 input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
 button(14,130,207,T("Neue Verbindung erfassen","Record new connection"),function()
  display(record(input:GetText(),false) and T("Gespeichert.","Saved.") or T("Ungültige Eingabe oder Duplikat.","Invalid data or duplicate."))
 end)
 button(225,130,170,T("Verbindungen","Connections"),function()
  local data=N.GetTravelData()
  local list={}
  for _,v in ipairs(N.KnownTaxiList()) do
   local fl=data.flights[v.id] or {}
   for i=1,#fl,2 do
    local dest=data.taxiById[fl[i]]
    if dest then list[#list+1]=v.id.."-"..dest.id.."   "..v.name.." > "..dest.name end
   end
  end
  for _,v in ipairs(data.transports) do list[#list+1]=v.id.."-a / "..v.id.."-b" end
  for _,v in ipairs(data.portals) do list[#list+1]=v.id.."-a" end
  for k,r in pairs(d.legs) do table.insert(list,1,table.concat({k,r.p,r.s,r.w,r.own and "*" or "+"}," ")) end
  for k,p in pairs(live) do table.insert(list,1,k.."   "..p.." Cu") end
  display(table.concat(list,"\n"))
 end)
 button(399,130,196,T("Gruppenstatus","Party status"),function()
  local list={UnitName("player").."   Lv. "..UnitLevel("player").."   "..n.version}
  for _,r in ipairs(P.Roster()) do
   list[#list+1]=r.name.."   Lv. "..(r.level or "?")..(r.level and r.level~=UnitLevel("player") and " (!)" or "").."   "..(r.version or "").."   "..(r.step or "")
  end
  for q in pairs(P.ReadLog()) do
   local missing=P.Missing(q)
   if #missing>0 then list[#list+1]=T("Fehlt ","Missing ")..q.."   "..table.concat(missing,", ") end
  end
  display(table.concat(list,"\n"))
 end)
 label(170,T("Fehler oben eingeben. Export unten mit Strg+A und Strg+C kopieren.","Enter a bug above. Copy the export below with Ctrl+A and Ctrl+C."))
 button(14,193,207,T("Fehler speichern","Save bug report"),function()
  local text=input:GetText():gsub("|","/"):gsub("%c"," ")
  if not text:find("%S") then return end
  local p=P.MyPos() or {}
  table.insert(d.reports,1,table.concat({date("%Y-%m-%d %H:%M"),n.version,GetBuildInfo(),GetLocale(),GetZoneText() or "-",p.guide or "-",p.step or "-",mode(),text}," / "))
  d.reports[31]=nil input:SetText("") display(d.reports[1])
 end)
 button(225,193,170,T("Exportieren","Export reports"),function()
  display(table.concat(d.reports,"\n\n")) out:SetFocus() out:HighlightText()
 end)
 button(399,193,196,T("Flugpunkte","Flight points"),function()
  local list={}
  for _,v in ipairs(N.KnownTaxiList()) do list[#list+1]=v.id.."   "..v.name end
  display(table.concat(list,"\n"))
 end)
 button(14,467,286,T("Questgegenstände aufräumen","Clean up quest items"),function() n.CleanupShow() end)
 label(231,T("Reisedaten nur in der Party   •   * eigene Messung   + empfangen","Party travel data only   •   * local record   + received"))
 display(T("Verbindungen zeigt die verfügbaren Kennungen. Für die Gegenrichtung -b verwenden.","Connections lists available IDs. Use -b for reverse trips."))
end
n.RegisterCommand("beta",show,"RexQuest Community")
SLASH_REXQUESTCOMMUNITY1="/rqbeta"
SlashCmdList.REXQUESTCOMMUNITY=show


