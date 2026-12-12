local Test = dofile("tests/lua/_testlib.lua")
Reflect = { Types = { Control = 1 } }
dofile("src/info.lua")
dofile("src/design.lua")

local pages = GetPages({})
Test.eq(#pages, 5, "page count")
for index, name in ipairs({ "Switcher", "Aux", "Keyers", "Macros", "Setup" }) do Test.eq(pages[index].name, name, "page " .. index) end

local properties = GetProperties()
local propertyByName = {}
for _, property in ipairs(properties) do propertyByName[property.Name] = property end
Test.eq(propertyByName["Default ATEM IP"].Value, "", "default ATEM IP")
Test.eq(propertyByName["ATEM Port"].Value, 9910, "ATEM port")
Test.eq(propertyByName["Debug Level"].Value, "Status", "debug default")

local controls = GetControls({})
local byName = {}
for _, control in ipairs(controls) do
  Test.falsy(byName[control.Name], "duplicate control " .. control.Name)
  byName[control.Name] = control
end
for _, name in ipairs({
  "IPAddress", "Connect", "Connected", "Program10", "Preview10", "TransitionStinger",
  "Aux1Input1", "Aux6Input10", "USK4OnAir", "USK4NextTransition", "DSK1Auto",
  "Macro10Run", "ProductName", "SourceList", "InvalidPacketCount"
}) do Test.truthy(byName[name], "required control " .. name) end
Test.eq(byName.Connect.PinStyle, "Both", "Connect pin style")
Test.eq(byName.Connected.PinStyle, "Output", "Connected pin style")

for pageIndex = 1, #pages do
  local layout = GetControlLayout({ page_index = { Value = pageIndex } })
  for name, item in pairs(layout) do
    local x, y = item.Position[1], item.Position[2]
    local width, height = item.Size[1], item.Size[2]
    Test.truthy(x >= 0 and y >= 0, name .. " starts inside page")
    Test.truthy(x + width <= 1120 and y + height <= 700, name .. " fits page")
  end
end

Test.finish("Q-SYS design contract")

