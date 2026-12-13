local function AtemPropValue(props, name, fallback)
  if props and props[name] and props[name].Value ~= nil then return props[name].Value end
  return fallback
end

local function AtemClampInteger(value, minimum, maximum)
  value = math.floor(tonumber(value) or minimum)
  if value < minimum then return minimum end
  if value > maximum then return maximum end
  return value
end

function GetColor(props)
  return ATEM_COLOR.Accent
end

function GetPrettyName(props)
  return ATEM_DEVICE_NAME .. " " .. PluginInfo.Version
end

function GetPages(props)
  local pages = {}
  for _, name in ipairs(ATEM_PAGE_NAMES) do table.insert(pages, { name = name }) end
  return pages
end

function GetProperties()
  return {
    { Name = "Default ATEM IP", Type = "string", Value = ATEM_DEFAULT_IP },
    { Name = "Default Local IP", Type = "string", Value = "" },
    { Name = "ATEM Port", Type = "integer", Min = 1, Max = 65535, Value = ATEM_DEFAULT_PORT },
    { Name = "Transition FPS", Type = "integer", Min = 1, Max = 60, Value = ATEM_DEFAULT_TRANSITION_FPS },
    { Name = "Auto Connect", Type = "boolean", Value = true },
    { Name = "Debug Level", Type = "enum", Choices = { "Off", "Status", "Tx/Rx Hex" }, Value = "Status" }
  }
end

local function AddControl(controls, definition)
  definition.Count = definition.Count or 1
  table.insert(controls, definition)
end

