-- ====================================================================
-- Native Multicursor Configuration (Neovim 0.13+)
-- ====================================================================
-- Modifier Key Guide:
--   <M-...> : Alt (Linux/Windows) | Option (macOS)*
--   <C-...> : Control / Ctrl
--   <S-...> : Shift
--
--   *macOS Note: Ensure your terminal maps Option as Meta/Esc+
--    (e.g., `macos-option-as-alt = true` in Ghostty/Kitty, or
--    "Use Option as Meta key" in iTerm2/Terminal.app).
--
-- Keymap Reference:
--   <M-j>       : Place cursor and move down (Normal)
--   <M-k>       : Place cursor and move up (Normal)
--   <M-a>       : Place cursors on all occurrences of word/selection (Normal, Visual)
--   <M-n>       : Add cursor at next occurrence of word/selection (Normal, Visual)
--   <M-S-n>     : Add cursor at previous occurrence of word/selection (Normal, Visual)
--   <M-C-n>     : Reset search & add cursor at next occurrence (Normal, Visual)
--   <M-C-S-n>   : Reset search & add cursor at previous occurrence (Normal, Visual)
--   <M-=>       : Toggle multicursor follow mode (Normal)
--   <M-m>       : Move back to previous cursor and remove it (Normal)
--   [c / ]c     : Jump to previous / next cursor (Normal)
--   <C-p>       : Clear all cursors and search highlights (Normal)
-- ====================================================================

local keymap = vim.keymap
local multicursor_ns = vim.api.nvim_create_namespace("nvim.multicursor")

-- --------------------------------------------------------------------
-- Highlight Customization (Persists across ColorScheme changes)
-- --------------------------------------------------------------------
local function set_multicursor_hl()
  vim.api.nvim_set_hl(0, "MCursor", { fg = "#000000", bg = "#FFA01C" })
  vim.api.nvim_set_hl(0, "MCursorVisual", { link = "Visual" })
end

set_multicursor_hl()

vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("MulticursorHighlights", { clear = true }),
  callback = set_multicursor_hl,
  desc = "Re-apply multicursor highlights after colorscheme change",
})

-- --------------------------------------------------------------------
-- Helper Functions
-- --------------------------------------------------------------------

--- Place a cursor and then perform a motion
--- @param opts {mapping: string, movement: string}
local function add_cursor_and_move(opts)
  local lopts = opts or {}
  vim.api.nvim_feedkeys("2q=", "n", false) -- disable follow-mode so a new cursor can be placed
  vim.api.nvim_feedkeys("1Q", "n", false)
  vim.api.nvim_feedkeys(lopts.movement, "n", false)
  if vim.v.count1 > 1 then
    vim.api.nvim_feedkeys(
      vim.api.nvim_replace_termcodes((vim.v.count1 - 1) .. lopts.mapping, true, false, true),
      "m",
      false
    )
  end
end

--- Place a cursor at all occurrences
--- @param opts? {visual_mode?: boolean}
local function select_all(opts)
  local lopts = opts or {}
  if lopts.visual_mode then
    local selection = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."))
    vim.fn.setreg("/", "\\V" .. table.concat(selection, "\\n"))
    vim.api.nvim_feedkeys("v`<mx", "n", false)
  else
    vim.api.nvim_feedkeys("wbmx", "n", false) -- move to beginning of word and mark position
    vim.fn.setreg("/", "\\V\\<" .. vim.fn.expand("<cword>") .. "\\>")
  end
  vim.schedule(function()
    vim.api.nvim_feedkeys("Valzqn`x", "n", false)
  end)
end

--- Place a cursor and search/advance to the next entry
--- @param opts {mapping: string, forward_search?: boolean, visual_mode?: boolean, force?: boolean}
local function search(opts)
  local lopts = opts or {}
  local marks = vim.api.nvim_buf_get_extmarks(0, multicursor_ns, 0, -1)
  local search_next = lopts.forward_search and "n" or "N"
  if #marks ~= 0 and not lopts.force then
    add_cursor_and_move({ mapping = lopts.mapping, movement = search_next })
    return
  end
  if lopts.visual_mode then
    local selection = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."))
    vim.fn.setreg("/", "\\V" .. table.concat(selection, "\\n"))
    vim.api.nvim_feedkeys("v`<", "n", false)
  else
    vim.api.nvim_feedkeys("wb", "n", false)
    vim.fn.setreg("/", "\\V\\<" .. vim.fn.expand("<cword>") .. "\\>")
  end
  vim.schedule(function()
    add_cursor_and_move({ mapping = lopts.mapping, movement = search_next })
  end)
