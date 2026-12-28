--- マークダウンテキストを指定形式に変換してクリップボードにコピーする
--- @param opts table ユーザーコマンドのオプション（line1, line2, fargs を含む）
local function pandoc_to_clipboard(opts)
	local format = opts.fargs[1]

	-- Get the range of lines
	local start_line = opts.line1
	local end_line = opts.line2

	-- Get the selected lines
	local lines = vim.fn.getline(start_line, end_line)
	local input_text = table.concat(lines, "\n")

	-- Run pandoc
	vim.system({ "pandoc", "-f", "markdown", "-t", format }, { stdin = input_text }, function(result)
		vim.schedule(function()
			if result.code ~= 0 then
				vim.notify("pandoc error: " .. result.stderr, vim.log.levels.ERROR)
				return
			end

			local output = result.stdout:gsub("\n$", "")

			-- Copy to clipboard registers
			vim.fn.setreg("+", output)
			vim.fn.setreg("*", output)

			vim.notify(string.format("Converted to %s and copied to clipboard", format), vim.log.levels.INFO)
		end)
	end)
end

vim.api.nvim_create_user_command("PandocToClipboard", pandoc_to_clipboard, {
	nargs = 1,
	range = true,
})

---@type { pane_id: string, terminal_id: string, markdown_path: string }?
local preview

--- @param subcommand "split"|"run"|"get"|"close"
--- @param ... string
--- @return { ok: boolean, result?: table, error?: table } response
local function herdr_pane(subcommand, ...)
	local job = vim.system({ "herdr", "pane", subcommand, ... }, { text = true }):wait(1000)
	if job.code ~= 0 then
		local err = vim.json.decode(job.stderr).error
		-- 手動で閉じたペインは次回開き直せるように、エラーとして扱わない。
		if err.code == "pane_not_found"
			and (subcommand == "get" or subcommand == "close")
		then
			return { ok = false, error = err }
		end
		error("Herdr pane " .. subcommand .. " failed: " .. err.message)
	end

	-- pane run は成功時に JSON を出力しない。
	if subcommand == "run" then
		return { ok = true }
	end
	local result = vim.json.decode(job.stdout).result
	if type(result) ~= "table" then
		error("Invalid response from herdr pane " .. subcommand)
	end
	return { ok = true, result = result }
end

local function validate_pane(pane)
	if not pane or type(pane.pane_id) ~= "string" or not pane.pane_id:match("^w%w+:p%w+$") then
		error("Invalid pane ID from Herdr")
	end
	if type(pane.terminal_id) ~= "string" or pane.terminal_id == "" then
		error("Invalid terminal ID from Herdr")
	end
	return pane
end

--- @return string? markdown_path
local function close_preview_and_get_markdown_path()
	if not preview then
		return
	end

	local response = herdr_pane("get", preview.pane_id)
	if not response.ok then
		preview = nil
		return
	end
	local pane = validate_pane(response.result.pane)
	if pane.pane_id ~= preview.pane_id or pane.terminal_id ~= preview.terminal_id then
		preview = nil
		return
	end

	local markdown_path = preview.markdown_path
	local closed = herdr_pane("close", preview.pane_id)
	preview = nil
	if closed.ok then
		return markdown_path
	end
end

local function run_preview(action)
	local ok, err = pcall(action)
	if not ok then
		vim.notify(err, vim.log.levels.ERROR)
	end
end

local function toggle_preview()
	if (vim.env.HERDR_PANE_ID or "") == "" then
		vim.notify("Run :ToggleMarkdownPreview inside Herdr")
		return
	end
	for _, tool in ipairs({ "herdr", "glow" }) do
		if vim.fn.executable(tool) == 0 then
			vim.notify(tool .. " is required", vim.log.levels.ERROR)
			return
		end
	end

	local markdown_path = vim.api.nvim_buf_get_name(0)
	if vim.bo.buftype ~= "" or markdown_path == "" or vim.fn.filereadable(markdown_path) == 0
		or vim.fn.getftype(vim.fn.resolve(markdown_path)) ~= "file"
	then
		vim.notify("Open a readable Markdown file")
		return
	end

	if close_preview_and_get_markdown_path() == markdown_path then
		return
	end
	if vim.bo.modified then
		vim.notify("Previewing the last saved version")
	end

	local response = herdr_pane("split", "--current", "--direction", "right", "--no-focus",
		"--cwd", vim.fn.fnamemodify(markdown_path, ":h"),
		"--env", "MD_PREVIEW_FILE=" .. vim.fn.fnamemodify(markdown_path, ":t"),
		-- CHERE_INVOKING が未設定だと、MSYS2 のログイン時に --cwd の指定先からホームへ移動する。
		"--env", "CHERE_INVOKING=1"
	)
	local pane = validate_pane(response.result.pane)
	if pane.pane_id == vim.env.HERDR_PANE_ID then
		error("Invalid pane ID from Herdr")
	end
	-- 起動に失敗してシェルだけが残っても、次回この専用ペインを閉じられるようにする。
	preview = { pane_id = pane.pane_id, terminal_id = pane.terminal_id, markdown_path = markdown_path }
	herdr_pane("run", pane.pane_id, 'exec glow -t "./$MD_PREVIEW_FILE"')
end

vim.api.nvim_create_autocmd("VimLeavePre", {
	callback = function()
		run_preview(close_preview_and_get_markdown_path)
	end,
})

vim.api.nvim_create_user_command("ToggleMarkdownPreview", function()
	if vim.bo.filetype ~= "markdown" then
		vim.notify("Open a Markdown buffer to start a preview")
		run_preview(close_preview_and_get_markdown_path)
		return
	end
	if vim.g.vscode then
		require("vscode").call("markdown.showPreviewToSide")
		return
	end
	run_preview(toggle_preview)
end, { desc = "Toggle Markdown preview" })

-- プラグインのロードを待つコマンド群
require("plugins").later(function()
	local yank_file_path = require("yank-file-path")

	local function get_yank_file_path_options(opts)
		if opts.range == 0 then
			return {}
		end
		return {
			start_line = opts.line1,
			end_line = opts.line2,
		}
	end

	vim.api.nvim_create_user_command("YankFilePath", function(opts)
		yank_file_path.yank_file_path(get_yank_file_path_options(opts))
	end, { range = true, desc = "Copy relative file path" })

	vim.api.nvim_create_user_command("YankFilePathCodeBlock", function(opts)
		yank_file_path.yank_file_path_code_block(get_yank_file_path_options(opts))
	end, { range = true, desc = "Copy relative file path and code block" })

	vim.api.nvim_create_user_command("YankGitRemoteUrl", function(opts)
		require("yank-git-remote-url").yank(opts.range, opts.line1, opts.line2)
	end, { range = true, desc = "Copy remote URL to clipboard" })
end)
