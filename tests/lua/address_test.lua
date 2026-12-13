local Test = dofile("tests/lua/_testlib.lua")
local Stub = dofile("tests/lua/qsys_stub.lua")
dofile("src/info.lua")
dofile("src/design.lua")
dofile("src/protocol.lua")
Properties = {}
for _, property in ipairs(GetProperties()) do Properties[property.Name] = { Value = property.Value } end
Properties["Auto Connect"].Value = true
Properties["Debug Level"].Value = "Off"
Stub.InstallControls(GetControls({}))
dofile("src/runtime.lua")

Test.eq(Controls.Status.String, "ATEM IP required", "missing target is a setup prompt")
Test.falsy(Controls.Connect.Boolean, "no stale connect toggle")
Controls.IPAddress.String = "192.0.2.999"
Controls.Connect:Trigger(true)
Test.eq(Controls.Status.String, "Invalid ATEM IP", "invalid address")
Test.falsy(Controls.Connect.Boolean, "cancel invalid connection")
Controls.IPAddress.String = "192.0.2.20"
Controls.Connect:Trigger(true)
Test.eq(#Stub.LastSocket().sends, 1, "connect after correction")
Controls.IPAddress.String = ""
Controls.IPAddress.EventHandler()
Test.falsy(Controls.Connect.Boolean, "clearing an active address cancels the connection")
Test.falsy(Controls.Connected.Boolean, "no stale connection feedback")
