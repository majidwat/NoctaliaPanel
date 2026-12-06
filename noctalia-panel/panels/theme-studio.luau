local defaults = {
  panel = "#171A22E8",
  card = "#242936D9",
  text = "#F2F4F8FF",
  muted = "#AAB2C2FF",
  accent = "#8AB4F8FF",
  border = "#65718A66",
  panelRadius = 22,
  cardRadius = 16,
  padding = 14,
  gap = 10,
  fontSize = 12,
  titleSize = 17,
  iconSize = 18,
  order = { "connectivity", "focus", "status", "brightness", "sound", "media" },
}
local theme = {}
local profileName = "My Theme"
local selectedTab = "colors"
local dataDir = nil
local dataPath = nil
local profiles = {}

local function copyDefaults()
  local result = {}
  for key, value in pairs(defaults) do
    if type(value) == "table" then
      local nested = {}
      for i, item in ipairs(value) do nested[i] = item end
      result[key] = nested
    else
      result[key] = value
    end
  end
  return result
end

local function loadData()
  dataDir = noctalia.pluginDataDir()
  dataPath = dataDir and (dataDir .. "/theme-studio.json") or nil
  theme = copyDefaults()
  profiles = {}
  if not dataPath then return end
  local raw = noctalia.readFile(dataPath)
  if not raw then return end
  local ok, decoded = pcall(noctalia.json.decode, raw)
  if not ok or type(decoded) ~= "table" then return end
  if type(decoded.theme) == "table" then
    for key, value in pairs(decoded.theme) do theme[key] = value end
  end
  if type(decoded.profiles) == "table" then profiles = decoded.profiles end
end

local function persist()
  if not dataPath then return false end
  local payload = { theme = theme, profiles = profiles }
  local ok, err = noctalia.writeFile(dataPath, noctalia.json.encode(payload))
  if not ok then
    noctalia.notifyError("Theme Studio", tostring(err or "Could not save theme"))
    return false
  end
  noctalia.state.set("theme", theme)
  noctalia.notify("Theme Studio", "Theme saved")
  return true
end

local function preview()
  noctalia.state.set("theme", theme)
  render()
end

local function section(title, subtitle, children)
  return ui.column({
    gap = 10,
    padding = 14,
    fill = theme.card,
    border = theme.border,
    borderWidth = 1,
    radius = theme.cardRadius,
  }, {
    ui.column({ gap = 2 }, {
      ui.label({ text = title, fontSize = theme.titleSize, fontWeight = "bold", color = theme.text }),
      ui.label({ text = subtitle, fontSize = 10, color = theme.muted }),
    }),
    table.unpack(children),
  })
end

local function colorControl(title, key)
  return ui.column({ gap = 6 }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = title, fontSize = theme.fontSize, color = theme.text }),
      ui.box({ width = 30, height = 20, radius = 6, fill = theme[key], border = theme.border, borderWidth = 1 }),
    }),
    ui.colorPicker({
      key = "color-" .. key,
      value = theme[key],
      alpha = true,
      inputs = "full",
      width = 300,
      swatches = { "#171A22E8", "#242936D9", "#F2F4F8FF", "#AAB2C2FF", "#8AB4F8FF", "#E879F9FF", "#34D399FF", "#F59E0BFF" },
      onChange = function(value)
        theme[key] = value
        preview()
      end,
      onChangeEnd = function(value)
        theme[key] = value
        persist()
      end,
    }),
  })
end

local function sliderControl(title, key, min, max, suffix)
  return ui.row({ key = "slider-" .. key, gap = 10, align = "center", paddingV = 3 }, {
    ui.label({ text = title, fontSize = theme.fontSize, color = theme.text, width = 158 }),
    ui.slider({
      min = min,
      max = max,
      step = 1,
      value = theme[key],
      controlSize = "sm",
      flexGrow = 1,
      onChange = function(value)
        theme[key] = tonumber(value) or theme[key]
        preview()
      end,
      onDragEnd = function(value)
        theme[key] = tonumber(value) or theme[key]
        persist()
      end,
    }),
    ui.label({ text = tostring(theme[key]) .. (suffix or ""), fontSize = 10, color = theme.muted, width = 48, textAlign = "end" }),
  })
end

local previewPanelIds = {
  "majidwat/noctalia-panel:control-center",
  "majidwat/noctalia-panel:connection-settings",
  "majidwat/noctalia-panel:calendar",
}

