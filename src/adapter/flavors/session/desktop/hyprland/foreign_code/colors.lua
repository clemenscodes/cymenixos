local function rgb(color)
  return "rgb(" .. color:sub(2) .. ")"
end

hl.config({
  ["general"] = {
    ["col"] = {
      ["active_border"] = ({ colors = { rgb("@accent@"), rgb("@highlight@") }, angle = 45 }),
      ["inactive_border"] = rgb("@border@")
    }
  }
})
