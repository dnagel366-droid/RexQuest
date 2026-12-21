-- RexQuest 0.1.0-beta.5.2, GPL-3.0-only. No pickup outside the confirmation click.
local _,n=...
local Q,C=n.QuestDB,n.QoL.Client
local function T(de,en) return n.Names.Language()=="deDE" and de or en end
local function keep()
 local c=n.CharState()
 c.cleanupKeep=c.cleanupKeep or {}
 return c.cleanupKeep
end
local function inspect(b,s)
 local v=C.SlotInfo(b,s)
 if not v or v.isLocked~=false or not v.itemID or not v.hyperlink or not v.stackCount or v.stackCount<1 then return end
 local list=Q.LeftoverQuests(v.itemID)
 if not list then return end
 local api=C_Container and C_Container.GetContainerItemQuestInfo
 local info=api and api(b,s)
 if not info or info.isActive or (info.questID or 0)~=0 or C.SlotStartsQuest(b,s) then return end
 local title=Q.GetQuestTitle(list[1].quest)
 if not title or title=="" then return end
 return {bag=b,slot=s,id=v.itemID,count=v.stackCount,link=v.hyperlink,title=title,
  key=table.concat({b,s,v.itemID,v.stackCount,v.hyperlink},"/")}
end
local frame,paint
local rows,chosen,page,exceptions={}, {},1,false
local pending=false
local function scan()
 pending=false
 local nextRows,selected={},{}
 if Q.IsRunning() and not InCombatLockdown() then
  for b=0,C.NumBags() do
   for s=1,C.NumSlots(b) do
    local r=inspect(b,s)
    if r then
     nextRows[#nextRows+1]=r
     selected[r.key]=chosen[r.key]
    end
   end
  end
 end
 rows,chosen=nextRows,selected
 if frame and frame:IsShown() then paint() end
end
local function schedule()
 if not pending then pending=true n.After(.45,scan) end
end
for _,event in ipairs({"BAG_UPDATE_DELAYED","QUEST_LOG_UPDATE","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","PLAYER_ENTERING_WORLD"}) do
 n.RegisterEvent(event,schedule)
end
n.On("QUESTDB_ITEM_QUESTS",schedule)
n.On("QUESTDB_LOADED",schedule)
n.On("QUESTDB_STARTED",schedule)
n.On("QUESTDB_UPDATED",schedule)
n.On("GUIDE_CHANGED",schedule)
local function cancel()
 n.Print(T("Entfernung abgebrochen. Tasche, Cursor oder Queststatus prüfen.","Removal cancelled. Check bags, cursor and quest status."))
 schedule()
end
local function remove(r)
 if not r or not chosen[r.key] or not frame:IsShown() or exceptions or InCombatLockdown()
  or not (GetCursorInfo and CursorHasItem and DeleteCursorItem and ClearCursor and C_Container and C_Container.PickupContainerItem)
  or GetCursorInfo() or CursorHasItem() or (MerchantFrame and MerchantFrame:IsShown()) or (TradeFrame and TradeFrame:IsShown()) then return cancel() end
 local fresh=inspect(r.bag,r.slot)
 if not fresh or fresh.key~=r.key then return cancel() end
 chosen[r.key]=nil
 C_Container.PickupContainerItem(r.bag,r.slot)
 local kind,id,link=GetCursorInfo()
 if kind~="item" or id~=r.id or link~=r.link or not CursorHasItem() then
  if CursorHasItem() then ClearCursor() end
  return cancel()
 end
 DeleteCursorItem()
 schedule()
end
local popup="REXQUEST_TROPHY_CONFIRM"
local function ask()
 if InCombatLockdown() or exceptions or StaticPopup_Visible(popup) then return end
 for _,r in ipairs(rows) do
  if chosen[r.key] then
   StaticPopupDialogs[popup]={
    text=T("Diesen Stapel unwiderruflich löschen?\n%s","Permanently delete this stack?\n%s"),
    button1=T("Löschen","Delete"),button2=CANCEL,timeout=0,whileDead=false,hideOnEscape=true,
    OnAccept=function(_,data) remove(data) end,
    OnCancel=function() chosen={} scan() end}
   StaticPopup_Show(popup,r.link.." × "..r.count.."\n"..r.title,nil,r)
   return
  end
 end
end
function n.CleanupShow()
 if frame then frame:Show() scan() return end
 local a=CreateFrame("Frame","RexQuestCleanup52",UIParent,"BasicFrameTemplateWithInset")
 frame=a
 a:SetSize(650,485) a:SetPoint("CENTER") a:SetFrameStrata("DIALOG") a:EnableMouse(true)
 a:SetScript("OnHide",function() chosen={} StaticPopup_Hide(popup) end)
 local function label(x,y,w)
  local l=a:CreateFontString(nil,"OVERLAY","GameFontHighlight")
  l:SetPoint("TOPLEFT",x,-y) l:SetWidth(w) l:SetJustifyH("LEFT")
  return l
 end
 local function btn(x,y,w,text,fn)
  local b=CreateFrame("Button",nil,a,"UIPanelButtonTemplate")
  b:SetPoint("TOPLEFT",x,-y) b:SetSize(w,26) b:SetText(text) b:SetScript("OnClick",fn)
  return b
 end
 label(14,5,540):SetText(T("RexQuest   /   Questgegenstände aufräumen","RexQuest   /   Clean up quest items"))
 local status=label(17,41,620)
 local lines={}
 for i=1,6 do
  local y=70+(i-1)*49
  local line={name=label(62,y,430),reason=label(62,y+19,430)}
  lines[i]=line
  line.check=btn(15,y,38,"",function()
   local k=line.row.key
   chosen[k]=not chosen[k] paint()
  end)
  line.protect=btn(500,y,135,"",function()
   local id=line.row.id
   if exceptions then keep()[id]=nil else keep()[id]=true end
   scan()
  end)
 end
 btn(14,369,40,"<",function() page=page-1 paint() end)
 btn(58,369,40,">",function() page=page+1 paint() end)
 local mode=btn(105,369,166,"",function()
  exceptions=not exceptions page=1 chosen={} scan()
 end)
 local all=btn(276,369,165,"",function()
  local any=false
  for _,r in ipairs(rows) do if not chosen[r.key] then any=true end end
  for _,r in ipairs(rows) do chosen[r.key]=any end
  paint()
 end)
 local del=btn(446,369,190,"",ask)
 local field=CreateFrame("EditBox",nil,a,"InputBoxTemplate")
 field:SetPoint("TOPLEFT",22,-407) field:SetSize(96,26) field:SetAutoFocus(false) field:SetNumeric(true) field:SetMaxLetters(9)
 btn(124,407,195,T("Item-ID schützen","Protect item ID"),function()
  local id=tonumber(field:GetText())
  if id and id>0 and id==math.floor(id) then keep()[id]=true field:SetText("") exceptions=true page=1 scan() end
 end)
 label(17,448,616):SetText(T("Nur geprüfte Trophäen. Jeder Stapel erfordert eine eigene Bestätigung.","Reviewed trophies only. Each stack needs separate confirmation."))
 paint=function()
  local data,total=rows,0
  if exceptions then
   data={}
   for id in pairs(keep()) do data[#data+1]={id=id} end
   table.sort(data,function(x,y) return x.id<y.id end)
  end
  for _,r in ipairs(rows) do if chosen[r.key] then total=total+1 end end
  local pages=math.max(1,math.ceil(#data/6))
  page=math.max(1,math.min(page,pages))
  local text=exceptions and T("Ausnahmen","Exceptions") or T("Sichere Vorschläge","Eligible stacks")
  if not exceptions and not Q.IsRunning() then text=T("Questdatenbank inaktiv","Quest database inactive")
  elseif not exceptions and InCombatLockdown() then text=T("Im Kampf pausiert","Paused in combat") end
  status:SetText(text.."  ·  "..#data.."     /     "..T("Seite ","Page ")..page.." / "..pages)
  for i,l in ipairs(lines) do
   local r=data[(page-1)*6+i]
   l.row=r
   l.check:Hide() l.protect:Hide() l.name:SetText("") l.reason:SetText("")
   if r then
    l.protect:Show()
    l.protect:SetText(exceptions and T("Freigeben","Unprotect") or T("Schützen","Protect"))
    if exceptions then
     l.name:SetText(r.id.."   "..(n.Compat.GetItemName(r.id) or ""))
    else
     l.check:Show() l.check:SetText(chosen[r.key] and "X" or "-")
     l.name:SetText(r.link.." × "..r.count)
     l.reason:SetText(T("Quest und Kette erledigt · ","Quest and chain complete · ")..r.title)
    end
   end
  end
  mode:SetText(exceptions and T("Zurück","Back") or T("Ausnahmen","Exceptions"))
  all:SetText(total==#rows and #rows>0 and T("Abwählen","Clear") or T("Alle auswählen","Select all"))
  del:SetText(T("Einzeln löschen","Delete one").." ("..total..")")
  if total>0 and not exceptions then del:Enable() else del:Disable() end
  if #rows>0 and not exceptions then all:Enable() else all:Disable() end
 end
 scan()
end

