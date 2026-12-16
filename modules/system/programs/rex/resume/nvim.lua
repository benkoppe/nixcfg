local token = vim.env.OSC7577_TOKEN
-- Only the editor should report a session for this pane.
vim.env.OSC7577_TOKEN = nil
if not token then
	return
end

local dir = vim.fn.stdpath("state") .. "/rex-resume"
vim.fn.mkdir(dir, "p")

local cutoff = os.time() - 30 * 24 * 60 * 60
for name in vim.fs.dir(dir) do
	local path = dir .. "/" .. name
	local stat = vim.uv.fs_stat(path)
	if stat and stat.mtime.sec < cutoff then
		os.remove(path)
	end
end

local function sessionPath()
	-- Neovim resolves symlinks in this_session.
	local resumed = vim.v.this_session
	if resumed ~= "" and vim.fs.dirname(resumed) == vim.uv.fs_realpath(dir) then
		return dir .. "/" .. vim.fs.basename(resumed)
	end
	return ("%s/%d-%d.vim"):format(dir, os.time(), vim.fn.getpid())
end

local function report(file)
	local argv = table.concat(vim.tbl_map(vim.base64.encode, { "nvim", "-S", file }), ",")
	-- Our parent is the TUI, which Rex resumes.
	local body = ("pid=%d:time=%d:argv=%s"):format(vim.uv.os_getppid(), os.time(), argv)
	local mac = vim.fn.sha256(body .. ":" .. token)
	vim.api.nvim_ui_send(("\27]7577;%s:mac=%s\27\\"):format(body, mac))
end

local group = vim.api.nvim_create_augroup("rex-resume", {})

vim.api.nvim_create_autocmd("UIEnter", {
	group = group,
	once = true,
	callback = function()
		local file = sessionPath()
		local function save()
			pcall(vim.cmd.mksession, { vim.fn.fnameescape(file), bang = true })
		end
		save()
		report(file)

		local timer = vim.uv.new_timer()
		vim.api.nvim_create_autocmd({ "BufEnter", "WinClosed", "TabClosed", "DirChanged" }, {
			group = group,
			callback = function()
				timer:start(1000, 0, vim.schedule_wrap(save))
			end,
		})

		vim.api.nvim_create_autocmd("VimLeavePre", {
			group = group,
			callback = function()
				-- A UI means the user quit; without one the terminal died.
				if #vim.api.nvim_list_uis() > 0 then
					timer:stop()
					os.remove(file)
				end
			end,
		})
	end,
})
