hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})

hl.on("hyprland.start", function ()
    hl.exec_cmd("@touch@ @marker@")
end)

hl.config({
    misc = {
        disable_hyprland_logo = true,
    },
})
