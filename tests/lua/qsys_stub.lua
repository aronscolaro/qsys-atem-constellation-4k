local Stub = { now = 0, timers = {}, sockets = {} }

local function removeTimer(timer)
  for index = #Stub.timers, 1, -1 do if Stub.timers[index] == timer then table.remove(Stub.timers, index) end end
end

Timer = {}
function Timer.New()
  local timer = { EventHandler = nil, running = false, period = 0 }
  function timer:Start(seconds) self.running = true; self.period = tonumber(seconds) or 0; removeTimer(self); table.insert(Stub.timers, self) end
  function timer:Stop() self.running = false; removeTimer(self) end
  function timer:Fire() if self.running and type(self.EventHandler) == "function" then self.EventHandler(self) end end
  return timer
end

local function newControl(name)
  local control = { Name = name, String = "", Value = 0, Boolean = false, Choices = {}, EventHandler = nil }
  function control:Trigger(value)
    if type(value) == "string" then self.String = value
    elseif type(value) == "boolean" then self.Boolean = value; self.Value = value and 1 or 0
    elseif value ~= nil then self.Value = value; self.Boolean = value ~= 0 end
    if type(self.EventHandler) == "function" then self.EventHandler(self) end
  end
  return control
end

function Stub.InstallControls(definitions)
  Controls = {}
  for _, definition in ipairs(definitions or {}) do
    local control = newControl(definition.Name)
    if definition.DefaultValue ~= nil then
      if type(definition.DefaultValue) == "string" then control.String = definition.DefaultValue
      elseif type(definition.DefaultValue) == "boolean" then control.Boolean = definition.DefaultValue; control.Value = definition.DefaultValue and 1 or 0
      else control.Value = definition.DefaultValue end
    end
    Controls[definition.Name] = control
  end
  return Controls
end

UdpSocket = {}
function UdpSocket.New()
  local socket = { EventHandler = nil, openCalls = {}, sends = {}, closeCalls = 0 }
  function socket:Open(ip, port) table.insert(self.openCalls, { ip = ip, port = port }) end
  function socket:Close() self.closeCalls = self.closeCalls + 1 end
  function socket:Send(address, port, data) table.insert(self.sends, { address = address, port = port, data = data }) end
  function socket:Emit(data, address, port)
    if type(self.EventHandler) == "function" then self.EventHandler(self, { Data = data, Address = address, Port = port }) end
  end
  table.insert(Stub.sockets, socket)
  return socket
end

function Stub.LastSocket() return Stub.sockets[#Stub.sockets] end
function Stub.Reset() Stub.now, Stub.timers, Stub.sockets = 0, {}, {}; Controls, Properties = nil, nil end

System = { IsEmulating = true }
Reflect = { Types = { Control = 1 } }

return Stub

