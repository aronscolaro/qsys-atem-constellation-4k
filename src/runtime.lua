if Controls then
  local function RuntimeProp(name, fallback)
    if Properties and Properties[name] and Properties[name].Value ~= nil then return Properties[name].Value end
    return fallback
  end

  local ATEM_PORT = AtemProtocol.clampInteger(RuntimeProp("ATEM Port", ATEM_DEFAULT_PORT), 1, 65535)
  local DEFAULT_IP = tostring(RuntimeProp("Default ATEM IP", ATEM_DEFAULT_IP) or "")
  local DEFAULT_LOCAL_IP = tostring(RuntimeProp("Default Local IP", "") or "")
  local TRANSITION_FPS = AtemProtocol.clampInteger(RuntimeProp("Transition FPS", ATEM_DEFAULT_TRANSITION_FPS), 1, 60)
  local AUTO_CONNECT = RuntimeProp("Auto Connect", true) == true
  local DEBUG_LEVEL = tostring(RuntimeProp("Debug Level", "Status") or "Status")

  local socket = UdpSocket.New()
  local timer = Timer.New()

  local socket_open = false
  local socket_open_ip = nil
  local connect_desired = false
  local established = false
  local initial_sync_complete = false
  local supported = false
  local session_id = 0
  local next_send_packet_id = 1
  local seconds_since_receive = 999
  local in_flight = {}
  local suppress_events = false

  local product_name = ""
  local model_id = nil
  local api_version = nil
  local topology = nil
  local source_names = {}
  local program_source = nil
  local preview_source = nil
  local aux_sources = {}
  local usk_state = {}
  local dsk_state = {}
  local transition_style = nil
  local transition_selection = 1
  local transition_preview = false
  local transition_in_progress = false
  local transition_remaining_frames = 0
  local mix_rate = nil
  local dip_rate = nil
  local dip_input = nil
  local wipe_rate = nil
  local fade_to_black_rate = nil
  local fade_to_black_full = false
  local fade_to_black_in_progress = false
  local macro_labels = {}
  local macro_running = false
  local macro_waiting = false
  local macro_index = nil
  local tx_count = 0
  local rx_count = 0
  local invalid_packet_count = 0

  local function trim(value)
    if value == nil then return "" end
    return tostring(value):match("^%s*(.-)%s*$")
  end

  local function ctl(name)
    return Controls and Controls[name] or nil
  end

  local function setProp(name, property, value)
    local control = ctl(name)
    if control then pcall(function() control[property] = value end) end
  end

  local function setText(name, value)
    setProp(name, "String", value == nil and "" or tostring(value))
  end

  local function setNumber(name, value)
    if value == nil then return end
    setProp(name, "Value", value)
    setProp(name, "String", tostring(value))
  end

  local function setBool(name, value)
    value = value == true
    setProp(name, "Boolean", value)
    setProp(name, "Value", value and 1 or 0)
  end

  local function printStatus(message)
    if DEBUG_LEVEL ~= "Off" then print("ATEM: " .. tostring(message)) end
  end

  local function printTraffic(direction, data)
    if DEBUG_LEVEL == "Tx/Rx Hex" then print("ATEM " .. direction .. ": " .. AtemProtocol.hex(data, 256)) end
  end

  local function setStatus(message)
    setText("Status", message)
    printStatus(message)
  end

  local function setError(message)
    setText("LastError", message)
    printStatus("ERROR: " .. tostring(message))
  end

  local function sourceName(source)
    if source == nil then return "" end
    return source_names[source] or ("Source " .. tostring(source))
  end

  local function topologyText()
    if not topology then return "Waiting for topology" end
    return string.format(
      "%d M/E | %d sources | %d AUX | %d USK | %d DSK | %d DVE | %d media players",
      topology.mixEffects or 0,
      topology.sources or 0,
      topology.auxilliaries or 0,
      ATEM_MAX_USK,
      topology.downstreamKeyers or 0,
      topology.DVEs or 0,
      topology.mediaPlayers or 0
    )
  end

  local function sourceListText()
    local ids = {}
    for id, _ in pairs(source_names) do table.insert(ids, id) end
    table.sort(ids)
    local parts = {}
    for _, id in ipairs(ids) do table.insert(parts, tostring(id) .. "=" .. tostring(source_names[id])) end
    return table.concat(parts, "  |  ")
  end

  local function transitionStyleName(style)
    local names = { [0] = "Mix", [1] = "Dip", [2] = "Wipe", [3] = "DVE", [4] = "Stinger" }
    return names[style] or (style == nil and "Unknown" or tostring(style))
  end

  local function formatTransitionRate(rateFrames)
    if rateFrames == nil then return "" end
    rateFrames = AtemProtocol.clampInteger(rateFrames, 1, 250)
    return string.format("%d:%02d", math.floor(rateFrames / TRANSITION_FPS), rateFrames % TRANSITION_FPS)
  end

  local function parseTransitionRate(value)
    local text = trim(value)
    local seconds, frames = string.match(text, "^(%d+):(%d+)$")
    if seconds then
      seconds, frames = tonumber(seconds), tonumber(frames)
      if frames >= TRANSITION_FPS then return nil end
      return AtemProtocol.clampInteger((seconds * TRANSITION_FPS) + frames, 1, 250)
    end
    local whole = tonumber(text)
    if whole and whole >= 0 and whole == math.floor(whole) then return AtemProtocol.clampInteger(whole * TRANSITION_FPS, 1, 250) end
    return nil
  end

  local function deviceMatchesTarget()
    if product_name ~= ATEM_EXPECTED_PRODUCT or not topology then return false end
    return topology.mixEffects == 1 and topology.auxilliaries == ATEM_MAX_AUX and topology.downstreamKeyers == ATEM_MAX_DSK
  end

  local function updateFeedback()
    suppress_events = true
    supported = initial_sync_complete and deviceMatchesTarget()
    setBool("Connected", established and initial_sync_complete and supported)
    setBool("DeviceSupported", supported)
    setText("ProductName", product_name)
    setText("ApiVersion", api_version)
    setText("Topology", topologyText())
    setText("SourceList", sourceListText())
    setNumber("TxCount", tx_count)
    setNumber("RxCount", rx_count)
    setNumber("InvalidPacketCount", invalid_packet_count)

    setNumber("ProgramSource", program_source)
    setText("ProgramSourceName", sourceName(program_source))
    setNumber("PreviewSource", preview_source)
    setText("PreviewSourceName", sourceName(preview_source))
    for index = 1, ATEM_MAX_INPUTS do
      setText("Input" .. index .. "Label", source_names[index] or ("Input " .. index))
      setBool("Program" .. index, program_source == index)
      setBool("Preview" .. index, preview_source == index)
    end

    setText("TransitionStyle", transitionStyleName(transition_style))
    setText("TransitionStatus", transition_in_progress and ("In transition / " .. tostring(transition_remaining_frames) .. " frames") or "Idle")
    local styleNames = { [0] = "Mix", [1] = "Dip", [2] = "Wipe", [3] = "DVE", [4] = "Stinger" }
    for style = 0, 4 do setBool("Transition" .. styleNames[style], transition_style == style) end
    setBool("BackgroundNextTransition", AtemProtocol.flagSet(transition_selection or 0, 1))
    setBool("PreviewTransition", transition_preview)
    setNumber("MixRate", mix_rate)
    setNumber("DipRate", dip_rate)
    setNumber("DipInput", dip_input)
    setNumber("WipeRate", wipe_rate)
    setNumber("FadeToBlackRate", fade_to_black_rate and (fade_to_black_rate / TRANSITION_FPS) or nil)
    setText("FadeToBlackRateTimecode", formatTransitionRate(fade_to_black_rate))
    setText("FadeToBlackStatus", fade_to_black_full and "Black" or (fade_to_black_in_progress and "Moving" or "Clear"))

    for aux = 1, ATEM_MAX_AUX do
      local selected = aux_sources[aux]
      setText("Aux" .. aux .. "Label", source_names[8000 + aux] or ("AUX " .. aux))
      setNumber("Aux" .. aux .. "Source", selected)
      setText("Aux" .. aux .. "SourceName", sourceName(selected))
      for input = 1, ATEM_MAX_INPUTS do setBool("Aux" .. aux .. "Input" .. input, selected == input) end
    end

    for index = 1, ATEM_MAX_USK do
      local keyer = usk_state[index] or {}
      local nextTransition = AtemProtocol.flagSet(transition_selection or 0, 2 ^ index)
      setBool("USK" .. index .. "OnAir", keyer.onAir == true)
      setBool("USK" .. index .. "NextTransition", nextTransition)
      setText("USK" .. index .. "Status", (keyer.onAir and "On Air" or "Off Air") .. (nextTransition and " / Next" or ""))
    end

    local dsk = dsk_state[1] or {}
    setBool("DSK1OnAir", dsk.onAir == true)
    setBool("DSK1Tie", dsk.tie == true)
    setNumber("DSK1Rate", dsk.rate)
    setText("DSK1Status", dsk.inTransition and ("Moving / " .. tostring(dsk.remainingFrames or 0) .. " frames") or (dsk.onAir and "On Air" or "Off Air"))

    setText("MacroStatus", macro_running and ("Running " .. tostring((macro_index or 0) + 1) .. (macro_waiting and " / Waiting" or "")) or "Idle")
    for index = 1, ATEM_MAX_MACROS do setText("Macro" .. index .. "Label", macro_labels[index] or "") end
    suppress_events = false
  end

  local function evaluateConnectionState()
    supported = initial_sync_complete and deviceMatchesTarget()
    if initial_sync_complete then
      if supported then setStatus("Connected and synchronized")
      else
        setStatus("Unsupported device")
        setError("Expected " .. ATEM_EXPECTED_PRODUCT .. "; received " .. (product_name ~= "" and product_name or "unknown device"))
      end
    end
    updateFeedback()
  end

  local function targetIp()
    local control = ctl("IPAddress")
    if control and trim(control.String) ~= "" then return trim(control.String) end
    return trim(DEFAULT_IP)
  end

  local function validIPv4(value)
    local a, b, c, d = string.match(value or "", "^(%d+)%.(%d+)%.(%d+)%.(%d+)$")
    if not a then return false end
    for _, octet in ipairs({ a, b, c, d }) do if tonumber(octet) > 255 then return false end end
    return true
  end

  local function localIp()
    return trim(DEFAULT_LOCAL_IP) ~= "" and trim(DEFAULT_LOCAL_IP) or nil
  end

  local function closeSocket()
    if socket_open then pcall(function() socket:Close() end) end
    socket_open = false
    socket_open_ip = nil
  end

  local function openSocket()
    local bindIp = localIp()
    if socket_open and socket_open_ip == bindIp then return true end
    closeSocket()
    local ok, err = pcall(function() socket:Open(bindIp, nil) end)
    if not ok then ok, err = pcall(function() socket:Open(bindIp, 0) end) end
    if not ok then setError("UDP open failed: " .. tostring(err)); setStatus("UDP open failed"); return false end
    socket_open, socket_open_ip = true, bindIp
    return true
  end

  local function recordTx(data, label)
    tx_count = tx_count + 1
    setText("LastTX", (label and (label .. " | ") or "") .. AtemProtocol.hex(data, 160))
    setNumber("TxCount", tx_count)
    printTraffic("TX", data)
  end

  local function recordRx(data)
    rx_count = rx_count + 1
    setText("LastRX", AtemProtocol.hex(data, 160))
    setNumber("RxCount", rx_count)
    printTraffic("RX", data)
  end

  local function markInvalid(reason)
    invalid_packet_count = invalid_packet_count + 1
    setNumber("InvalidPacketCount", invalid_packet_count)
    if DEBUG_LEVEL == "Tx/Rx Hex" then print("ATEM invalid RX: " .. tostring(reason)) end
  end

  local function sendRaw(data, label)
    if not openSocket() then return false end
    local ok, err = pcall(function() socket:Send(targetIp(), ATEM_PORT, data) end)
    if not ok then
      socket_open = false
      if openSocket() then ok, err = pcall(function() socket:Send(targetIp(), ATEM_PORT, data) end) end
    end
    if not ok then setError("UDP send failed: " .. tostring(err)); setStatus("UDP send failed"); return false end
    recordTx(data, label)
    return true
  end

  local function resetSession()
    established = false
    initial_sync_complete = false
    supported = false
    session_id = 0
    next_send_packet_id = 1
    seconds_since_receive = 0
    in_flight = {}
    product_name, model_id, api_version, topology = "", nil, nil, nil
    source_names, aux_sources, usk_state, dsk_state = {}, {}, {}, {}
    program_source, preview_source = nil, nil
    transition_style, transition_selection = nil, 1
    setBool("Connected", false)
    setBool("DeviceSupported", false)
    updateFeedback()
  end

  local function sendAck(packetId)
    return sendRaw(AtemProtocol.ackPacket(session_id, packetId), "ACK")
  end

  local function sendCommandPayload(command, label)
    if not established or not initial_sync_complete or not supported then
      setStatus(initial_sync_complete and "Unsupported device" or "ATEM is not synchronized")
      return false
    end
    local packetId = next_send_packet_id
    next_send_packet_id = AtemProtocol.packetIdAfter(next_send_packet_id)
    local packet = AtemProtocol.frameCommandPayload(command, session_id, packetId)
    table.insert(in_flight, { packetId = packetId, packet = packet, label = label, age = 0, retries = 0 })
    return sendRaw(packet, label)
  end

  local function sendProgram(source) return sendCommandPayload(AtemProtocol.sourceCommand("CPgI", source, ATEM_DEFAULT_ME), "Program " .. tostring(source)) end
  local function sendPreview(source) return sendCommandPayload(AtemProtocol.sourceCommand("CPvI", source, ATEM_DEFAULT_ME), "Preview " .. tostring(source)) end
  local function sendCut() return sendCommandPayload(AtemProtocol.transitionCommand("DCut", ATEM_DEFAULT_ME), "Cut") end
  local function sendAuto() return sendCommandPayload(AtemProtocol.transitionCommand("DAut", ATEM_DEFAULT_ME), "Auto") end
  local function sendTransitionStyle(style) return sendCommandPayload(AtemProtocol.transitionStyleCommand(style, transition_selection or 1, ATEM_DEFAULT_ME), "Transition style " .. tostring(style)) end
  local function sendTransitionSelection(selection) return sendCommandPayload(AtemProtocol.transitionSelectionCommand(selection, ATEM_DEFAULT_ME), "Next transition " .. tostring(selection)) end
  local function sendMixRate(rate) return sendCommandPayload(AtemProtocol.mixRateCommand(rate, ATEM_DEFAULT_ME), "Mix rate") end
  local function sendDipRate(rate) return sendCommandPayload(AtemProtocol.dipRateCommand(rate, dip_input or 2001, ATEM_DEFAULT_ME), "Dip rate") end
  local function sendDipInput(source) return sendCommandPayload(AtemProtocol.dipInputCommand(source, dip_rate or 30, ATEM_DEFAULT_ME), "Dip input") end
  local function sendWipeRate(rate) return sendCommandPayload(AtemProtocol.wipeRateCommand(rate, ATEM_DEFAULT_ME), "Wipe rate") end
  local function sendPreviewTransition(enabled) return sendCommandPayload(AtemProtocol.previewTransitionCommand(enabled, ATEM_DEFAULT_ME), "Preview transition") end
  local function sendFadeToBlack() return sendCommandPayload(AtemProtocol.fadeToBlackCommand(ATEM_DEFAULT_ME), "Fade to black") end
  local function sendFadeToBlackRateFrames(rate) return sendCommandPayload(AtemProtocol.fadeToBlackRateCommand(rate, ATEM_DEFAULT_ME), "FTB rate") end
  local function sendAuxSource(aux, source) return sendCommandPayload(AtemProtocol.auxSourceCommand(aux - 1, source), "AUX " .. aux .. " source " .. source) end
  local function sendUskOnAir(index, enabled) return sendCommandPayload(AtemProtocol.uskOnAirCommand(index - 1, enabled, ATEM_DEFAULT_ME), "USK " .. index .. " on-air") end
  local function sendDskOnAir(enabled) return sendCommandPayload(AtemProtocol.dskOnAirCommand(0, enabled), "DSK 1 on-air") end
  local function sendDskTie(enabled) return sendCommandPayload(AtemProtocol.dskTieCommand(0, enabled), "DSK 1 tie") end
  local function sendDskAuto()
    local dsk = dsk_state[1] or {}
    return sendCommandPayload(AtemProtocol.dskAutoCommand(0, dsk.onAir ~= true), "DSK 1 auto")
  end
  local function sendDskRate(rate) return sendCommandPayload(AtemProtocol.dskRateCommand(0, rate), "DSK 1 rate") end
  local function sendMacroRun(index) return sendCommandPayload(AtemProtocol.macroRunCommand(index - 1), "Macro " .. index) end
  local function sendMacroStop() return sendCommandPayload(AtemProtocol.macroStopCommand(), "Macro stop") end

  local function handleAck(ackPacketId)
    local remaining = {}
    for _, packet in ipairs(in_flight) do
      if not AtemProtocol.isPacketCoveredByAck(ackPacketId, packet.packetId) then table.insert(remaining, packet) end
    end
    in_flight = remaining
  end

  local function retransmitFrom(fromPacketId)
    for _, packet in ipairs(in_flight) do
      if packet.packetId == fromPacketId or not AtemProtocol.isPacketCoveredByAck(fromPacketId, packet.packetId) then
        packet.age = 0
        packet.retries = packet.retries + 1
        sendRaw(packet.packet, (packet.label or "Command") .. " retry")
      end
    end
  end

  local function parseCommands(payload)
    local position = 1
    local dirty = false
    while position + 7 <= #payload do
      local commandLength = AtemProtocol.readU16BE(payload, position)
      if commandLength < 8 or position + commandLength - 1 > #payload then markInvalid("invalid command block length"); break end
      local name = AtemProtocol.readAscii(payload, position + 4, 4)
      local raw = string.sub(payload, position + 8, position + commandLength - 1)

      if name == "_ver" and #raw >= 4 then
        api_version = AtemProtocol.readU32BE(raw, 1); dirty = true
      elseif name == "_pin" and #raw >= 41 then
        local product = AtemProtocol.parseProductIdentifier(raw)
        if product then product_name, model_id = product.productIdentifier, product.model; dirty = true end
      elseif name == "_top" then
        local parsed = AtemProtocol.parseTopology(raw, api_version)
        if parsed then topology = parsed; dirty = true end
      elseif name == "InCm" then
        initial_sync_complete = true; dirty = true
      elseif name == "InPr" and #raw >= 26 then
        local id = AtemProtocol.readU16BE(raw, 1)
        local longName = AtemProtocol.readCString(raw, 3, 20)
        local shortName = AtemProtocol.readCString(raw, 23, 4)
        source_names[id] = longName ~= "" and longName or (shortName ~= "" and shortName or ("Source " .. id)); dirty = true
      elseif name == "PrgI" and #raw >= 4 and AtemProtocol.readU8(raw, 1) == ATEM_DEFAULT_ME then
        program_source = AtemProtocol.readU16BE(raw, 3); dirty = true
      elseif name == "PrvI" and #raw >= 4 and AtemProtocol.readU8(raw, 1) == ATEM_DEFAULT_ME then
        preview_source = AtemProtocol.readU16BE(raw, 3); dirty = true
      elseif name == "TrSS" and #raw >= 5 and AtemProtocol.readU8(raw, 1) == ATEM_DEFAULT_ME then
        transition_style = AtemProtocol.readU8(raw, 4)
        transition_selection = AtemProtocol.readU8(raw, 5); dirty = true
      elseif name == "TrPr" and #raw >= 2 and AtemProtocol.readU8(raw, 1) == ATEM_DEFAULT_ME then
        transition_preview = AtemProtocol.readU8(raw, 2) == 1; dirty = true
      elseif name == "TrPs" and #raw >= 3 and AtemProtocol.readU8(raw, 1) == ATEM_DEFAULT_ME then
        transition_in_progress = AtemProtocol.readU8(raw, 2) == 1
        transition_remaining_frames = AtemProtocol.readU8(raw, 3); dirty = true
      elseif name == "TMxP" and #raw >= 2 and AtemProtocol.readU8(raw, 1) == ATEM_DEFAULT_ME then
        mix_rate = AtemProtocol.readU8(raw, 2); dirty = true
      elseif name == "TDpP" and #raw >= 4 and AtemProtocol.readU8(raw, 1) == ATEM_DEFAULT_ME then
        dip_rate = AtemProtocol.readU8(raw, 2)
        dip_input = AtemProtocol.readU16BE(raw, 3); dirty = true
      elseif name == "TWpP" and #raw >= 2 and AtemProtocol.readU8(raw, 1) == ATEM_DEFAULT_ME then
        wipe_rate = AtemProtocol.readU8(raw, 2); dirty = true
      elseif name == "FtbP" and #raw >= 2 and AtemProtocol.readU8(raw, 1) == ATEM_DEFAULT_ME then
        fade_to_black_rate = AtemProtocol.readU8(raw, 2); dirty = true
      elseif name == "FtbS" and #raw >= 3 and AtemProtocol.readU8(raw, 1) == ATEM_DEFAULT_ME then
        fade_to_black_full = AtemProtocol.readU8(raw, 2) == 1
        fade_to_black_in_progress = AtemProtocol.readU8(raw, 3) == 1; dirty = true
      elseif name == "AuxS" and #raw >= 4 then
        local aux = AtemProtocol.readU8(raw, 1) + 1
        if aux >= 1 and aux <= ATEM_MAX_AUX then aux_sources[aux] = AtemProtocol.readU16BE(raw, 3); dirty = true end
      elseif name == "KeOn" and #raw >= 3 and AtemProtocol.readU8(raw, 1) == ATEM_DEFAULT_ME then
        local index = AtemProtocol.readU8(raw, 2) + 1
        if index >= 1 and index <= ATEM_MAX_USK then
          usk_state[index] = usk_state[index] or {}
          usk_state[index].onAir = AtemProtocol.readU8(raw, 3) == 1; dirty = true
        end
      elseif name == "DskS" and #raw >= 4 then
        local index = AtemProtocol.readU8(raw, 1) + 1
        if index == 1 then
          local dsk = dsk_state[index] or {}
          dsk.onAir = AtemProtocol.readU8(raw, 2) == 1
          dsk.inTransition = AtemProtocol.readU8(raw, 3) == 1
          dsk.isAuto = AtemProtocol.readU8(raw, 4) == 1
          dsk.remainingFrames = AtemProtocol.readU8(raw, #raw >= 6 and 6 or 5)
          dsk_state[index] = dsk; dirty = true
        end
      elseif name == "DskP" and #raw >= 3 then
        local index = AtemProtocol.readU8(raw, 1) + 1
        if index == 1 then
          local dsk = dsk_state[index] or {}
          dsk.tie = AtemProtocol.readU8(raw, 2) == 1
          dsk.rate = AtemProtocol.readU8(raw, 3)
          dsk_state[index] = dsk; dirty = true
        end
      elseif name == "MPrp" and #raw >= 8 then
        local index = AtemProtocol.readU16BE(raw, 1) + 1
        if index >= 1 and index <= ATEM_MAX_MACROS then
          local used = AtemProtocol.readU8(raw, 3) ~= 0
          local nameLength = AtemProtocol.readU16BE(raw, 5)
          local macroName = AtemProtocol.readCString(raw, 9, math.min(nameLength, math.max(0, #raw - 8)))
          macro_labels[index] = used and macroName or ""; dirty = true
        end
      elseif name == "MRPr" and #raw >= 4 then
        local flags = AtemProtocol.readU8(raw, 1)
        macro_running = AtemProtocol.flagSet(flags, 1)
        macro_waiting = AtemProtocol.flagSet(flags, 2)
        macro_index = AtemProtocol.readU16BE(raw, 3); dirty = true
      end

      position = position + commandLength
    end
    if dirty then evaluateConnectionState() end
  end

  local function connect()
    local ip = targetIp()
    if not validIPv4(ip) then
      connect_desired = false
      timer:Stop()
      resetSession()
      closeSocket()
      setBool("Connect", false)
      setError(ip == "" and "" or "Invalid ATEM IPv4 address: " .. ip)
      setStatus(ip == "" and "ATEM IP required" or "Invalid ATEM IP")
      return
    end
    connect_desired = true
    setBool("Connect", true)
    resetSession()
    setStatus("Connecting to " .. ip .. ":" .. ATEM_PORT)
    if sendRaw(AtemProtocol.CONNECT_HELLO, "Hello") then timer:Start(1) end
  end

  local function disconnect()
    connect_desired = false
    timer:Stop()
    resetSession()
    closeSocket()
    setBool("Connect", false)
    setStatus("Disconnected")
  end

  socket.EventHandler = function(_, packet)
    if not connect_desired or type(packet) ~= "table" or type(packet.Data) ~= "string" then return end
    if packet.Address and tostring(packet.Address) ~= targetIp() then markInvalid("unexpected sender " .. tostring(packet.Address)); return end
    if packet.Port and tonumber(packet.Port) and tonumber(packet.Port) ~= ATEM_PORT then markInvalid("unexpected sender port " .. tostring(packet.Port)); return end
    local header, errorText = AtemProtocol.parseHeader(packet.Data)
    if not header then markInvalid(errorText); return end
    recordRx(packet.Data)
    seconds_since_receive = 0

    if AtemProtocol.flagSet(header.flags, AtemProtocol.FLAG_NEW_SESSION_ID) then
      session_id = header.sessionId
      established = true
      initial_sync_complete = false
      supported = false
      sendAck(header.remotePacketId)
      setStatus("Synchronizing")
      updateFeedback()
      return
    end

    if not established then markInvalid("packet outside active session"); return end
    -- ATEMs can advertise one session ID in the NewSessionId response and a
    -- different ID in the following synchronization packets. The reference
    -- client adopts the ID from every valid datagram received from the target.
    session_id = header.sessionId
    if AtemProtocol.flagSet(header.flags, AtemProtocol.FLAG_RETRANSMIT_REQUEST) then retransmitFrom(header.retransmitFromId % AtemProtocol.MAX_PACKET_ID) end
    if AtemProtocol.flagSet(header.flags, AtemProtocol.FLAG_ACK_REPLY) then handleAck(header.ackPacketId) end
    if AtemProtocol.flagSet(header.flags, AtemProtocol.FLAG_ACK_REQUEST) then
      sendAck(header.remotePacketId)
      if #header.payload > 0 then parseCommands(header.payload) end
    end
  end

  timer.EventHandler = function()
    if not connect_desired then timer:Stop(); return end
    seconds_since_receive = seconds_since_receive + 1
    for _, packet in ipairs(in_flight) do
      packet.age = packet.age + 1
      if packet.age >= 1 then
        if packet.retries >= 10 then setError("Command timeout: " .. tostring(packet.label)); connect(); return end
        packet.age = 0
        packet.retries = packet.retries + 1
        sendRaw(packet.packet, (packet.label or "Command") .. " retry")
      end
    end
    if not established and seconds_since_receive >= 3 then connect(); return end
    if established and seconds_since_receive >= 5 then setError("Connection timeout"); connect() end
  end

  local function isPressed(control)
    if control.Boolean ~= nil then return control.Boolean end
    if control.Value ~= nil then return control.Value > 0 end
    return true
  end

  local function controlNumber(name, fallback)
    local control = ctl(name)
    if control then
      if control.String ~= nil and trim(control.String) ~= "" and tonumber(trim(control.String)) ~= nil then return tonumber(trim(control.String)) end
      if control.Value ~= nil then return tonumber(control.Value) or fallback end
    end
    return fallback
  end

  local function bindMomentary(name, handler)
    local control = ctl(name)
    if control then control.EventHandler = function(c) if not suppress_events and isPressed(c) then handler() end end end
  end

  local function bindSelect(name, handler)
    local control = ctl(name)
    if control then control.EventHandler = function(c) if not suppress_events and isPressed(c) then handler() end end end
  end

  local function bindToggle(name, handler)
    local control = ctl(name)
    if control then control.EventHandler = function(c) if not suppress_events then handler(isPressed(c)) end end end
  end

  local function bindNumber(name, handler)
    local control = ctl(name)
    if control then control.EventHandler = function() if not suppress_events then handler(controlNumber(name, 0)) end end end
  end

  bindToggle("Connect", function(enabled) if enabled then connect() else disconnect() end end)
  local ipControl = ctl("IPAddress")
  if ipControl then
    if trim(ipControl.String) == "" then ipControl.String = DEFAULT_IP end
    ipControl.EventHandler = function() if not suppress_events and connect_desired then connect() end end
  end

  bindMomentary("Cut", sendCut)
  bindMomentary("Auto", sendAuto)
  bindMomentary("SetPreviewSource", function() sendPreview(AtemProtocol.clampInteger(controlNumber("PreviewSourceID", preview_source or 1), 0, 65535)) end)
  bindMomentary("SetProgramSource", function() sendProgram(AtemProtocol.clampInteger(controlNumber("ProgramSourceID", program_source or 1), 0, 65535)) end)
  local transitionStyles = { Mix = 0, Dip = 1, Wipe = 2, DVE = 3, Stinger = 4 }
  for name, style in pairs(transitionStyles) do
    local selectedStyle = style
    bindSelect("Transition" .. name, function() sendTransitionStyle(selectedStyle) end)
  end
  bindToggle("BackgroundNextTransition", function(enabled)
    sendTransitionSelection(AtemProtocol.setFlag(transition_selection or 0, 1, enabled))
  end)
  bindToggle("PreviewTransition", sendPreviewTransition)
  bindNumber("MixRate", sendMixRate)
  bindNumber("DipRate", sendDipRate)
  bindNumber("DipInput", function(value) sendDipInput(AtemProtocol.clampInteger(value, 0, 65535)) end)
  bindNumber("WipeRate", sendWipeRate)
  bindMomentary("FadeToBlack", sendFadeToBlack)
  bindNumber("FadeToBlackRate", function(seconds) sendFadeToBlackRateFrames(AtemProtocol.clampInteger(seconds * TRANSITION_FPS, 1, 250)) end)
  local ftbTimecode = ctl("FadeToBlackRateTimecode")
  if ftbTimecode then ftbTimecode.EventHandler = function(c)
    if suppress_events then return end
    local frames = parseTransitionRate(c.String)
    if frames then sendFadeToBlackRateFrames(frames) else setError("Invalid FTB rate. Use seconds:frames, for example 2:14"); updateFeedback() end
  end end

  for input = 1, ATEM_MAX_INPUTS do
    local inputIndex = input
    bindSelect("Preview" .. inputIndex, function() sendPreview(inputIndex) end)
    bindSelect("Program" .. inputIndex, function() sendProgram(inputIndex) end)
  end

  for aux = 1, ATEM_MAX_AUX do
    local auxIndex = aux
    bindMomentary("SetAux" .. auxIndex .. "Source", function()
      sendAuxSource(auxIndex, AtemProtocol.clampInteger(controlNumber("Aux" .. auxIndex .. "SourceID", aux_sources[auxIndex] or 1), 0, 65535))
    end)
    for input = 1, ATEM_MAX_INPUTS do
      local inputIndex = input
      bindSelect("Aux" .. auxIndex .. "Input" .. inputIndex, function() sendAuxSource(auxIndex, inputIndex) end)
    end
  end

  for index = 1, ATEM_MAX_USK do
    local keyerIndex = index
    bindToggle("USK" .. keyerIndex .. "OnAir", function(enabled) sendUskOnAir(keyerIndex, enabled) end)
    bindToggle("USK" .. keyerIndex .. "NextTransition", function(enabled)
      sendTransitionSelection(AtemProtocol.setFlag(transition_selection or 0, 2 ^ keyerIndex, enabled))
    end)
  end

  bindToggle("DSK1OnAir", sendDskOnAir)
  bindToggle("DSK1Tie", sendDskTie)
  bindMomentary("DSK1Auto", sendDskAuto)
  bindNumber("DSK1Rate", sendDskRate)
  bindMomentary("MacroStop", sendMacroStop)
  for index = 1, ATEM_MAX_MACROS do
    local macroIndex = index
    bindMomentary("Macro" .. macroIndex .. "Run", function() sendMacroRun(macroIndex) end)
  end

  suppress_events = true
  setText("IPAddress", trim(ctl("IPAddress") and ctl("IPAddress").String) ~= "" and ctl("IPAddress").String or DEFAULT_IP)
  setBool("Connect", false)
  suppress_events = false
  updateFeedback()
  setStatus("Ready")
  if AUTO_CONNECT then
    if targetIp() == "" then setStatus("ATEM IP required") else connect() end
  end
end
