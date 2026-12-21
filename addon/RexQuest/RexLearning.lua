-- RexQuest, 2026-12-20, GPL-3.0-only.
-- Opt-in observation of alternate journeys. Existing legs and verified new
-- flight tickets compete in the normal route planner. No invented geometry.
local _,n=...
local N,C=n.Nav,n.Compat
local A={}; n.RexLearning=A
local function T(de,en) return n.Names.Language()=="deDE" and de or en end
local function now() return GetTime() end
local function round(x) return math.floor(x+0.5) end
local clientBuild=tostring(select(2,GetBuildInfo()))
local function build() return clientBuild end
local function state()
 local d=n.DB()
 if type(d.rexLearning521)~="table" then d.rexLearning521={} end
 local r=d.rexLearning521
 if r.build~=build() then r.build=build(); r.edges={}; r.trips={} end
 r.edges=r.edges or {}; r.trips=r.trips or {}
 return r
end
local function median(t)
 local c={}; for _,v in ipairs(t) do c[#c+1]=v end
 table.sort(c); if #c==0 then return nil end
 return round((c[math.floor((#c+1)/2)]+c[math.ceil((#c+1)/2)])/2)
end
local function baseline(k)
 local a,b=k:match("^(%d+)%-(%d+)$")
 local d=N.GetTravelData()
 if a then
  a,b=tonumber(a),tonumber(b)
  local list=d.flights[a] or {}
  for i=1,#list-1,2 do
   if list[i]==b then return N.travel.FlightLegSeconds(list[i+1]),"fly" end
  end
 else
  for _,v in ipairs(d.transports) do
   if k==v.id.."-a" then return v.ab,v.kind end
   if k==v.id.."-b" then return v.ba,v.kind end
  end
 end
end
local function plausible(k,s)
 if type(k)~="string" or #k>80 or not k:match("^[%w_%-]+$") or type(s)~="number" or s~=s then return false end
 local b=baseline(k)
 return b and b>0 and s>=math.max(2,b*.45) and s<=math.min(3600,b*2.5+10)
end
-- New directed ticket: only the player's own flight map and completed flights
-- can authorize it. A multihop ticket is not a new geographical flight path.
local function tickets()
 local c=n.CharState()
 if type(c.rexTickets522)~="table" or c.rexTickets522.build~=build() then
  c.rexTickets522={build=build(),from={}}
 end
 return c.rexTickets522.from
end
local function newTicketOK(a,b,s,p)
 local d=N.GetTravelData()
 local x,y=d.taxiById[a],d.taxiById[b]
 if not x or not y or a==b or x.c~=y.c or baseline(a.."-"..b) then return false end
 if type(s)~="number" or s~=s or type(p)~="number" or p~=p or p<0 or p>1000000 then return false end
 local distance=math.sqrt((x.wx-y.wx)^2+(x.wy-y.wy)^2)
 return s>=math.max(5,distance/65) and s<=3600
end
local function ticketRecord(a,b,s,p)
 if not newTicketOK(a,b,s,p) then return false end
 local all=tickets(); local from=all[a]
 if not from then from={};all[a]=from end
 local e=from[b]
 if not e then
  local count=0;for _,v in pairs(all) do for _ in pairs(v) do count=count+1 end end
  if count>=200 then return false end
  e={samples={}};from[b]=e
 end
 local samples=e.samples
 if #samples>0 and math.abs(s-median(samples))>math.max(10,median(samples)*.25) then
  -- Inconsistent journeys cannot authorize a shortcut.
  e.samples={};samples=e.samples
 end
 samples[#samples+1]=round(s)
 while #samples>5 do table.remove(samples,1) end
 e.fare=p
 if #samples>=2 then N.RQRefresh();return true end
 return false
end
local function accepted(a,b)
 local from=tickets()[a];local e=from and from[b]
 if e and #e.samples>=2 then return median(e.samples),e.fare end
end
-- Per-character, directional, not shared. Only known endpoints are offered.
function N.travel.RQLearnedFlights(a,fl,known)
 local from=tickets()[a]
 if not from or not known[a] then return fl end
 local out
 for b in pairs(from) do
  local seconds=known[b] and accepted(a,b)
  if seconds then
   -- Keep static edges unchanged if a later release supplies this connection.
   local exists=false
   for i=1,#(fl or {})-1,2 do if fl[i]==b then exists=true;break end end
   if not exists then
    if not out then out={};for i,v in ipairs(fl or {}) do out[i]=v end end
    out[#out+1]=b;out[#out+1]=math.max(1,(seconds-2)*30)
   end
  end
 end
 return out or fl
end
function N.travel.RQIsLearnedTicket(a,b)
 return not baseline(a.."-"..b) and accepted(a,b)~=nil
end
function N.RQLearnedFare(k)
 local a,b=k:match("^(%d+)%-(%d+)$")
 if not a then return end
 local _,p=accepted(tonumber(a),tonumber(b));return p
end
local incoming={}
local function learn(k,s)
 s=round(s)
 if not plausible(k,s) then return false end
 local edges=state().edges; local e=edges[k]
 if not e then
  local count=0; for _ in pairs(edges) do count=count+1 end
  if count>=600 then return false end
  e={};edges[k]=e
 end
 e.own=e.own or {}; table.insert(e.own,s)
 while #e.own>7 do table.remove(e.own,1) end
 N.RQRefresh()
 return true
end
local function estimate(k,base)
 local a,b=k:match("^(%d+)%-(%d+)$")
 if a then local sec=accepted(tonumber(a),tonumber(b));if sec and not baseline(k) then return sec end end
 local e=state().edges[k]
 if not e then return base end
 local own=e.own or {}
 if #own>=2 then return median(own) end
 if type(e.peer)=="number" and e.peer>0 then return e.peer end
 return base
end
-- Current prices retain precedence; community observations never overwrite fares.
-- Transportation waits remain live timetable estimates, measured ride times only.
N.RQLearningEstimate=estimate
local function spot()
 local c,x,y=C.GetPlayerWorldPosition()
 if c~=nil and type(x)=="number" and type(y)=="number" then return {c=c,wx=x,wy=y} end
end
local function near(a,b,r)
 return a and b and a.c==b.c and (a.wx-b.wx)^2+(a.wy-b.wy)^2<=r*r
end
local function nearest(p,nodes,range)
 local best,dist
 for _,v in ipairs(nodes) do
  if near(p,v,range) then
   local d=(p.wx-v.wx)^2+(p.wy-v.wy)^2
   if not dist or d<dist then best,dist=v,d end
  end
 end
 return best
end
local trip,flight,dock,previous,pending
local mapTickets={}
function A.Active() return trip~=nil end
function A.Cancel(quiet)
 trip,flight,dock,previous,pending=nil,nil,nil,nil,nil
 if not quiet then n.Print(T("Reiseerfassung abgebrochen.","Journey capture cancelled.")) end
end
function A.Start()
 if trip then return end
 local c,x,y=N.GetTargetWorld(); local p=spot()
 if not p or c==nil or type(x)~="number" or type(y)~="number" then n.Print(T("Kein erreichbares Reiseziel aktiv.","No active travel destination."));return end
 local goal={c=c,wx=x,wy=y}
 if near(p,goal,35) or C.IsOnTaxi() or C.IsInInstance() then n.Print(T("Bitte vor der Reise starten.","Start before travelling."));return end
 local legs,i=N.GetRoute();local eta=0
 for j=i or 1,#(legs or {}) do eta=eta+(legs[j].seconds or 0) end
 trip={goal=goal,label=N.GetTarget() and N.GetTarget().label or "?",start=now(),eta=eta,
       money=GetMoney and GetMoney() or nil, observations={},tickets={},zone=GetZoneText and GetZoneText() or ""}
 previous=p;flight=nil;dock=nil;pending=nil
 n.Print(T("Alternative Reise wird erfasst. Reise wie gewohnt zum Ziel.","Recording an alternative journey. Travel to the destination normally."))
end
local function observe(k,s)
 if trip and plausible(k,s) and #trip.observations<40 then trip.observations[#trip.observations+1]={k=k,s=round(s)} end
end
local function finish()
 local r=state(); local t=trip
 if not t then return end
 local elapsed=round(now()-t.start)
 for _,v in ipairs(t.observations) do learn(v.k,v.s) end
 local added=0
 for _,v in ipairs(t.tickets) do if ticketRecord(v.a,v.b,v.s,v.p) then added=added+1 end end
 local record={seconds=elapsed,expected=round(t.eta),startZone=t.zone,target=t.label,edges=t.observations,tickets=t.tickets}
 -- Net money is not a fare (loot or purchases may intervene); never price from it.
 table.insert(r.trips,1,record); while #r.trips>30 do table.remove(r.trips) end
 A.Cancel(true)
 if added>0 then n.Print(T("Bestätigte Flugverbindung automatisch in die Reiseplanung aufgenommen.","Verified flight ticket automatically added to route planning.")) end
 n.Print(T("Alternative Reise gespeichert: ","Alternative journey saved: ")..elapsed.." s / "..#record.edges..T(" bestätigbare Teilstrecken"," observed legs"))
end
local function tick()
 if not trip then return end
 if now()-trip.start>7200 or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) or C.IsInInstance() then A.Cancel();return end
 local p=spot(); if not p then return end
 local d=N.GetTravelData()
 local taxi=C.IsOnTaxi()
 if taxi and not flight then
  local at=nearest(previous or p,d.taxi,90)
  if at then
   local chosen=pending and now()-pending.at<=15 and pending.a==at.id and pending or nil
   flight={from=at,start=now(),chosen=chosen}
  else flight={unknown=true} end
  pending=nil
  dock=nil
 elseif not taxi and flight then
  if flight.from then
   local dest=nearest(p,d.taxi,100)
   if dest then
    local sec=now()-flight.start
    local ch=flight.chosen
    if not ch or ch.b==dest.id then observe(flight.from.id.."-"..dest.id,sec) end
    if ch and ch.b==dest.id and newTicketOK(ch.a,ch.b,sec,ch.p) and #trip.tickets<20 then
     local seen=false
     for _,v in ipairs(trip.tickets) do if v.a==ch.a and v.b==ch.b then seen=true;break end end
     if not seen then trip.tickets[#trip.tickets+1]={a=ch.a,b=ch.b,s=round(sec),p=ch.p} end
    end
   end
  end
  flight=nil
 end
 -- Only accept a ship/zeppelin observation if the existing Transit module
 -- recognizes that exact route during the ride. Dock-to-dock time, not wait.
 if not taxi then
  local transit=n.Transit and n.Transit.Riding and n.Transit.Riding()
  if not dock then
   for _,v in ipairs(d.transports) do
    if near(p,v.a.board or v.a,80) or near(p,v.a,80) then dock={v=v,side="a",from=v.a,to=v.b};break end
    if near(p,v.b.board or v.b,80) or near(p,v.b,80) then dock={v=v,side="b",from=v.b,to=v.a};break end
   end
  end
  if dock then
   if not dock.started and transit and transit.route==dock.v.id then dock.started=now() end
   if dock.started and near(p,dock.to,90) and not near(p,dock.from,90) then
    observe(dock.v.id.."-"..dock.side,now()-dock.started);dock=nil
   elseif not dock.started and not near(p,dock.from,120) then dock=nil
   elseif dock.started and now()-dock.started>1800 then dock=nil end
  end
 end
 previous=p
 if not taxi and near(p,trip.goal,40) then finish();return end
 local c,x,y=N.GetTargetWorld()
 if c==nil or type(x)~="number" or type(y)~="number" or not near({c=c,wx=x,wy=y},trip.goal,15) then
  A.Cancel()
 end
end
-- Prevent contaminated samples from teleport spells; conservatively discard
-- a pending transport observation when any non-movement spell is cast.
local f=CreateFrame("Frame")
f:RegisterEvent("TAXIMAP_OPENED")
f:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
local function readMap()
 mapTickets={}
 if not (NumTaxiNodes and TaxiNodeGetType and TaxiNodeName and TaxiNodeCost and N.FindTaxiNode) then return end
 local a
 for i=1,NumTaxiNodes() do
  if TaxiNodeGetType(i)=="CURRENT" then a=N.FindTaxiNode(TaxiNodeName(i));break end
 end
 if not a then return end
 for i=1,NumTaxiNodes() do
  if TaxiNodeGetType(i)=="REACHABLE" then
   local b=N.FindTaxiNode(TaxiNodeName(i));local p=TaxiNodeCost(i)
   if b and type(p)=="number" and p>=0 then mapTickets[i]={a=a,b=b,p=p} end
  end
 end
end
if hooksecurefunc and TakeTaxiNode then
 hooksecurefunc("TakeTaxiNode",function(slot)
  if not trip then return end
  local ch=mapTickets[slot]
  if ch then pending={a=ch.a,b=ch.b,p=ch.p,at=now()} else pending=nil end
  mapTickets={}
 end)
end
f:SetScript("OnEvent",function(_,event,unit) if event=="TAXIMAP_OPENED" then readMap() elseif event=="UNIT_SPELLCAST_SUCCEEDED" and unit=="player" and dock then dock=nil end end)
-- Direct party exchange only. Own medians, bounded, no relay, opt-in. A peer
-- estimate is not accepted until two distinct current party members agree.
local prefix="RQL521"
local queue,budget={},12
local function enabled() return n.Get("nav.rqShareLearning") and IsInGroup() and not IsInRaid() end
local function member(sender)
 for i=1,GetNumSubgroupMembers() do
  if C.UnitFullName("party"..i)==sender then return true end
 end
end
local function refill()
 queue={}
 if not enabled() then return end
 for k,e in pairs(state().edges) do
  if e.own and #e.own>=2 and #queue<80 then
   queue[#queue+1]=build().." "..k.." "..median(e.own)
  end
 end
end
f:RegisterEvent("CHAT_MSG_ADDON")
f:RegisterEvent("GROUP_ROSTER_UPDATE")
f:HookScript("OnEvent",function(_,event,pre,msg,dist,sender)
 if event=="GROUP_ROSTER_UPDATE" then incoming={};refill();return end
 if event~="CHAT_MSG_ADDON" or pre~=prefix or dist~="PARTY" or not enabled() or budget<=0 or type(msg)~="string" or #msg>120 or not member(sender) then return end
 budget=budget-1
 local b,k,s=msg:match("^(%d+) ([%w_%-]+) (%d+)$");s=tonumber(s)
 if b~=build() or not k or not plausible(k,s) then return end
 local e=incoming[k]
 if not e then
  local count=0;for _ in pairs(incoming) do count=count+1 end
  if count>=200 then return end
  e={};incoming[k]=e
 end
 e[sender]=s; local vals={};for _,v in pairs(e) do vals[#vals+1]=v end
 if #vals>=2 then
  table.sort(vals)
  if vals[#vals]-vals[1]<=math.max(10,vals[1]*.25) then
   local edges=state().edges
   if not edges[k] then
    local count=0;for _ in pairs(edges) do count=count+1 end
    if count>=600 then return end
    edges[k]={}
   end
   edges[k].peer=median(vals);N.RQRefresh()
  end
 end
end)
n.RegisterDefaults("nav",{rqShareLearning=false})
n.On("SETTING_CHANGED",function(path) if path=="nav.rqShareLearning" then incoming={};refill() end end)
n.OnLogin(function()
 if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(prefix) end
 n.NewTicker(1,tick)
 n.NewTicker(3,function()
  budget=12
  if not enabled() then queue={};return end
  local msg=table.remove(queue,1)
  if msg and C_ChatInfo and C_ChatInfo.SendAddonMessage then C_ChatInfo.SendAddonMessage(prefix,msg,"PARTY") end
 end)
 n.NewTicker(300,refill)
 refill()
end)
function A.Export()
 local r=state();local lines={"RexQuest measured journeys / WoW "..r.build}
 for _,t in ipairs(r.trips) do
  lines[#lines+1]=t.startZone.." -> "..t.target.." : "..t.seconds.."s (estimate "..t.expected.."s)"
  for _,v in ipairs(t.edges) do lines[#lines+1]="  "..v.k.." "..v.s.."s" end
  for _,v in ipairs(t.tickets or {}) do lines[#lines+1]="  ticket "..v.a.."-"..v.b.." "..v.s.."s "..v.p.." copper" end
 end
 n.UI.ShowCopy(T("Reisemessungen exportieren","Export journey readings"),table.concat(lines,"\n"))
end
function A.MenuItems()
 return {
 {text=A.Active() and T("Reiseerfassung abbrechen","Cancel journey capture") or T("Alternativen Reiseweg erfassen","Record alternative journey"),onClick=function() if A.Active() then A.Cancel() else A.Start() end end},
 {text=T("Reisemessungen exportieren","Export journey readings"),onClick=A.Export},
 {text=T("Reisedaten freiwillig in Gruppe teilen","Share journey data in party"),checked=n.Get("nav.rqShareLearning"),onClick=function() n.Set("nav.rqShareLearning",not n.Get("nav.rqShareLearning")) end}
 }
end
n.RegisterCommand("learnroute",function() if A.Active() then A.Cancel() else A.Start() end end,T("Alternativen Reiseweg erfassen","Record alternate journey"))
-- Pure test seams; no player state is mutated by these accessors.
A.Plausible=plausible
A.Median=median

A.TicketRecord=ticketRecord
A.AcceptedTicket=accepted
