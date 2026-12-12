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
Test.truthy(socket, "UDP socket created")
Test.eq(Controls.Status.String, "Ready", "initial status")

Controls.Connect:Trigger(true)
Test.eq(#socket.sends, 1, "hello sent")
Test.eq(socket.sends[1].address, "192.0.2.150", "hello target")
Test.eq(socket.sends[1].port, 9910, "hello port")
Test.eq(socket.sends[1].data, AtemProtocol.CONNECT_HELLO, "hello bytes")

socket:Emit(AtemProtocol.makeIncomingPacket(AtemProtocol.FLAG_NEW_SESSION_ID, 0x1234, 0, 0, 0, ""), "192.0.2.151", 9910)
Test.eq(Controls.InvalidPacketCount.String, "1", "wrong sender rejected")
Test.falsy(Controls.Connected.Boolean, "not connected from wrong sender")

socket:Emit(AtemProtocol.makeIncomingPacket(AtemProtocol.FLAG_NEW_SESSION_ID, 0x1234, 0, 0, 0, ""), "192.0.2.150", 9910)
Test.eq(Controls.Status.String, "Synchronizing", "sync status")
Test.falsy(Controls.Connected.Boolean, "session alone is not ready")

local topologyBytes = { 1, 32, 1, 6, 6, 2, 1, 0, 10, 1, 1, 0, 0, 2, 0, 0, 0, 0, 1, 0, 0, 0, 1, 1 }
local statePayload =
  AtemProtocol.commandBlock("_ver", AtemProtocol.u32be(131104)) ..
  AtemProtocol.commandBlock("_pin", AtemProtocol.padRight("ATEM 1 M/E Constellation 4K", 40) .. string.char(28)) ..
  AtemProtocol.commandBlock("_top", string.char(table.unpack(topologyBytes))) ..
  AtemProtocol.commandBlock("InPr", AtemProtocol.u16be(1) .. AtemProtocol.padRight("Camera Left", 20) .. AtemProtocol.padRight("CAM1", 4)) ..
  AtemProtocol.commandBlock("InPr", AtemProtocol.u16be(8006) .. AtemProtocol.padRight("Output 6", 20) .. AtemProtocol.padRight("OUT6", 4)) ..
  AtemProtocol.commandBlock("PrgI", string.char(0, 0) .. AtemProtocol.u16be(8)) ..
  AtemProtocol.commandBlock("PrvI", string.char(0, 0) .. AtemProtocol.u16be(7)) ..
  AtemProtocol.commandBlock("TrSS", string.char(0, 0, 1, 0, 3)) ..
  AtemProtocol.commandBlock("AuxS", string.char(5, 0) .. AtemProtocol.u16be(10)) ..
  AtemProtocol.commandBlock("KeOn", string.char(0, 3, 1, 0)) ..
  AtemProtocol.commandBlock("InCm", "")

socket:Emit(AtemProtocol.makeIncomingPacket(AtemProtocol.FLAG_ACK_REQUEST, 0x5678, 0, 0, 1, statePayload), "192.0.2.150", 9910)
Test.truthy(Controls.Connected.Boolean, "connected after supported sync")
Test.truthy(Controls.DeviceSupported.Boolean, "device supported")
Test.eq(Controls.ProductName.String, "ATEM 1 M/E Constellation 4K", "product feedback")
Test.eq(Controls.Input1Label.String, "Camera Left", "input label")
Test.eq(Controls.ProgramSource.String, "8", "program feedback")
Test.eq(Controls.PreviewSource.String, "7", "preview feedback")
Test.eq(Controls.Aux6Source.String, "10", "sixth AUX feedback")
Test.eq(Controls.Aux6Label.String, "Output 6", "output label")
Test.truthy(Controls.Aux6Input10.Boolean, "AUX matrix feedback")
Test.truthy(Controls.USK4OnAir.Boolean, "fourth USK feedback")
Test.truthy(Controls.USK1NextTransition.Boolean, "next transition key 1")
Test.eq(Controls.Status.String, "Connected and synchronized", "ready status")

local beforeRelease = #socket.sends
Controls.Program1:Trigger(false)
Test.eq(#socket.sends, beforeRelease, "toggle release does not send")
Controls.Program1:Trigger(true)
Test.contains(socket.sends[#socket.sends].data, "CPgI", "program command sent")
Test.eq(assert(AtemProtocol.parseHeader(socket.sends[#socket.sends].data)).sessionId, 0x5678, "command adopts synchronization session id")
Controls.Aux6Input10:Trigger(true)
Test.contains(socket.sends[#socket.sends].data, "CAuS", "AUX command sent")
Test.contains(socket.sends[#socket.sends].data, string.char(1, 5, 0, 10), "AUX 6 payload")
Controls.USK4OnAir:Trigger(false)
Test.contains(socket.sends[#socket.sends].data, "CKOn", "USK command sent")
Test.contains(socket.sends[#socket.sends].data, string.char(0, 3, 0, 0), "USK 4 payload")

Test.finish("Q-SYS runtime")
