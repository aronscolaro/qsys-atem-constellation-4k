-- Pure ATEM protocol helpers shared by the Q-SYS runtime and automated tests.

AtemProtocol = AtemProtocol or {}
local P = AtemProtocol

P.FLAG_ACK_REQUEST = 1
P.FLAG_NEW_SESSION_ID = 2
P.FLAG_RETRANSMIT_REQUEST = 8
P.FLAG_ACK_REPLY = 16
P.MAX_PACKET_ID = 32768
P.PROTOCOL_V8_0_1 = 131101
P.CONNECT_HELLO = string.char(
  0x10, 0x14, 0x53, 0xab, 0x00, 0x00, 0x00, 0x00, 0x00, 0x3a,
  0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
)

local function round(value)
  return math.floor((tonumber(value) or 0) + 0.5)
end

function P.clampInteger(value, minimum, maximum)
  value = round(value)
  if value < minimum then return minimum end
  if value > maximum then return maximum end
  return value
end

function P.u16be(value)
  value = round(value) % 65536
  return string.char(math.floor(value / 256), value % 256)
end

function P.u32be(value)
  value = math.floor(tonumber(value) or 0)
  local high = math.floor(value / 65536) % 65536
  local low = value % 65536
  return P.u16be(high) .. P.u16be(low)
end

function P.readU8(data, position)
  return string.byte(data or "", position) or 0
end

function P.readU16BE(data, position)
  return (P.readU8(data, position) * 256) + P.readU8(data, position + 1)
end

function P.readU32BE(data, position)
  return (P.readU16BE(data, position) * 65536) + P.readU16BE(data, position + 2)
end

function P.readAscii(data, position, length)
  return string.sub(data or "", position, position + length - 1)
end

function P.readCString(data, position, length)
  local raw = string.sub(data or "", position, position + length - 1)
  local zero = string.find(raw, "\0", 1, true)
  return zero and string.sub(raw, 1, zero - 1) or raw
end

