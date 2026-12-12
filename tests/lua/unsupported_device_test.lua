local Test = dofile("tests/lua/_testlib.lua")
local Stub = dofile("tests/lua/qsys_stub.lua")

dofile("src/info.lua")
dofile("src/design.lua")
dofile("src/protocol.lua")

Properties = {}
for _, property in ipairs(GetProperties()) do Properties[property.Name] = { Value = property.Value } end
Properties["Auto Connect"].Value = false
Properties["Default ATEM IP"].Value = "192.0.2.150"
Properties["Debug Level"].Value = "Off"
Stub.InstallControls(GetControls({}))
dofile("src/runtime.lua")

local socket = Stub.LastSocket()
Controls.Connect:Trigger(true)
socket:Emit(AtemProtocol.makeIncomingPacket(AtemProtocol.FLAG_NEW_SESSION_ID, 0x7777, 0, 0, 0, ""), "192.0.2.150", 9910)

local topologyBytes = { 4, 64, 4, 24, 24, 4, 4, 0, 10, 4, 4, 2, 0, 2, 0, 0, 0, 0, 1, 0, 0, 0, 1, 1 }
local payload =
  AtemProtocol.commandBlock("_ver", AtemProtocol.u32be(131104)) ..
  AtemProtocol.commandBlock("_pin", AtemProtocol.padRight("ATEM 4 M/E Constellation 4K", 40) .. string.char(29)) ..
  AtemProtocol.commandBlock("_top", string.char(table.unpack(topologyBytes))) ..
  AtemProtocol.commandBlock("InCm", "")
socket:Emit(AtemProtocol.makeIncomingPacket(AtemProtocol.FLAG_ACK_REQUEST, 0x8888, 0, 0, 1, payload), "192.0.2.150", 9910)

Test.falsy(Controls.Connected.Boolean, "unsupported model does not connect")
Test.falsy(Controls.DeviceSupported.Boolean, "unsupported indicator")
Test.eq(Controls.Status.String, "Unsupported device", "unsupported status")
Test.contains(Controls.LastError.String, "Expected ATEM 1 M/E Constellation 4K", "expected model error")

local sendsBefore = #socket.sends
Controls.Program1:Trigger(true)
Test.eq(#socket.sends, sendsBefore, "write blocked for unsupported device")

Test.finish("unsupported device safety")
