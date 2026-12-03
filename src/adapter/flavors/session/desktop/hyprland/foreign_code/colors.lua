local function rgb(color)
  local digits = color:sub(2)
  if #digits == 8 then
    return "rgba(" .. digits .. ")"
  end
  return "rgb(" .. digits .. ")"
end

hl.config({
  ["general"] = {
    ["col"] = {
      ["active_border"] = ({ colors = { rgb("@accent@"), rgb("@highlight@") }, angle = 45 }),
      ["inactive_border"] = rgb("@border@")
    }
  }
})
