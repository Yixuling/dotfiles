-- Hammerspoon 入口：终端 hs 命令、配置自动重载，并按 require 装配功能模块

require("hs.ipc") -- 终端的 hs 命令靠它和 App 通信；命令本身由 brew 安装

-- 配置目录变化自动重载
-- 只对 .lua 文件触发（避免 .DS_Store 等噪音）；watcher 须持全局引用，local 会被 GC 静默失效（官方 FAQ）
local function reloadOnLuaChange(files)
  for _, file in pairs(files) do
    if file:sub(-4) == ".lua" then
      hs.reload()
      return
    end
  end
end
ConfigWatcher = hs.pathwatcher.new(hs.configdir, reloadOnLuaChange):start()

require("windows") -- 窗口操作快捷键

hs.alert.show("Hammerspoon ready")
