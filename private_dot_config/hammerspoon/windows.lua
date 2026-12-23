-- 窗口操作快捷键

hs.window.animationDuration = 0 -- 关闭默认 0.2s 缩放动画，操作即时完成

local CENTER_W, CENTER_H = 1080, 800

-- 设为固定尺寸并在所在屏幕居中；尺寸超过可用区域时收缩到可用区域，避免窗口溢出屏幕
local function centerFixed(win, w, h)
  local sf = win:screen():frame() -- 所在屏幕的可用区域（已扣除菜单栏和 Dock），多屏时含坐标偏移
  w, h = math.min(w, sf.w), math.min(h, sf.h)
  win:setFrame({
    x = sf.x + (sf.w - w) / 2,
    y = sf.y + (sf.h - h) / 2,
    w = w,
    h = h,
  })
end

-- Ctrl+Alt+C：1080×800 居中（C = Center 助记）
-- 全屏窗口的位置尺寸被系统锁定，setFrame 会被静默拒绝，因此先退出全屏再居中
hs.hotkey.bind({ "ctrl", "alt" }, "c", function()
  local win = hs.window.focusedWindow()
  if not win then return end -- 无前台窗口（如聚焦桌面）时静默返回

  if win:isFullScreen() then
    win:setFullScreen(false)
    -- 退出全屏是异步的 Space 切换动画，轮询等状态解除后再设 frame；timer 存全局引用防 GC
    FullscreenExitTimer = hs.timer.waitUntil(
      function() return not win:isFullScreen() end,
      function() centerFixed(win, CENTER_W, CENTER_H) end,
      0.1
    )
  else
    centerFixed(win, CENTER_W, CENTER_H)
  end
end)
