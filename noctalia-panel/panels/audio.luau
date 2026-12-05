local outputStatus = "Reading output…"
local inputStatus = "Reading microphone…"

local function render()
  panel.render(ui.column({ gap = 12, padding = 16 }, {
    ui.label({ text = "Audio", fontSize = 22, fontWeight = "bold" }),
    ui.label({ text = "Output", fontWeight = "bold" }),
    ui.label({ text = outputStatus }),
    ui.row({ gap = 8 }, {
      ui.button({ text = "Volume −", onClick = "outputDown" }),
      ui.button({ text = "Volume +", onClick = "outputUp" }),
      ui.button({ text = "Mute", onClick = "outputMute" }),
    }),
    ui.separator({}),
    ui.label({ text = "Microphone", fontWeight = "bold" }),
    ui.label({ text = inputStatus }),
    ui.row({ gap = 8 }, {
      ui.button({ text = "Mic −", onClick = "inputDown" }),
      ui.button({ text = "Mic +", onClick = "inputUp" }),
      ui.button({ text = "Mic mute", onClick = "inputMute" }),
    }),
    ui.button({ text = "Refresh", onClick = "refresh" }),
    ui.label({ text = "Controls the default PipeWire sink and source via wpctl.", color = "secondary" }),
  }))
end

local function run(argv, callback)
  if not noctalia.commandExists(argv[1]) then
    outputStatus = "wpctl is not installed."
    render()
    return
  end
  noctalia.runAsync(argv, function(result)
    callback(result)
    render()
  end)
end

function update() refresh() end
function onOpen() refresh() end

function refresh()
  run({ "wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@" }, function(r)
    outputStatus = r.exitCode == 0 and r.stdout:gsub("%s+$", "") or (r.stderr ~= "" and r.stderr or "Output unavailable.")
  end)
  run({ "wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@" }, function(r)
    inputStatus = r.exitCode == 0 and r.stdout:gsub("%s+$", "") or (r.stderr ~= "" and r.stderr or "Microphone unavailable.")
  end)
end

function outputDown() run({ "wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%-" }, function() refresh() end) end
function outputUp() run({ "wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%+" }, function() refresh() end) end
function outputMute() run({ "wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle" }, function() refresh() end) end
function inputDown() run({ "wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@", "5%-" }, function() refresh() end) end
function inputUp() run({ "wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@", "5%+" }, function() refresh() end) end
function inputMute() run({ "wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle" }, function() refresh() end) end

noctalia.setUpdateInterval(5000)
render()