function openPreviewPanels()
  local index = 1
  local function openNext()
    local panelId = previewPanelIds[index]
    if not panelId then return end
    noctalia.runAsync({ "noctalia", "msg", "panel-open", panelId }, function(result)
      if result.exitCode ~= 0 then
        noctalia.notifyError("Theme Studio preview", result.stderr or ("Could not open " .. panelId))
        return
      end
      index = index + 1
      openNext()
    end)
  end
  openNext()
end

local function orderLabel(id)
  local labels = {
    connectivity = "Connectivity",
    focus = "Focus and notifications",
    status = "Battery and power",
    brightness = "Brightness",
    sound = "Sound",
    media = "Media player",
  }
  return labels[id] or id
end

local function orderEditor()
  local rows = {}
  for index, id in ipairs(theme.order) do
    local itemIndex = index
    table.insert(rows, ui.dropZone({
      key = "order-gap-" .. tostring(index),
      accepts = { "theme-section" },
      value = "before:" .. id,
      onDrop = "onReorder",
      height = 4,
      expandOnDrag = true,
      hitSlop = 18,
    }))
    table.insert(rows, ui.row({ key = "order-row-" .. id, align = "center", gap = 8, padding = 8, fill = theme.card, radius = 10 }, {
      ui.dragSource({
        dragType = "theme-section",
        payload = id,
        previewAncestor = 1,
        liftFromLayout = true,
        width = 26,
        height = 26,
        tooltip = "Drag to reorder",
      }, { ui.glyph({ name = "grip-vertical", size = 16, color = theme.muted }) }),
      ui.label({ text = orderLabel(id), color = theme.text, fontSize = theme.fontSize, flexGrow = 1 }),
      ui.button({ glyph = "chevron-up", variant = "ghost", controlSize = "sm", enabled = index > 1, onClick = function() moveSection(itemIndex, -1) end }),
      ui.button({ glyph = "chevron-down", variant = "ghost", controlSize = "sm", enabled = index < #theme.order, onClick = function() moveSection(itemIndex, 1) end }),
    }))
  end
  table.insert(rows, ui.dropZone({
    key = "order-gap-end",
    accepts = { "theme-section" },
    value = "end",
    onDrop = "onReorder",
    height = 4,
    expandOnDrag = true,
    hitSlop = 18,
  }))
  return rows
end

function moveSection(index, delta)
  local target = index + delta
  if target < 1 or target > #theme.order then return end
  theme.order[index], theme.order[target] = theme.order[target], theme.order[index]
  preview()
  persist()
end

function onReorder(payload, target)
  local from = nil
  for index, id in ipairs(theme.order) do
    if id == payload then from = index break end
  end
  if not from then return end
  table.remove(theme.order, from)
  local insertAt = #theme.order + 1
  if target ~= "end" then
    local anchor = target:match("^before:(.+)$")
    if anchor then
      for index, id in ipairs(theme.order) do
        if id == anchor then insertAt = index break end
      end
    end
  end
  table.insert(theme.order, insertAt, payload)
  preview()
  persist()
end

function selectTab(value)
  selectedTab = value
  render()
end

function saveProfile()
  local name = profileName:gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then
    noctalia.notifyError("Theme Studio", "Enter a profile name first.")
    return
  end
  profiles[name] = {}
  for key, value in pairs(theme) do
    if type(value) == "table" then
      local nested = {}
      for i, item in ipairs(value) do nested[i] = item end
      profiles[name][key] = nested
    else
      profiles[name][key] = value
    end
  end
  persist()
  noctalia.notify("Theme Studio", "Profile saved: " .. name)
end

function loadProfile(name)
  local selected = profiles[name]
  if type(selected) ~= "table" then return end
  for key, value in pairs(selected) do theme[key] = value end
  profileName = name
  preview()
  persist()
end

function resetTheme()
  theme = copyDefaults()
  preview()
  persist()
end

function render()
  local tabs = ui.row({ gap = 6 }, {
    ui.button({ text = "Colors", glyph = "palette", variant = selectedTab == "colors" and "primary" or "ghost", onClick = function() selectTab("colors") end }),
    ui.button({ text = "Layout", glyph = "layout-grid", variant = selectedTab == "layout" and "primary" or "ghost", onClick = function() selectTab("layout") end }),
    ui.button({ text = "Profiles", glyph = "layers", variant = selectedTab == "profiles" and "primary" or "ghost", onClick = function() selectTab("profiles") end }),
  })
  local body = {}
  if selectedTab == "colors" then
    table.insert(body, section("Color system", "Each color supports alpha transparency. Changes preview immediately.", {
      colorControl("Panel background", "panel"),
      colorControl("Card background", "card"),
      colorControl("Primary / accent", "accent"),
      colorControl("Main text", "text"),
      colorControl("Secondary text", "muted"),
      colorControl("Borders", "border"),
    }))
  elseif selectedTab == "layout" then
    table.insert(body, ui.column({ gap = 7 }, {
      ui.column({ gap = 2 }, {
        ui.label({ text = "Dimensions and spacing", fontSize = theme.titleSize, fontWeight = "bold", color = theme.text }),
        ui.label({ text = "Compact controls · changes update the open panels live", fontSize = 10, color = theme.muted }),
      }),
      sliderControl("Panel corner radius", "panelRadius", 0, 36, " px"),
      sliderControl("Card corner radius", "cardRadius", 0, 30, " px"),
      sliderControl("Inner padding", "padding", 6, 28, " px"),
      sliderControl("Element spacing", "gap", 4, 24, " px"),
      sliderControl("Body font size", "fontSize", 9, 18, " px"),
      sliderControl("Heading font size", "titleSize", 12, 26, " px"),
      sliderControl("Icon size", "iconSize", 12, 32, " px"),
    }))
    table.insert(body, ui.separator({ color = theme.border, spacing = 5 }))
    table.insert(body, ui.column({ gap = 8 }, {
      ui.column({ gap = 2 }, {
        ui.label({ text = "Control Center order", fontSize = theme.titleSize, fontWeight = "bold", color = theme.text }),
        ui.label({ text = "Drag the grip or use the arrows to reorder sections.", fontSize = 10, color = theme.muted }),
      }),
      table.unpack(orderEditor()),
    }))
  else
    local names = {}
    for name in pairs(profiles) do table.insert(names, name) end
    table.sort(names)
    local profileRows = {}
    for _, name in ipairs(names) do
      table.insert(profileRows, ui.row({ align = "center", gap = 8 }, {
        ui.label({ text = name, color = theme.text, flexGrow = 1 }),
        ui.button({ text = "Load", variant = "secondary", controlSize = "sm", onClick = function() loadProfile(name) end }),
      }))
    end
    table.insert(body, section("Theme profiles", "Save and switch between named visual presets.", {
      ui.input({ value = profileName, placeholder = "Profile name", onChange = function(value) profileName = value end }),
      ui.button({ text = "Save current profile", glyph = "save", variant = "primary", onClick = "saveProfile" }),
      ui.separator({ color = theme.border }),
      #profileRows > 0 and ui.column({ gap = 8 }, profileRows) or ui.label({ text = "No saved profiles yet.", color = theme.muted }),
    }))
  end

  panel.render(ui.column({
    gap = theme.gap,
    padding = theme.padding,
    fill = theme.panel,
    radius = theme.panelRadius,
    flexGrow = 1,
  }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.column({ gap = 2 }, {
        ui.label({ text = "Theme Studio", fontSize = theme.titleSize + 2, fontWeight = "bold", color = theme.text }),
        ui.label({ text = "Visual editor · live preview", fontSize = 10, color = theme.muted }),
      }),
      ui.row({ gap = 4 }, {
        ui.button({ glyph = "panels-top-left", text = "Previews", variant = "ghost", controlSize = "sm", tooltip = "Open all live panel previews", onClick = "openPreviewPanels" }),
        ui.button({ glyph = "rotate-ccw", text = "Reset", variant = "ghost", controlSize = "sm", onClick = "resetTheme" }),
        ui.button({ glyph = "check", text = "Apply", variant = "primary", controlSize = "sm", onClick = "persist" }),
      }),
    }),
    tabs,
    ui.scroll({ gap = theme.gap, flexGrow = 1 }, body),
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = "Preview", fontSize = 10, color = theme.muted }),
      ui.row({ gap = 5, align = "center" }, {
        ui.box({ width = 12, height = 12, radius = 6, fill = theme.accent }),
        ui.label({ text = "Accent", fontSize = 10, color = theme.text }),
        ui.box({ width = 12, height = 12, radius = 6, fill = theme.card, border = theme.border, borderWidth = 1 }),
        ui.label({ text = "Surface", fontSize = 10, color = theme.text }),
      }),
    }),
  }))
end

function onOpen()
  loadData()
  noctalia.state.set("theme", theme)
  render()
  openPreviewPanels()
end

function update()
  render()
end

loadData()
noctalia.state.set("theme", theme)
render()
