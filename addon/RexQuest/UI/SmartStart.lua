-- Route selection is part of the existing Install wizard.
local ADDON, ns = ...
function ns.UI.ShowSmartStart()
    if ns.UI.Welcome then ns.UI.Welcome.Show("smartstart") end
end
ns.On("SHOW_SMART_START", ns.UI.ShowSmartStart)
ns.RegisterCommand("start", ns.UI.ShowSmartStart, ns.L["Plan my quest route"])
