local Test = dofile("tests/lua/_testlib.lua")
dofile("src/protocol.lua")

local P = AtemProtocol
local function compactHex(data) return (P.hex(data):gsub(" ", "")) end

Test.eq(compactHex(P.sourceCommand("CPvI", 5, 0)), "000C00004350764900000005", "preview command")
Test.eq(compactHex(P.sourceCommand("CPgI", 10, 0)), "000C0000435067490000000A", "program command")
Test.eq(compactHex(P.transitionCommand("DCut", 0)), "000C00004443757400000000", "cut command")
Test.eq(compactHex(P.transitionCommand("DAut", 0)), "000C00004441757400000000", "auto command")
Test.eq(compactHex(P.transitionStyleCommand(4, 31, 0)), "000C0000435454700300041F", "transition style and selection")
Test.eq(compactHex(P.transitionSelectionCommand(17, 0)), "000C00004354547002000011", "transition selection")
Test.eq(compactHex(P.mixRateCommand(30, 0)), "000C000043544D78001E0000", "mix rate")
Test.eq(compactHex(P.dipRateCommand(20, 2001, 0)), "00100000435444700100140007D10000", "dip rate")
Test.eq(compactHex(P.dipInputCommand(2002, 20, 0)), "00100000435444700200140007D20000", "dip source")
Test.eq(compactHex(P.previewTransitionCommand(true, 0)), "000C00004354507200010000", "preview transition")
Test.eq(compactHex(P.fadeToBlackCommand(0)), "000C00004674624100000000", "fade to black")
Test.eq(compactHex(P.fadeToBlackRateCommand(30, 0)), "000C00004674624301001E00", "fade to black rate")
Test.eq(compactHex(P.auxSourceCommand(5, 10010)), "000C0000434175530105271A", "sixth AUX")
Test.eq(compactHex(P.uskOnAirCommand(3, true, 0)), "000C0000434B4F6E00030100", "fourth USK")
Test.eq(compactHex(P.dskOnAirCommand(0, true)), "000C00004344734C00010000", "DSK on-air")
Test.eq(compactHex(P.dskTieCommand(0, true)), "000C00004344735400010000", "DSK tie")
Test.eq(compactHex(P.dskAutoCommand(0, true)), "000C00004444734101000100", "DSK auto")
Test.eq(compactHex(P.dskRateCommand(0, 30)), "000C000043447352001E0000", "DSK rate")
Test.eq(compactHex(P.macroRunCommand(9)), "000C00004D41637400090000", "macro 10")
Test.eq(compactHex(P.macroStopCommand()), "000C00004D416374FFFF0100", "macro stop")

local framed = P.frameCommandPayload(P.sourceCommand("CPgI", 8, 0), 0x1234, 7)
local header = assert(P.parseHeader(framed))
Test.eq(header.sessionId, 0x1234, "session id")
Test.eq(header.remotePacketId, 7, "packet id")
Test.truthy(P.flagSet(header.flags, P.FLAG_ACK_REQUEST), "ACK request flag")
Test.contains(header.payload, "CPgI", "framed payload")
Test.falsy(P.parseHeader(string.sub(framed, 1, #framed - 1)), "truncated frame rejected")

local product = assert(P.parseProductIdentifier(P.padRight("ATEM 1 M/E Constellation 4K", 40) .. string.char(28)))
Test.eq(product.productIdentifier, "ATEM 1 M/E Constellation 4K", "product identifier")
Test.eq(product.model, 28, "model enum")

local bytes = { 1, 32, 1, 6, 6, 2, 1, 0, 10, 1, 1, 0, 0, 2, 0, 0, 0, 0, 1, 0, 0, 0, 1, 1 }
local topology = assert(P.parseTopology(string.char(table.unpack(bytes)), 131104))
Test.eq(topology.mixEffects, 1, "M/E topology")
Test.eq(topology.auxilliaries, 6, "AUX topology")
Test.eq(topology.downstreamKeyers, 1, "DSK topology")
Test.eq(topology.DVEs, 1, "DVE topology")
Test.truthy(topology.advancedChromaKeyers, "advanced chroma capability")
Test.truthy(topology.onlyConfigurableOutputs, "configurable outputs capability")

Test.eq(P.setFlag(1, 8, true), 9, "set flag")
Test.eq(P.setFlag(9, 8, false), 1, "clear flag")
Test.eq(P.packetIdAfter(32767), 0, "packet id wraps")

Test.finish("ATEM protocol")
