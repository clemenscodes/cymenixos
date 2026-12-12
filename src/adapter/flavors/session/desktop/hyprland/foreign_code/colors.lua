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
      ["active_border"] = ({ colors = { rgb("@accent@"), rgb("@highlight@") }, angle = @angle@ }),
      ["inactive_border"] = rgb("@border@")
    }
  },
  ["decoration"] = {
    ["shadow"] = {
      ["color"] = rgb("@shadow@")
    }
  },
  ["misc"] = {
    ["background_color"] = rgb("@background@")
  },
  ["group"] = {
    ["col"] = {
      ["border_active"] = ({ colors = { rgb("@accent@"), rgb("@highlight@") }, angle = @angle@ }),
      ["border_inactive"] = rgb("@border@"),
      ["border_locked_active"] = rgb("@highlight@"),
      ["border_locked_inactive"] = rgb("@border@")
    },
    ["groupbar"] = {
      ["text_color"] = rgb("@foreground@"),
      ["col"] = {
        ["active"] = rgb("@accent@"),
        ["inactive"] = rgb("@border@")
      }
    }
  }
})
