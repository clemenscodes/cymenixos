-- Dynamically merge all audio tracks via amix so multi-track files
-- (e.g. OBS recordings with isolated stems) play as a single mix.
-- Single-track files clear a mix a previous file of the playlist left.
local function merge_audio()
  local tracks = mp.get_property_native("track-list")
  local n = 0
  for _, t in ipairs(tracks) do
    if t.type == "audio" then n = n + 1 end
  end
  if n <= 1 then
    if mp.get_property("lavfi-complex") ~= "" then
      mp.set_property("lavfi-complex", "")
    end
    return
  end
  local inputs = ""
  for i = 1, n do
    inputs = inputs .. "[aid" .. i .. "]"
  end
  mp.set_property("lavfi-complex", inputs .. "amix=inputs=" .. n .. ":normalize=0[ao]")
end
mp.register_event("file-loaded", merge_audio)