function P.padRight(value, length)
  value = tostring(value or "")
  if #value >= length then return string.sub(value, 1, length) end
  return value .. string.rep("\0", length - #value)
end

function P.hex(data, maximumBytes)
  if type(data) ~= "string" then return "" end
  local count = math.min(#data, tonumber(maximumBytes) or #data)
  local output = {}
  for index = 1, count do output[index] = string.format("%02X", string.byte(data, index)) end
  local result = table.concat(output, " ")
  if count < #data then result = result .. string.format(" ... (+%d)", #data - count) end
  return result
end

function P.flagSet(flags, flag)
  return math.floor((tonumber(flags) or 0) / flag) % 2 == 1
end

function P.setFlag(mask, flag, enabled)
  local present = P.flagSet(mask, flag)
  if enabled and not present then return mask + flag end
  if not enabled and present then return mask - flag end
  return mask
end

function P.packetIdAfter(value)
  value = (tonumber(value) or 0) + 1
  return value >= P.MAX_PACKET_ID and 0 or value
end

function P.isPacketCoveredByAck(ackId, packetId)
  local tolerance = P.MAX_PACKET_ID / 2
  local shortlyBefore = packetId < ackId and packetId + tolerance > ackId
  local shortlyAfter = packetId > ackId and packetId < ackId + tolerance
  local beforeWrap = packetId > ackId + tolerance
  return packetId == ackId or ((shortlyBefore or beforeWrap) and not shortlyAfter)
end

function P.commandBlock(name, payload)
  payload = payload or ""
  assert(type(name) == "string" and #name == 4, "ATEM command name must contain exactly four bytes")
  return P.u16be(#payload + 8) .. P.u16be(0) .. name .. payload
end

function P.sourceCommand(name, source, me)
  assert(name == "CPgI" or name == "CPvI", "unsupported ATEM source command")
  return P.commandBlock(name, string.char(P.clampInteger(me or 0, 0, 255), 0) .. P.u16be(P.clampInteger(source, 0, 65535)))
end

function P.transitionCommand(name, me)
  assert(name == "DCut" or name == "DAut", "unsupported ATEM transition command")
  return P.commandBlock(name, string.char(P.clampInteger(me or 0, 0, 255), 0, 0, 0))
end

function P.transitionStyleCommand(style, selection, me)
  return P.commandBlock("CTTp", string.char(3, P.clampInteger(me or 0, 0, 255), P.clampInteger(style, 0, 4), P.clampInteger(selection or 1, 0, 31)))
end

function P.transitionSelectionCommand(selection, me)
  return P.commandBlock("CTTp", string.char(2, P.clampInteger(me or 0, 0, 255), 0, P.clampInteger(selection, 0, 31)))
end

function P.mixRateCommand(rate, me)
  return P.commandBlock("CTMx", string.char(P.clampInteger(me or 0, 0, 255), P.clampInteger(rate, 1, 250), 0, 0))
end

function P.dipRateCommand(rate, input, me)
  return P.commandBlock("CTDp", string.char(1, P.clampInteger(me or 0, 0, 255), P.clampInteger(rate, 1, 250), 0) .. P.u16be(input or 2001) .. P.u16be(0))
end

function P.dipInputCommand(input, rate, me)
  return P.commandBlock("CTDp", string.char(2, P.clampInteger(me or 0, 0, 255), P.clampInteger(rate or 30, 1, 250), 0) .. P.u16be(P.clampInteger(input, 0, 65535)) .. P.u16be(0))
end

function P.wipeRateCommand(rate, me)
  return P.commandBlock("CTWp", P.u16be(1) .. string.char(P.clampInteger(me or 0, 0, 255), P.clampInteger(rate, 1, 250), 0, 0) .. string.rep("\0", 14))
end

function P.previewTransitionCommand(enabled, me)
  return P.commandBlock("CTPr", string.char(P.clampInteger(me or 0, 0, 255), enabled and 1 or 0, 0, 0))
end

function P.fadeToBlackCommand(me)
  return P.commandBlock("FtbA", string.char(P.clampInteger(me or 0, 0, 255), 0, 0, 0))
end

function P.fadeToBlackRateCommand(rate, me)
  return P.commandBlock("FtbC", string.char(1, P.clampInteger(me or 0, 0, 255), P.clampInteger(rate, 1, 250), 0))
end

function P.auxSourceCommand(auxIndex, source)
  return P.commandBlock("CAuS", string.char(1, P.clampInteger(auxIndex, 0, 255)) .. P.u16be(P.clampInteger(source, 0, 65535)))
end

function P.uskOnAirCommand(uskIndex, enabled, me)
  return P.commandBlock("CKOn", string.char(P.clampInteger(me or 0, 0, 255), P.clampInteger(uskIndex, 0, 255), enabled and 1 or 0, 0))
end

function P.dskOnAirCommand(dskIndex, enabled)
  return P.commandBlock("CDsL", string.char(P.clampInteger(dskIndex, 0, 255), enabled and 1 or 0, 0, 0))
end

function P.dskTieCommand(dskIndex, enabled)
  return P.commandBlock("CDsT", string.char(P.clampInteger(dskIndex, 0, 255), enabled and 1 or 0, 0, 0))
end

function P.dskAutoCommand(dskIndex, towardsOnAir)
  return P.commandBlock("DDsA", string.char(1, P.clampInteger(dskIndex, 0, 255), towardsOnAir and 1 or 0, 0))
end

function P.dskRateCommand(dskIndex, rate)
  return P.commandBlock("CDsR", string.char(P.clampInteger(dskIndex, 0, 255), P.clampInteger(rate, 1, 250), 0, 0))
end

function P.macroRunCommand(index)
  return P.commandBlock("MAct", P.u16be(P.clampInteger(index, 0, 65534)) .. string.char(0, 0))
end

function P.macroStopCommand()
  return P.commandBlock("MAct", P.u16be(65535) .. string.char(1, 0))
end

function P.frameCommandPayload(payload, sessionId, packetId)
  payload = payload or ""
  local opcodeAndLength = (P.FLAG_ACK_REQUEST * 2048) + #payload + 12
  return P.u16be(opcodeAndLength) .. P.u16be(sessionId or 0) .. P.u16be(0) .. P.u16be(0) .. P.u16be(0) .. P.u16be(packetId or 0) .. payload
end

function P.ackPacket(sessionId, packetId)
  return P.u16be((P.FLAG_ACK_REPLY * 2048) + 12) .. P.u16be(sessionId or 0) .. P.u16be(packetId or 0) .. P.u16be(0) .. P.u16be(0) .. P.u16be(0)
end

function P.makeIncomingPacket(flags, sessionId, ackPacketId, retransmitFromId, packetId, payload)
  payload = payload or ""
  return P.u16be((flags * 2048) + #payload + 12) .. P.u16be(sessionId or 0) .. P.u16be(ackPacketId or 0) .. P.u16be(retransmitFromId or 0) .. P.u16be(0) .. P.u16be(packetId or 0) .. payload
end

function P.parseHeader(data)
  if type(data) ~= "string" or #data < 12 then return nil, "packet shorter than 12 bytes" end
  local opcodeAndLength = P.readU16BE(data, 1)
  local length = opcodeAndLength % 2048
  if length ~= #data then return nil, "declared packet length does not match datagram" end
  return {
    flags = math.floor(opcodeAndLength / 2048),
    length = length,
    sessionId = P.readU16BE(data, 3),
    ackPacketId = P.readU16BE(data, 5),
    retransmitFromId = P.readU16BE(data, 7),
    remotePacketId = P.readU16BE(data, 11),
    payload = length > 12 and string.sub(data, 13, length) or ""
  }
end

function P.parseProductIdentifier(raw)
  if type(raw) ~= "string" or #raw < 41 then return nil, "product identifier payload is too short" end
  return { productIdentifier = P.readCString(raw, 1, 40), model = P.readU8(raw, 41) }
end

function P.parseTopology(raw, apiVersion)
  if type(raw) ~= "string" or #raw < 13 then return nil, "topology payload is too short" end
  local offset = (tonumber(apiVersion) or 0) > P.PROTOCOL_V8_0_1 and 1 or 0
  local properties = {
    mixEffects = P.readU8(raw, 1),
    sources = P.readU8(raw, 2),
    downstreamKeyers = P.readU8(raw, 3),
    auxilliaries = P.readU8(raw, 4),
    mixMinusOutputs = P.readU8(raw, 5),
    mediaPlayers = P.readU8(raw, 6),
    multiviewers = offset > 0 and P.readU8(raw, 7) or -1,
    serialPorts = P.readU8(raw, 7 + offset),
    maxHyperdecks = P.readU8(raw, 8 + offset),
    DVEs = P.readU8(raw, 9 + offset),
    stingers = P.readU8(raw, 10 + offset),
    superSources = P.readU8(raw, 11 + offset),
    talkbackChannels = P.readU8(raw, 13 + offset),
    advancedChromaKeyers = false,
    onlyConfigurableOutputs = false
  }
  if #raw >= 23 + offset then
    properties.advancedChromaKeyers = P.readU8(raw, 22 + offset) == 1
    properties.onlyConfigurableOutputs = P.readU8(raw, 23 + offset) == 1
  end
  return properties
end

