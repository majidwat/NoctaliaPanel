local defaults = {
  timeFormat = "24h",
  showSeconds = false,
  dateFormat = "long",
  firstDay = "sunday",
  timezone = "",
}

local path = noctalia.pluginDataDir() .. "/preferences.json"

local function load()
  local values = {}
  for key, value in pairs(defaults) do
    values[key] = value
  end

  local raw = noctalia.readFile(path)
  if not raw or raw == "" then
    return values
  end

  local ok, decoded = pcall(noctalia.json.decode, raw)
  if not ok or type(decoded) ~= "table" then
    noctalia.log("NoctaliaPanel: preferences file is invalid; defaults loaded")
    return values
  end

  for key, defaultValue in pairs(defaults) do
    local value = decoded[key]
    if type(value) == type(defaultValue) then
      values[key] = value
    end
  end

  if values.timeFormat ~= "12h" and values.timeFormat ~= "24h" then
    values.timeFormat = defaults.timeFormat
  end
  if values.dateFormat ~= "long" and values.dateFormat ~= "short" and values.dateFormat ~= "iso" then
    values.dateFormat = defaults.dateFormat
  end
  if values.firstDay ~= "monday" and values.firstDay ~= "sunday" then
    values.firstDay = defaults.firstDay
  end
  if values.timezone ~= "" and not noctalia.isValidTimezone(values.timezone) then
    values.timezone = defaults.timezone
  end

  return values
end

local function save(values)
  local ok, err = noctalia.writeFile(path, noctalia.json.encode(values))
  if not ok then
    noctalia.notifyError("NoctaliaPanel", "Could not save preferences: " .. tostring(err or "unknown error"))
    return false
  end
  return true
end

return {
  defaults = defaults,
  load = load,
  save = save,
}
