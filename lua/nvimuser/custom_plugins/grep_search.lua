-- [[
--   Grep Search Plugin
--
--   <leader>gw / :GrepSearchQuickfix: Search with ripgrep and preview matches in a float.
--   <leader>gs: Search with ripgrep and open the bottom quickfix split.
--   In the results list, <leader>gi / <leader>ge filter by literal text or filename.
--   Press P to toggle the preview, <CR> to jump, or <C-q> to open the quickfix split.
--
-- ]]

local function prompt_search_term()
	local search_term = vim.fn.input("Grep for: ")

	-- Check if the search term is empty or contains only whitespace
	if search_term == "" or search_term:match("^%s*$") then
		print("Search term cannot be empty or contain only spaces.")
		return nil
	end

	return search_term
end

local latest_search_id = 0
local results_picker

local function show_results()
	local list = vim.fn.getqflist({ title = true, size = true })
	if list.size == 0 then
		vim.notify("No grep results to display.", vim.log.levels.INFO)
		return
	end

	local keys = {
		["<leader>gi"] = { function() IncludeText() end, desc = "Include text" },
		["<leader>ge"] = { function() ExcludeText() end, desc = "Exclude text" },
		["P"] = "toggle_preview",
		["<C-q>"] = { "open_quickfix", mode = { "n", "i" } },
	}

	results_picker = require("snacks").picker.pick("grep_search_results", {
		finder = "qf",
		format = "file",
		preview = "file",
		title = list.title,
		focus = "list",
		show_empty = true,
		layout = {
			preset = "telescope",
			preview = true,
			reverse = false,
			layout = { width = 0.75, height = 0.75 },
			config = function(layout)
				for _, pane in ipairs(layout.layout) do
					if pane.win == "preview" then
						pane.width = 0.60
						break
					end
				end
			end,
		},
		win = { list = { keys = keys }, input = { keys = keys } },
		actions = {
			open_quickfix = {
				action = function(picker)
					picker:close()
					vim.cmd.copen()
				end,
				desc = "Open quickfix split",
			},
		},
		on_close = function()
			results_picker = nil
		end,
	})
end

local function search(command_name, open_results)
	latest_search_id = latest_search_id + 1
	local search_id = latest_search_id
	local search_term = prompt_search_term()
	if not search_term then
		return
	end

	vim.system({ "rg", "--vimgrep", "--", search_term }, { text = true }, function(result)
		vim.schedule(function()
			if search_id ~= latest_search_id then
				return
			end

			local title = command_name .. ": " .. search_term
			if result.code ~= 0 and result.code ~= 1 then
				vim.notify(command_name .. " failed: " .. result.stderr, vim.log.levels.ERROR)
				return
			end

			if results_picker then
				results_picker:close()
			end

			if result.code == 1 then
				vim.fn.setqflist({}, "r", { items = {}, title = title })
				vim.notify("No matches found for: " .. search_term, vim.log.levels.INFO)
				return
			end

			vim.fn.setqflist({}, "r", {
				lines = vim.split(result.stdout, "\n", { trimempty = true }),
				efm = "%f:%l:%c:%m",
				title = title,
			})
			open_results()
		end)
	end)
end

function GrepSearch()
	search("GrepSearch", function()
		vim.cmd("botright copen")
	end)
end

function GrepSearchQuickfix()
	search("GrepSearchQuickfix", show_results)
end

vim.api.nvim_create_user_command("GrepSearchQuickfix", GrepSearchQuickfix, {
	desc = "Search with ripgrep and preview quickfix results in a float",
})

local function filter_quickfix(prompt, keep_matches)
	local filter_text = vim.fn.input(prompt)
	if filter_text == "" then
		print("Filter text cannot be empty.")
		return
	end

	local new_qf_list = {}
	for _, item in ipairs(vim.fn.getqflist()) do
		local filename = item.filename or (item.bufnr and vim.fn.bufname(item.bufnr))
		local matches = (item.text or ""):find(filter_text, 1, true)
			or (filename or ""):find(filter_text, 1, true)
		if (matches ~= nil) == keep_matches then
			table.insert(new_qf_list, item)
		end
	end

	vim.fn.setqflist({}, "r", {
		items = new_qf_list,
		title = vim.fn.getqflist({ title = true }).title,
	})
	if results_picker and results_picker:is_focused() then
		results_picker:find()
	end
end

function IncludeText()
	filter_quickfix("Include text: ", true)
end

function ExcludeText()
	filter_quickfix("Exclude text: ", false)
end

vim.api.nvim_create_autocmd("FileType", {
	pattern = "qf",
	callback = function(args)
		local opts = { buffer = args.buf, noremap = true, silent = true }
		vim.keymap.set("n", "<leader>ge", ExcludeText, vim.tbl_extend("force", opts, { desc = "Grep search exclude text" }))
		vim.keymap.set("n", "<leader>gi", IncludeText, vim.tbl_extend("force", opts, { desc = "Grep search include text" }))
	end,
	desc = "Set grep-search mappings in quickfix windows",
})

vim.keymap.set("n", "<leader>gs", GrepSearch, { desc = "[G]rep [s]earch" })
vim.keymap.set("n", "<leader>gw", GrepSearchQuickfix, { desc = "[G]rep search in new [w]indow" })

