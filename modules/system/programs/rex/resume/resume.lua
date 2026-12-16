if not rex.match then
	return
end

local flags = require("resume-flags")

local function agentFlags(agent)
	local rules = {}
	for _, name in ipairs(agent.switches) do
		rules[name] = "keep"
	end
	for _, name in ipairs(agent.options) do
		rules[name] = { "keep", values = 1 }
	end
	for _, name in ipairs(agent.dropSwitches) do
		rules[name] = "drop"
	end
	for _, name in ipairs(agent.dropOptions) do
		rules[name] = { "drop", values = 1 }
	end
	for _, name in ipairs(agent.dropMany) do
		rules[name] = { "drop", values = "many" }
	end
	return rules
end

rex.set("resume.trust.opencode", {
	command = { "opencode", "--session", rex.match.id },
	flags = {
		["--auto"] = "keep",
		["--session"] = { "drop", values = 1 },
		["-s"] = { "drop", values = 1 },
		["--continue"] = "drop",
		["-c"] = "drop",
		["--prompt"] = { "drop", values = 1 },
	},
})

rex.set("resume.trust.codex", {
	command = { "codex", "resume", rex.match.uuid },
	flags = agentFlags(flags.codex),
	except = {
		"exec", "e", "review", "login", "logout", "mcp", "mcp-server", "plugin", "app-server",
		"remote-control", "completion", "update", "doctor", "sandbox", "debug", "apply", "a",
		"queue", "archive", "delete", "unarchive", "migrate-rollouts", "migrate-nfs-db", "cloud",
		"exec-server", "features", "help", "agents",
	},
})

rex.set("resume.trust.agy", {
	command = { "agy", "--conversation", rex.match.uuid },
	flags = agentFlags(flags.agy),
	except = {
		"acp", "agent", "agents", "changelog", "conversations", "help", "install", "mcp",
		"mic-serve", "models", "plugin", "plugins", "remote-control", "update", "usage",
	},
})

local state = os.getenv("XDG_STATE_HOME") or ""
if state:sub(1, 1) ~= "/" then
	state = "~/.local/state"
end
rex.set("resume.trust.nvim", {
	command = { "nvim", "-S", rex.match.under(state .. "/nvim/rex-resume") },
})
