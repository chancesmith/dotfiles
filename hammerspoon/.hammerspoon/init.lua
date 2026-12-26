-- Hammerspoon hotkeys
--   meh   (ctrl+alt+shift): quick URL links (light / transient)
--   hyper (ctrl+alt+shift+cmd): app launchers and system actions (heavier / global)
-- Matches common macOS meh/hyper conventions and keeps priority clear:
--   editor -> compiler -> tests -> manual tests -> runtime

local secrets = require("secrets")

local meh = {"shift", "alt", "ctrl"}
local hyper = {"shift", "alt", "ctrl", "cmd"}

-- Pre-downloaded via external script
local spoonInstall = hs.loadSpoon("SpoonInstall")

-- === HYPER: App launcher spoon ===
spoonInstall:andUse("AppLauncher", {
  config = {
    modifiers = hyper
  },
  hotkeys = {
    a = "Activity Monitor",
    b = "Brave Browser",
    c = "Claude", -- ai [c]hat
    e = "Zed", -- code [e]ditor
    v = "Visual Studio Code",
    g = "Github Desktop", -- git
    h = "Hyper",
    k = "ghostty",
    m = "Microsoft Outlook", -- [m]ail
    n = "Obsidian", -- notes
    p = "Postman",
    s = "Slack",
    t = "Microsoft Teams",
    x = "Xcode", -- [x]code
    z = "zoom.us"
  }
})

-- === HYPER: Open folders (system actions) ===
hs.hotkey.bind(hyper, "o", function ()
  hs.execute("open ~/Dropbox/Screenshots")
end)

hs.hotkey.bind(hyper, "d", function ()
  hs.execute("open ~/Downloads")
end)

local mehQuickLinks = {
  { key = "g", url = "https://github.com/notifications" },
  { key = "w", url = "https://outlook.office365.com/calendar/view/workweek" }, -- calendar (moved off meh+c)
  { key = "m", url = "https://mail.google.com/mail/u/0/" },
  { key = "p", url = "https://www.perplexity.ai/" },
  { key = "k", url = "https://grok.com/" },
  { key = "l", url = "https://claude.ai/" },
  { key = "u", url = "https://www.loom.com/settings/users"},
  { key = "f", url = "https://andy23512.com/alnitak/layout-viewer" }, -- CharaChorder layout viewer (find keys)
  { key = "r", url = "https://charachorder.io/config/layout/" } -- CharaChorder config (change layout)
}

-- Work links live in private_links.lua, which is not in git. It is optional.
if hs.fs.attributes(hs.configdir .. "/private_links.lua") then
  for _, link in ipairs(require("private_links")) do
    table.insert(mehQuickLinks, link)
  end
end

for _, link in ipairs(mehQuickLinks) do
  hs.hotkey.bind(meh, link.key, function ()
    hs.execute("open " .. link.url)
  end)
end

-- Secrets-backed Zoom links stay explicit
hs.hotkey.bind(meh, "1", function ()
  local secretURL = secrets.ZOOM_LIFEWAY_ONE

  if secretURL and secretURL ~= "" then
      hs.urlevent.openURL(secretURL)
  else
      hs.alert.show("No URL found in ZOOM_LIFEWAY_ONE")
  end
end)

hs.hotkey.bind(meh, "2", function ()
  local secretURL = secrets.ZOOM_LIFEWAY_ONE_READER

  if secretURL and secretURL ~= "" then
      hs.urlevent.openURL(secretURL)
  else
      hs.alert.show("No URL found in ZOOM_LIFEWAY_ONE_READER")
  end
end)

spoonInstall:andUse("ReloadConfiguration", {
  hotkeys = { reloadConfiguration = { hyper, "R" } },
  start = true
})

-- Copy on thumb‑button‑1 (Button 4) and Paste on thumb‑button‑2 (Button 5)
hs.eventtap.new({hs.eventtap.event.types.otherMouseDown}, function(event)
    local button = event:getProperty(hs.eventtap.event.properties.mouseEventButtonNumber)
    if button == 4 then
        hs.eventtap.keyStroke({"cmd"}, "c")
        return true  -- Delete the event
    elseif button == 5 then
        hs.eventtap.keyStroke({"cmd"}, "v")
        return true  -- Delete the event
    end
    return false  -- Pass through other mouse buttons
end):start()

-- Toggle Dictation in System Settings
local function toggleDictation()
  -- Open Dictation settings in System Settings
  hs.execute("open x-apple.systempreferences:com.apple.preference.keyboard?Dictation")
end

hs.hotkey.bind({"ctrl", "alt"}, "D", function()
  toggleDictation()
end)

hs.notify.new({title='Hammerspoon', informativeText='Everything is hawt 🔥'}):send()
