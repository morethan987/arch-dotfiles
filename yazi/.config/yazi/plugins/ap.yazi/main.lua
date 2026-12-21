--- Airpipe — 在 Yazi 里把文件发给手机（需要 `ap` 在 PATH 中，daemon 已运行）。
--
-- keymap.toml 示例：
--   { on = [ "<Space>", "a", "s" ], run = "plugin ap",              desc = "Airpipe: send files" }
--   { on = [ "<Space>", "a", "c" ], run = "plugin ap -- clipboard", desc = "Airpipe: send clipboard" }
--   { on = [ "<Space>", "a", "i" ], run = "plugin ap -- status",    desc = "Airpipe: status" }
--
-- 无参数 / `send`：发送选中项（无选中则发悬停项），等同 `ap send <路径...>`
-- `clipboard`：等同 `ap send -c`（复制的文件，或截图等剪贴板图像）
-- `status`：等同 `ap status`
-- 退出码约定见 docs/cli.md：0 成功，1 业务错误，2 daemon 未运行

local M = {}

-- cx 只能在 ya.sync 里读；tab.selected 迭代出的是 File（路径取 .url），无选中则取悬停项
local targets = ya.sync(function()
	local tab, paths = cx.active, {}
	for _, file in pairs(tab.selected) do
		paths[#paths + 1] = tostring(file.url)
	end
	if #paths == 0 and tab.current.hovered then
		paths[1] = tostring(tab.current.hovered.url)
	end
	return paths
end)

local function notify(level, title, content, timeout)
	ya.notify { title = title, content = content, level = level, timeout = timeout }
end

-- 执行 `ap <args...>` 并把结果弹成通知；返回是否成功
local function run(title, args)
	local out, err = Command("ap"):arg(args):output()
	if not out then
		return notify("error", title, "无法启动 ap：" .. tostring(err), 10)
	end

	if out.status.code == 2 then
		return notify("error", title, "daemon 未运行：终端执行 `ap daemon`，或 `systemctl --user start airpipe`", 10)
	end

	-- 成功走 stdout，失败走 stderr；去掉行首的 "ap: " 前缀与首尾空白
	local parts = {}
	for _, s in ipairs({ out.stdout, out.stderr }) do
		s = s:match("^%s*(.-)%s*$"):gsub("(\n?)ap: ", "%1")
		if s ~= "" then
			parts[#parts + 1] = s
		end
	end
	local ok = out.status.success
	local msg = table.concat(parts, "\n")
	notify(
		ok and "info" or "error",
		ok and title or string.format("%s 失败 (code %s)", title, tostring(out.status.code)),
		msg ~= "" and msg or (ok and "完成" or "未知错误"),
		ok and 6 or 10
	)
	return ok
end

function M:entry(job)
	local mode = job.args[1] or "send"
	if mode == "status" then
		return run("ap status", { "status" })
	elseif mode == "clipboard" then
		return run("ap send -c", { "send", "-c" })
	elseif mode ~= "send" then
		return notify("warn", "ap", "未知参数：" .. mode, 6)
	end

	local paths = targets()
	if #paths == 0 then
		return notify("warn", "ap send", "没有选中或悬停任何文件", 6)
	end
	return run("ap send", { "send", table.unpack(paths) })
end

return M
