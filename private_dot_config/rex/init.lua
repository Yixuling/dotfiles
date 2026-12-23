-- Rex 配置：快捷键和「打开项目」。改完执行 rex config reload；字体、主题等在 App 设置里，不归这里管

-- ---- 窗口、标签页与分屏 ----

-- 重命名当前 tab（沿用 Ghostty 的 cmd+shift+r）
rex.bind("shift+cmd+r", "client.tab.rename")

-- Cmd+Enter 切换窗口全屏（沿用 Ghostty 习惯，覆盖默认的 pane.split.auto）
rex.bind("cmd+enter", "client.window.fullscreen.toggle")

-- 自动分屏改到 Cmd+\（原默认键 Cmd+Enter 已让给全屏）
rex.bind("cmd+\\", "pane.split.auto")

-- ---- ⌘O 打开项目 ----

-- 从 ~/Projects、~/Developer 选一个目录，切到同名会话，没有就在该目录新建（与 shell 里的 rp 同一套规则）
local home = os.getenv("HOME")
local project_roots = { home .. "/Projects", home .. "/Developer" }

rex.action{
  name = "open_project",
  title = "Open Project…",
  keywords = "project session rp workspace",
  run = function(ctx)
    -- -L：指向目录的符号链接也列出来，和 rp 一致
    local argv = { "/usr/bin/find", "-L" }
    for _, root in ipairs(project_roots) do argv[#argv + 1] = root end
    for _, a in ipairs({ "-mindepth", "1", "-maxdepth", "1", "-type", "d", "-not", "-name", ".*" }) do
      argv[#argv + 1] = a
    end
    local r, err = rex.exec(argv)
    if not r then error("listing projects failed: " .. tostring(err)) end

    -- 已有会话的项目排前面，标「已打开」
    local open = {}
    local list = rex.call("session.list", {})
    for _, s in ipairs((list and list.sessions) or {}) do open[s.label] = s.session_id end

    local dirs = {}
    for dir in r.stdout:gmatch("[^\n]+") do dirs[#dirs + 1] = dir end
    local function name(d) return d:match("([^/]+)$") end
    table.sort(dirs, function(a, b)
      local oa, ob = open[name(a)] ~= nil, open[name(b)] ~= nil
      if oa ~= ob then return oa end
      return name(a):lower() < name(b):lower()
    end)

    local items = {}
    for _, d in ipairs(dirs) do
      items[#items + 1] = {
        id = d,
        title = name(d),
        subtitle = d:gsub("^" .. home, "~"),
        detail = open[name(d)] and "已打开" or nil,
        icon = "folder",
      }
    end

    local dir, why, detail = rex.ui.pick{ title = "Open Project", placeholder = "项目名", items = items }
    if not dir then return { picked = false, reason = why, detail = detail, items = #items } end

    local label = name(dir)
    local sid = open[label]
    if not sid then
      local created, cerr = rex.call("session.create", {
        label = label,
        initial_windows = { {
          layout = { block = { flavor = "com.superlogical.terminal.shell", options = { cwd = dir } } },
        } },
      })
      if not created then error("creating session failed: " .. tostring(cerr)) end
      sid = created.session_id
    end
    rex.client.queue("session.select", { session_id = sid })
  end,
}
rex.bind("cmd+o", "open_project")
