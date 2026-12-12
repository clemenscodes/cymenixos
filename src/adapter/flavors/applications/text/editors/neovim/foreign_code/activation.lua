vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    if vim.g.colors_name == nil then
      vim.cmd.colorscheme("palette")
    end
  end,
})