function GetControls(props)
  local controls = {}
  local fps = AtemClampInteger(AtemPropValue(props, "Transition FPS", ATEM_DEFAULT_TRANSITION_FPS), 1, 60)

  AddControl(controls, { Name = "IPAddress", ControlType = "Text", UserPin = true, PinStyle = "Both", DefaultValue = ATEM_DEFAULT_IP })
  AddControl(controls, { Name = "Connect", ControlType = "Button", ButtonType = "Toggle", UserPin = true, PinStyle = "Both" })
  AddControl(controls, { Name = "Connected", ControlType = "Indicator", IndicatorType = "Led", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "DeviceSupported", ControlType = "Indicator", IndicatorType = "Led", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "Status", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "ProductName", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "ApiVersion", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "Topology", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "SourceList", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "LastTX", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "LastRX", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "LastError", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "TxCount", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "RxCount", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "InvalidPacketCount", ControlType = "Text", UserPin = true, PinStyle = "Output" })

  AddControl(controls, { Name = "ProgramSource", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "ProgramSourceName", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "PreviewSource", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "PreviewSourceName", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "ProgramSourceID", ControlType = "Text", UserPin = true, PinStyle = "Both" })
  AddControl(controls, { Name = "PreviewSourceID", ControlType = "Text", UserPin = true, PinStyle = "Both" })
  AddControl(controls, { Name = "SetProgramSource", ControlType = "Button", ButtonType = "Momentary", UserPin = true, PinStyle = "Input" })
  AddControl(controls, { Name = "SetPreviewSource", ControlType = "Button", ButtonType = "Momentary", UserPin = true, PinStyle = "Input" })

  for index = 1, ATEM_MAX_INPUTS do
    AddControl(controls, { Name = "Input" .. index .. "Label", ControlType = "Text", UserPin = true, PinStyle = "Output" })
    AddControl(controls, { Name = "Preview" .. index, ControlType = "Button", ButtonType = "Toggle", UserPin = true, PinStyle = "Both" })
    AddControl(controls, { Name = "Program" .. index, ControlType = "Button", ButtonType = "Toggle", UserPin = true, PinStyle = "Both" })
  end

  AddControl(controls, { Name = "Cut", ControlType = "Button", ButtonType = "Momentary", UserPin = true, PinStyle = "Input" })
  AddControl(controls, { Name = "Auto", ControlType = "Button", ButtonType = "Momentary", UserPin = true, PinStyle = "Input" })
  AddControl(controls, { Name = "TransitionStyle", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "TransitionStatus", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  for _, style in ipairs({ "Mix", "Dip", "Wipe", "DVE", "Stinger" }) do
    AddControl(controls, { Name = "Transition" .. style, ControlType = "Button", ButtonType = "Toggle", UserPin = true, PinStyle = "Both" })
  end
  AddControl(controls, { Name = "BackgroundNextTransition", ControlType = "Button", ButtonType = "Toggle", UserPin = true, PinStyle = "Both" })
  AddControl(controls, { Name = "PreviewTransition", ControlType = "Button", ButtonType = "Toggle", UserPin = true, PinStyle = "Both" })
  AddControl(controls, { Name = "MixRate", ControlType = "Knob", ControlUnit = "Integer", Min = 1, Max = 250, UserPin = true, PinStyle = "Both" })
  AddControl(controls, { Name = "DipRate", ControlType = "Knob", ControlUnit = "Integer", Min = 1, Max = 250, UserPin = true, PinStyle = "Both" })
  AddControl(controls, { Name = "DipInput", ControlType = "Text", UserPin = true, PinStyle = "Both" })
  AddControl(controls, { Name = "WipeRate", ControlType = "Knob", ControlUnit = "Integer", Min = 1, Max = 250, UserPin = true, PinStyle = "Both" })
  AddControl(controls, { Name = "FadeToBlack", ControlType = "Button", ButtonType = "Momentary", UserPin = true, PinStyle = "Input" })
  AddControl(controls, { Name = "FadeToBlackRate", ControlType = "Knob", ControlUnit = "Float", Min = 1 / fps, Max = 250 / fps, UserPin = true, PinStyle = "Both" })
  AddControl(controls, { Name = "FadeToBlackRateTimecode", ControlType = "Text", UserPin = false })
  AddControl(controls, { Name = "FadeToBlackStatus", ControlType = "Text", UserPin = true, PinStyle = "Output" })

  for aux = 1, ATEM_MAX_AUX do
    AddControl(controls, { Name = "Aux" .. aux .. "Label", ControlType = "Text", UserPin = true, PinStyle = "Output" })
    AddControl(controls, { Name = "Aux" .. aux .. "Source", ControlType = "Text", UserPin = true, PinStyle = "Output" })
    AddControl(controls, { Name = "Aux" .. aux .. "SourceName", ControlType = "Text", UserPin = true, PinStyle = "Output" })
    AddControl(controls, { Name = "Aux" .. aux .. "SourceID", ControlType = "Text", UserPin = true, PinStyle = "Both" })
    AddControl(controls, { Name = "SetAux" .. aux .. "Source", ControlType = "Button", ButtonType = "Momentary", UserPin = true, PinStyle = "Input" })
    for input = 1, ATEM_MAX_INPUTS do
      AddControl(controls, { Name = "Aux" .. aux .. "Input" .. input, ControlType = "Button", ButtonType = "Toggle", UserPin = true, PinStyle = "Both" })
    end
  end

  for index = 1, ATEM_MAX_USK do
    AddControl(controls, { Name = "USK" .. index .. "OnAir", ControlType = "Button", ButtonType = "Toggle", UserPin = true, PinStyle = "Both" })
    AddControl(controls, { Name = "USK" .. index .. "NextTransition", ControlType = "Button", ButtonType = "Toggle", UserPin = true, PinStyle = "Both" })
    AddControl(controls, { Name = "USK" .. index .. "Status", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  end

  AddControl(controls, { Name = "DSK1OnAir", ControlType = "Button", ButtonType = "Toggle", UserPin = true, PinStyle = "Both" })
  AddControl(controls, { Name = "DSK1Tie", ControlType = "Button", ButtonType = "Toggle", UserPin = true, PinStyle = "Both" })
  AddControl(controls, { Name = "DSK1Auto", ControlType = "Button", ButtonType = "Momentary", UserPin = true, PinStyle = "Input" })
  AddControl(controls, { Name = "DSK1Rate", ControlType = "Knob", ControlUnit = "Integer", Min = 1, Max = 250, UserPin = true, PinStyle = "Both" })
  AddControl(controls, { Name = "DSK1Status", ControlType = "Text", UserPin = true, PinStyle = "Output" })

  AddControl(controls, { Name = "MacroStatus", ControlType = "Text", UserPin = true, PinStyle = "Output" })
  AddControl(controls, { Name = "MacroStop", ControlType = "Button", ButtonType = "Momentary", UserPin = true, PinStyle = "Input" })
  for index = 1, ATEM_MAX_MACROS do
    AddControl(controls, { Name = "Macro" .. index .. "Label", ControlType = "Text", UserPin = true, PinStyle = "Output" })
    AddControl(controls, { Name = "Macro" .. index .. "Run", ControlType = "Button", ButtonType = "Momentary", UserPin = true, PinStyle = "Input" })
  end

  return controls
end

function GetControlLayout(props)
  local layout, graphics = {}, {}
  local width, height = 1120, 700
  local pageIndex = AtemClampInteger(AtemPropValue(props, "page_index", 1), 1, #ATEM_PAGE_NAMES)
  local pageName = ATEM_PAGE_NAMES[pageIndex]
  local fps = AtemClampInteger(AtemPropValue(props, "Transition FPS", ATEM_DEFAULT_TRANSITION_FPS), 1, 60)

  local function rect(x, y, w, h, fill, stroke, radius)
    table.insert(graphics, { Type = "Label", Text = "", Position = { x, y }, Size = { w, h }, Fill = fill, StrokeColor = stroke or fill, StrokeWidth = stroke and 1 or 0, CornerRadius = radius or 0 })
  end
  local function label(text, x, y, w, h, size, color, align)
    table.insert(graphics, { Type = "Label", Text = text, Position = { x, y }, Size = { w, h }, Color = color or ATEM_COLOR.MutedText, Fill = { 0, 0, 0, 0 }, FontSize = size or 9, HTextAlign = align or "Left", VTextAlign = "Center" })
  end
  local function gbox(text, x, y, w, h)
    rect(x, y, w, h, ATEM_COLOR.Panel, ATEM_COLOR.Stroke, 4)
    label(text, x + 12, y + 5, w - 24, 18, 9, ATEM_COLOR.Text, "Left")
    rect(x + 12, y + 28, w - 24, 1, ATEM_COLOR.Stroke, ATEM_COLOR.Stroke, 0)
  end
  local function textControl(name, pretty, x, y, w, h, readonly, align)
    layout[name] = { PrettyName = pretty, Style = "Text", Position = { x, y }, Size = { w, h }, Fill = ATEM_COLOR.Field, Color = ATEM_COLOR.Field, TextColor = ATEM_COLOR.FieldText, StrokeColor = ATEM_COLOR.Stroke, StrokeWidth = 1, CornerRadius = 1, IsReadOnly = readonly == true, FontSize = 8, HTextAlign = align or "Center", VTextAlign = "Center" }
  end
  local function button(name, pretty, legend, x, y, w, h, color, style)
    layout[name] = { PrettyName = pretty, Style = "Button", ButtonStyle = style or "Momentary", Legend = legend, Position = { x, y }, Size = { w, h }, Color = color or ATEM_COLOR.Accent, OffColor = ATEM_COLOR.ButtonOff, UnlinkOffColor = true, StrokeWidth = 0, CornerRadius = 2, ButtonVisualStyle = "Flat", TextColor = ATEM_COLOR.Text, FontSize = 8, IsBold = true }
  end
  local function knob(name, pretty, x, y, size, color, unit, minimum, maximum)
    layout[name] = { PrettyName = pretty, Style = "Knob", ControlUnit = unit or "Integer", Min = minimum, Max = maximum, Position = { x, y }, Size = { size, size }, Color = color or ATEM_COLOR.Accent, TextColor = ATEM_COLOR.Text, FontSize = 8, ShowTextbox = true }
  end
  local function fader(name, pretty, x, y, w, h, color, minimum, maximum)
    layout[name] = { PrettyName = pretty, Style = "Fader", ControlUnit = "Float", Min = minimum, Max = maximum, Position = { x, y }, Size = { w, h }, Color = color, TextColor = ATEM_COLOR.Text, FontSize = 8, FaderStyle = "Round", ShowTextbox = false }
  end
  local function led(name, pretty, x, y, size, color)
    layout[name] = { PrettyName = pretty, Style = "LED", Position = { x, y }, Size = { size, size }, Color = color or ATEM_COLOR.Green, OffColor = ATEM_COLOR.Red, UnlinkOffColor = true, CornerRadius = size / 2 }
  end

  local function header()
    rect(0, 0, width, height, ATEM_COLOR.Background, ATEM_COLOR.Background, 0)
    rect(0, 0, width, 92, ATEM_COLOR.Header, ATEM_COLOR.Header, 0)
    rect(0, 90, width, 2, ATEM_COLOR.Stroke, ATEM_COLOR.Stroke, 0)
    label("ATEM 1 M/E Constellation 4K", 20, 16, 360, 28, 17, ATEM_COLOR.Text, "Left")
    label("Control Suite " .. PluginInfo.Version, 20, 49, 210, 18, 9, ATEM_COLOR.MutedText, "Left")
    label(pageName, 412, 39, 160, 24, 12, ATEM_COLOR.Accent, "Center")
    label("ATEM IP", 590, 28, 52, 18, 8, ATEM_COLOR.MutedText, "Right")
    textControl("IPAddress", "Connection~ATEM IP", 650, 26, 118, 22, false)
    button("Connect", "Connection~Connect", "CONNECT", 778, 26, 76, 22, ATEM_COLOR.Accent, "Toggle")
    led("Connected", "Connection~Connected", 866, 29, 16, ATEM_COLOR.Green)
    textControl("Status", "Connection~Status", 894, 26, 206, 22, true, "Left")
    if pageName ~= "Setup" then
      label("PGM", 840, 61, 34, 18, 8, ATEM_COLOR.Red, "Right")
      textControl("ProgramSource", "Feedback~Program Source", 880, 60, 46, 18, true)
      textControl("ProgramSourceName", "Feedback~Program Source Name", 930, 60, 78, 18, true)
      label("PVW", 1010, 61, 34, 18, 8, ATEM_COLOR.Green, "Right")
      textControl("PreviewSource", "Feedback~Preview Source", 1050, 60, 50, 18, true)
    end
  end

  local function drawSwitcher()
    gbox("Sources", 16, 106, 1088, 180)
    for index = 1, ATEM_MAX_INPUTS do
      local x = 34 + ((index - 1) * 105)
      textControl("Input" .. index .. "Label", "Inputs~Input " .. index .. " Label", x, 136, 94, 20, true)
      button("Preview" .. index, "Preview~Input " .. index, "PVW " .. index, x, 162, 94, 32, ATEM_COLOR.Green, "Toggle")
      button("Program" .. index, "Program~Input " .. index, "PGM " .. index, x, 202, 94, 32, ATEM_COLOR.Red, "Toggle")
    end
    label("PVW Source ID", 34, 250, 82, 18, 8, ATEM_COLOR.MutedText, "Left")
    textControl("PreviewSourceID", "Preview~Source ID", 120, 248, 56, 20, false)
    button("SetPreviewSource", "Preview~Set Source ID", "SET", 182, 248, 42, 20, ATEM_COLOR.Green)
    label("PGM Source ID", 250, 250, 82, 18, 8, ATEM_COLOR.MutedText, "Left")
    textControl("ProgramSourceID", "Program~Source ID", 336, 248, 56, 20, false)
    button("SetProgramSource", "Program~Set Source ID", "SET", 398, 248, 42, 20, ATEM_COLOR.Red)

    gbox("Transition", 16, 306, 310, 220)
    button("PreviewTransition", "Transition~Preview", "PREV TRANS", 38, 338, 88, 34, ATEM_COLOR.Yellow, "Toggle")
    button("Cut", "Transition~Cut", "CUT", 142, 338, 62, 34, ATEM_COLOR.White)
    button("Auto", "Transition~Auto", "AUTO", 220, 338, 62, 34, ATEM_COLOR.Accent)
    textControl("TransitionStatus", "Transition~Status", 38, 388, 244, 22, true)
    textControl("TransitionStyle", "Transition~Style Feedback", 38, 418, 244, 22, true)
    button("BackgroundNextTransition", "Transition~Background", "BKGD NEXT", 38, 458, 114, 30, ATEM_COLOR.Blue, "Toggle")

    gbox("Style", 342, 306, 400, 220)
    local styles = { { "Mix", ATEM_COLOR.Yellow }, { "Dip", ATEM_COLOR.White }, { "Wipe", ATEM_COLOR.White }, { "DVE", ATEM_COLOR.Blue }, { "Stinger", ATEM_COLOR.Accent } }
    for index, item in ipairs(styles) do
      local col = (index - 1) % 3
      local row = math.floor((index - 1) / 3)
      button("Transition" .. item[1], "Transition~" .. item[1], string.upper(item[1]), 366 + (col * 116), 340 + (row * 50), 102, 34, item[2], "Toggle")
    end

    gbox("Rates", 758, 306, 346, 220)
    label("Mix", 782, 344, 54, 18, 8, ATEM_COLOR.MutedText, "Center")
    label("Dip", 868, 344, 54, 18, 8, ATEM_COLOR.MutedText, "Center")
    label("Wipe", 954, 344, 54, 18, 8, ATEM_COLOR.MutedText, "Center")
    knob("MixRate", "Transition~Mix Rate", 784, 366, 50, ATEM_COLOR.Yellow, "Integer", 1, 250)
    knob("DipRate", "Transition~Dip Rate", 870, 366, 50, ATEM_COLOR.White, "Integer", 1, 250)
    knob("WipeRate", "Transition~Wipe Rate", 956, 366, 50, ATEM_COLOR.White, "Integer", 1, 250)
    label("Dip source", 788, 454, 72, 18, 8, ATEM_COLOR.MutedText, "Left")
    textControl("DipInput", "Transition~Dip Input", 866, 452, 60, 22, false)

    gbox("Fade To Black", 16, 546, 1088, 120)
    button("FadeToBlack", "Transition~Fade To Black", "FADE TO BLACK", 38, 582, 140, 38, ATEM_COLOR.Red)
    textControl("FadeToBlackStatus", "Transition~Fade To Black Status", 194, 582, 100, 38, true)
    label("Rate", 330, 574, 70, 18, 8, ATEM_COLOR.MutedText, "Center")
    textControl("FadeToBlackRateTimecode", "Transition~FTB Rate Timecode", 330, 596, 70, 24, false)
    fader("FadeToBlackRate", "Transition~FTB Rate", 420, 580, 350, 42, ATEM_COLOR.Red, 1 / fps, 250 / fps)
  end

  local function drawAux()
    for aux = 1, ATEM_MAX_AUX do
      local y = 106 + ((aux - 1) * 93)
      gbox("AUX " .. aux, 16, y, 1088, 84)
      textControl("Aux" .. aux .. "Label", "AUX " .. aux .. "~Output Label", 38, y + 34, 88, 20, true)
      textControl("Aux" .. aux .. "Source", "AUX " .. aux .. "~Source", 132, y + 34, 44, 20, true)
      textControl("Aux" .. aux .. "SourceName", "AUX " .. aux .. "~Source Name", 182, y + 34, 90, 20, true)
      textControl("Aux" .. aux .. "SourceID", "AUX " .. aux .. "~Source ID", 278, y + 34, 48, 20, false)
      button("SetAux" .. aux .. "Source", "AUX " .. aux .. "~Set Source", "SET", 332, y + 34, 38, 20, ATEM_COLOR.Blue)
      for input = 1, ATEM_MAX_INPUTS do
        button("Aux" .. aux .. "Input" .. input, "AUX " .. aux .. "~Input " .. input, tostring(input), 386 + ((input - 1) * 69), y + 30, 60, 28, ATEM_COLOR.Blue, "Toggle")
      end
    end
  end

  local function drawKeyers()
    label("Next Transition", 20, 104, 120, 20, 9, ATEM_COLOR.MutedText, "Left")
    button("BackgroundNextTransition", "Transition~Background", "BACKGROUND", 146, 104, 110, 24, ATEM_COLOR.Blue, "Toggle")
    for index = 1, ATEM_MAX_USK do
      local col = (index - 1) % 2
      local row = math.floor((index - 1) / 2)
      local x = 16 + (col * 548)
      local y = 142 + (row * 194)
      gbox("Upstream Keyer " .. index, x, y, 532, 172)
      button("USK" .. index .. "OnAir", "USK " .. index .. "~On Air", "ON AIR", x + 28, y + 48, 120, 42, ATEM_COLOR.Red, "Toggle")
      button("USK" .. index .. "NextTransition", "USK " .. index .. "~Next Transition", "NEXT TRANS", x + 168, y + 48, 120, 42, ATEM_COLOR.Blue, "Toggle")
      textControl("USK" .. index .. "Status", "USK " .. index .. "~Status", x + 308, y + 48, 190, 42, true)
      label("Fill/cut, key type, chroma and DVE parameters remain configured in ATEM Software Control.", x + 28, y + 112, 470, 22, 8, ATEM_COLOR.MutedText, "Left")
    end
    gbox("Downstream Keyer 1", 16, 548, 1080, 118)
    button("DSK1OnAir", "DSK 1~On Air", "ON AIR", 42, 584, 104, 36, ATEM_COLOR.Red, "Toggle")
    button("DSK1Tie", "DSK 1~Tie", "TIE", 164, 584, 80, 36, ATEM_COLOR.White, "Toggle")
    button("DSK1Auto", "DSK 1~Auto", "AUTO", 262, 584, 80, 36, ATEM_COLOR.Accent)
    knob("DSK1Rate", "DSK 1~Rate", 370, 574, 54, ATEM_COLOR.Accent, "Integer", 1, 250)
    textControl("DSK1Status", "DSK 1~Status", 450, 584, 220, 36, true)
  end

  local function drawMacros()
    gbox("Macro Control", 16, 106, 1088, 82)
    textControl("MacroStatus", "Macros~Status", 40, 138, 850, 24, true, "Left")
    button("MacroStop", "Macros~Stop", "STOP", 920, 138, 150, 24, ATEM_COLOR.Red)
    for index = 1, ATEM_MAX_MACROS do
      local col = (index - 1) % 5
      local row = math.floor((index - 1) / 5)
      local x = 16 + (col * 218)
      local y = 214 + (row * 210)
      gbox("Macro " .. index, x, y, 202, 184)
      textControl("Macro" .. index .. "Label", "Macros~Label " .. index, x + 20, y + 44, 162, 52, true)
      button("Macro" .. index .. "Run", "Macros~Run " .. index, "RUN " .. index, x + 20, y + 112, 162, 44, ATEM_COLOR.Accent)
    end
  end

  local function drawSetup()
    gbox("Connection", 16, 106, 532, 190)
    label("ATEM IP", 40, 142, 70, 20, 9, ATEM_COLOR.MutedText, "Right")
    textControl("IPAddress", "Connection~ATEM IP", 120, 140, 150, 24, false)
    button("Connect", "Connection~Connect", "CONNECT", 286, 140, 92, 24, ATEM_COLOR.Accent, "Toggle")
    led("Connected", "Connection~Connected", 394, 143, 18, ATEM_COLOR.Green)
    textControl("Status", "Connection~Status", 426, 140, 98, 24, true)
    label("Supported", 40, 184, 70, 20, 9, ATEM_COLOR.MutedText, "Right")
    led("DeviceSupported", "Connection~Supported Device", 120, 185, 18, ATEM_COLOR.Green)
    label("Program", 168, 184, 60, 20, 9, ATEM_COLOR.Red, "Right")
    textControl("ProgramSource", "Feedback~Program Source", 236, 182, 48, 22, true)
    textControl("ProgramSourceName", "Feedback~Program Source Name", 290, 182, 96, 22, true)
    label("Preview", 168, 218, 60, 20, 9, ATEM_COLOR.Green, "Right")
    textControl("PreviewSource", "Feedback~Preview Source", 236, 216, 48, 22, true)
    textControl("PreviewSourceName", "Feedback~Preview Source Name", 290, 216, 96, 22, true)

    gbox("Detected Device", 564, 106, 540, 190)
    label("Product", 588, 140, 70, 20, 9, ATEM_COLOR.MutedText, "Left")
    textControl("ProductName", "Device~Product", 670, 138, 406, 24, true, "Left")
    label("API", 588, 176, 70, 20, 9, ATEM_COLOR.MutedText, "Left")
    textControl("ApiVersion", "Device~API Version", 670, 174, 146, 24, true)
    label("Topology", 588, 212, 70, 20, 9, ATEM_COLOR.MutedText, "Left")
    textControl("Topology", "Device~Topology", 670, 210, 406, 36, true, "Left")
    label(ATEM_DEVELOPER_CREDIT, 588, 252, 488, 18, 8, ATEM_COLOR.Text, "Left")
    label(ATEM_SUPPORT_CREDIT, 588, 272, 488, 18, 8, ATEM_COLOR.MutedText, "Left")

    gbox("Diagnostics", 16, 316, 1088, 170)
    label("Last TX", 40, 350, 70, 20, 8, ATEM_COLOR.MutedText, "Right")
    textControl("LastTX", "Diagnostics~Last TX", 120, 348, 950, 24, true, "Left")
    label("Last RX", 40, 382, 70, 20, 8, ATEM_COLOR.MutedText, "Right")
    textControl("LastRX", "Diagnostics~Last RX", 120, 380, 950, 24, true, "Left")
    label("Last Error", 40, 414, 70, 20, 8, ATEM_COLOR.MutedText, "Right")
    textControl("LastError", "Diagnostics~Last Error", 120, 412, 620, 24, true, "Left")
    label("TX", 762, 414, 28, 20, 8, ATEM_COLOR.MutedText, "Right")
    textControl("TxCount", "Diagnostics~TX Count", 796, 412, 64, 24, true)
    label("RX", 870, 414, 28, 20, 8, ATEM_COLOR.MutedText, "Right")
    textControl("RxCount", "Diagnostics~RX Count", 904, 412, 64, 24, true)
    label("Invalid", 974, 414, 42, 20, 8, ATEM_COLOR.MutedText, "Right")
    textControl("InvalidPacketCount", "Diagnostics~Invalid Packets", 1022, 412, 48, 24, true)

    gbox("Discovered Sources", 16, 506, 1088, 160)
    textControl("SourceList", "Device~Source List", 40, 540, 1040, 98, true, "Left")
  end

  header()
  if pageName == "Switcher" then drawSwitcher()
  elseif pageName == "Aux" then drawAux()
  elseif pageName == "Keyers" then drawKeyers()
  elseif pageName == "Macros" then drawMacros()
  else drawSetup() end

  label("Developed by Aron Scolaro  ·  GPLv3", 18, height - 26, 510, 20, 10, ATEM_COLOR.MutedText, "Left")
  label("Co-developer: Jota Soares", 590, height - 26, 510, 20, 10, ATEM_COLOR.MutedText, "Right")
  return layout, graphics
end