end

-- --------------------------------------------------------------------
-- Multicursor Mappings
-- --------------------------------------------------------------------

-- Add cursors vertically (Linux: Alt+j/k | macOS: Option+j/k)
keymap.set("n", "<M-j>", function()
  add_cursor_and_move({ mapping = "<M-j>", movement = "j" })
end, { noremap = true, desc = "Multicursor: Place cursor and move down" })

keymap.set("n", "<M-k>", function()
  add_cursor_and_move({ mapping = "<M-k>", movement = "k" })
end, { noremap = true, desc = "Multicursor: Place cursor and move up" })

-- Select all occurrences (Linux: Alt+a | macOS: Option+a)
keymap.set("n", "<M-a>", function()
  select_all()
end, { noremap = true, desc = "Multicursor: Place cursor at all occurrences of word" })

keymap.set("x", "<M-a>", function()
  select_all({ visual_mode = true })
end, { noremap = true, desc = "Multicursor: Place cursor at all occurrences of selection" })

-- Select next/previous occurrence (Linux: Alt+n / Alt+Shift+n | macOS: Option+n / Option+Shift+n)
keymap.set("n", "<M-n>", function()
  search({ mapping = "<M-n>", forward_search = true, visual_mode = false })
end, { noremap = true, desc = "Multicursor: Add cursor at next occurrence of word" })

keymap.set("x", "<M-n>", function()
  search({ mapping = "<M-n>", forward_search = true, visual_mode = true })
end, { noremap = true, desc = "Multicursor: Add cursor at next occurrence of selection" })

keymap.set("n", "<M-S-n>", function()
  search({ mapping = "<M-S-n>", forward_search = false, visual_mode = false })
end, { noremap = true, desc = "Multicursor: Add cursor at previous occurrence of word" })

keymap.set("x", "<M-S-n>", function()
  search({ mapping = "<M-S-n>", forward_search = false, visual_mode = true })
end, { noremap = true, desc = "Multicursor: Add cursor at previous occurrence of selection" })

-- Force reset search pattern & select next/previous (Linux: Alt+Ctrl+n | macOS: Option+Ctrl+n)
keymap.set("n", "<M-C-n>", function()
  search({ mapping = "<M-C-n>", forward_search = true, visual_mode = false, force = true })
end, { noremap = true, desc = "Multicursor: Reset search & add next occurrence of word" })

keymap.set("x", "<M-C-n>", function()
  search({ mapping = "<M-C-n>", forward_search = true, visual_mode = true, force = true })
end, { noremap = true, desc = "Multicursor: Reset search & add next occurrence of selection" })

keymap.set("n", "<M-C-S-n>", function()
  search({ mapping = "<M-C-S-n>", forward_search = false, visual_mode = false, force = true })
end, { noremap = true, desc = "Multicursor: Reset search & add previous occurrence of word" })

keymap.set("x", "<M-C-S-n>", function()
  search({ mapping = "<M-C-S-n>", forward_search = false, visual_mode = true, force = true })
end, { noremap = true, desc = "Multicursor: Reset search & add previous occurrence of selection" })

-- Follow mode & cursor removal (Linux: Alt+= / Alt+m | macOS: Option+= / Option+m)
keymap.set("n", "<M-=>", "q=", { noremap = true, desc = "Multicursor: Toggle follow mode" })
keymap.set("n", "<M-m>", "[CQ", { noremap = true, desc = "Multicursor: Move back to previous cursor and remove it" })

-- Cursor navigation
keymap.set("n", "[c", "[C", { desc = "Multicursor: Previous cursor" })
keymap.set("n", "]c", "]C", { desc = "Multicursor: Next cursor" })

-- Clear all cursors and search highlights (Linux/macOS: Ctrl+p)
keymap.set("n", "<C-p>", function()
  vim.cmd("nohlsearch")
  vim.api.nvim_buf_clear_namespace(0, multicursor_ns, 0, -1)
  vim.cmd("redraw")
end, { desc = "Multicursor: Clear cursors and search highlights" })

