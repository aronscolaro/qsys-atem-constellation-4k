-- Developed by Aron Scolaro
-- SPDX-License-Identifier: GPL-3.0-only
-- Blackmagic Design ATEM 1 M/E Constellation 4K Control Suite for Q-SYS.

ATEM_DEVICE_NAME = "ATEM 1 M/E Constellation 4K Control Suite"
ATEM_DEVICE_MODEL = "ATEM 1 M/E Constellation 4K"
ATEM_EXPECTED_PRODUCT = "ATEM 1 M/E Constellation 4K"
ATEM_MAX_INPUTS = 10
ATEM_MAX_AUX = 6
ATEM_MAX_USK = 4
ATEM_MAX_DSK = 1
ATEM_MAX_MACROS = 10
ATEM_PAGE_NAMES = { "Switcher", "Aux", "Keyers", "Macros", "Setup" }
ATEM_DEFAULT_IP = ""
ATEM_DEFAULT_PORT = 9910
ATEM_DEFAULT_ME = 0
ATEM_DEFAULT_TRANSITION_FPS = 30
ATEM_DEVELOPER_CREDIT = "Developed by Aron Scolaro and Jota Soares"
ATEM_SUPPORT_CREDIT = "Support: Nova_XD Technology Experience and AVXP Experience"

ATEM_COLOR = {
  Accent = { 242, 89, 0, 255 },
  Yellow = { 246, 202, 36, 255 },
  Background = { 16, 17, 18, 255 },
  Header = { 9, 10, 11, 255 },
  Panel = { 35, 36, 37, 255 },
  Field = { 0, 0, 0, 255 },
  FieldText = { 255, 255, 255, 255 },
  Text = { 238, 239, 241, 255 },
  MutedText = { 150, 153, 158, 255 },
  White = { 245, 246, 247, 255 },
  Green = { 0, 220, 90, 255 },
  Red = { 235, 38, 45, 255 },
  Blue = { 52, 137, 235, 255 },
  Grey = { 82, 85, 89, 255 },
  DarkGrey = { 22, 23, 24, 255 },
  Stroke = { 62, 64, 68, 255 },
  ButtonOff = { 24, 25, 27, 255 }
}

PluginInfo = {
  Name = "Video~Blackmagic Design~ATEM 1 M/E Constellation 4K Control Suite",
  Version = "1.0.4",
  BuildVersion = "1.0.4.0",
  Id = "4f3cfa56-3c0a-4f3e-9b83-88f6a8e620f4",
  Author = "Aron Scolaro, Jota Soares",
  Description = "Direct UDP control for the Blackmagic Design ATEM 1 M/E Constellation 4K: switcher, six AUX outputs, keyers and macros.",
  Manufacturer = "Blackmagic Design",
  Model = ATEM_DEVICE_MODEL,
  Type = Reflect and Reflect.Types.Control or 0,
  ExcludeLicense = true
}
