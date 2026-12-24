-- Rex 配置：快捷键。改完执行 rex config reload；字体、主题等在 App 设置里，不归这里管

-- ---- 窗口、标签页与分屏 ----

-- 重命名当前 tab（沿用 Ghostty 的 cmd+shift+r）
rex.bind("shift+cmd+r", "client.tab.rename")

-- Cmd+Enter 切换窗口全屏（沿用 Ghostty 习惯，覆盖默认的 pane.split.auto）
rex.bind("cmd+enter", "client.window.fullscreen.toggle")

-- 自动分屏改到 Cmd+\（原默认键 Cmd+Enter 已让给全屏）
rex.bind("cmd+\\", "pane.split.auto")
