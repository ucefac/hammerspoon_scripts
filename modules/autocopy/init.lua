-- ============================================
-- Auto Copy Module / 自动复制模块
-- 功能：选中文字后松开鼠标自动复制到剪贴板
-- 版本：1.0.0
-- ============================================

-- ----------------------------------------
-- 配置参数 / Configuration
-- ----------------------------------------

--- 复制操作的冷却时间（秒）
--- 防止短时间内重复触发复制操作
local COPY_COOLDOWN = 0.5

--- 最小按压时间阈值（秒）
--- 鼠标按下到抬起的时间短于此值时，视为误触，不触发复制
local MIN_PRESS_DURATION = 0.5

--- 是否启用日志打印
--- 设置为 false 可关闭所有日志输出
local ENABLE_LOG = false

--- 双击检测时间阈值（秒）
--- 两次点击间隔短于此值且位置接近时，视为双击/三击
local DOUBLE_CLICK_INTERVAL = 1

--- 双击检测最大位置偏移（像素）
--- 两次点击位置超过此距离时，不视为双击
local MAX_CLICK_DISTANCE = 5

--- 复制操作延迟时间（秒）
--- 确保系统已处理完选中事件
local COPY_DELAY = 0.1

--- 排除的应用列表
--- 在这些应用中不会触发自动复制功能
--- 主要是终端类应用，避免干扰正常的终端操作
local excludedApps = {
    "Terminal",    -- macOS 自带终端
    "iTerm2",      -- 流行的终端模拟器
    "Alacritty",   -- GPU 加速终端
    "Kitty",       -- 功能丰富的终端
    "WezTerm",     -- 现代终端模拟器
    "Kaku",        -- 其他应用
--     "PyCharm",        -- 其他应用
--     "WebStorm",        -- 其他应用
--     "IntelliJ IDEA",        -- 其他应用
}

-- ----------------------------------------
-- 状态管理 / State Management
-- ----------------------------------------

--- 模块运行状态
--- @type table
local state = {
    isMouseDown = false,   -- 鼠标左键是否按下
    hasSelection = false,  -- 是否有文字被选中
    lastCopyTime = 0,      -- 上次复制操作的时间戳（秒）
    mouseDownTime = 0,     -- 鼠标按下的时间戳（秒）
    lastMouseUpTime = 0,   -- 上次鼠标抬起的时间戳（秒）
    lastClickPosition = {x = 0, y = 0}, -- 上次点击的位置
    clickCount = 0,        -- 连续点击次数计数器
    currentAppExcluded = false, -- 当前应用是否被排除（缓存）
    currentAppName = "",   -- 当前应用名称（缓存）
}

-- ----------------------------------------
-- 工具函数 / Utility Functions
-- ----------------------------------------

--- 打印日志函数
--- 只有当 ENABLE_LOG 为 true 时才打印日志
--- @param message string 要打印的日志消息
local function log(message)
    if ENABLE_LOG then
        print("[AutoCopy] " .. message)
    end
end

--- 检查当前应用是否在排除列表中
--- @return boolean 返回 true 表示需要排除，false 表示可以执行
local function isExcludedApp()
    -- 获取当前最前端的应用
    local currentApp = hs.application.frontmostApplication()
    if not currentApp then
        log("无法获取当前应用信息，默认不排除")
        return false  -- 无法获取应用信息时，默认不排除
    end

    -- 获取应用名称
    local appName = currentApp:name()
    if not appName then
        log("无法获取应用名称，默认不排除")
        return false
    end

    log("当前应用：" .. appName)

    -- 遍历排除列表，检查是否匹配
    for _, excluded in ipairs(excludedApps) do
        if appName == excluded then
            log("应用「" .. appName .. "」在排除列表中")
            return true  -- 找到匹配，需要排除
        end
    end
    log("应用「" .. appName .. "」不在排除列表中")
    return false  -- 不在排除列表中
end

--- 检查是否可以执行复制操作（冷却时间检查）
--- @return boolean 返回 true 表示可以复制，false 表示在冷却中
local function shouldCopy()
    local now = hs.timer.secondsSinceEpoch()
    local elapsed = now - state.lastCopyTime
    -- 检查距离上次复制是否已过冷却时间
    if elapsed < COPY_COOLDOWN then
        log("冷却时间内：已过去 " .. string.format("%.2f", elapsed) .. " 秒，阈值 " .. COPY_COOLDOWN .. " 秒")
        return false  -- 冷却时间内，不执行复制
    end
    return true  -- 可以执行复制
end

--- 检测是否为双击或三击
--- @param x number 当前鼠标 X 坐标
--- @param y number 当前鼠标 Y 坐标
--- @param currentTime number 当前时间戳
--- @return boolean 返回 true 表示是双击/三击，false 表示是单击
local function detectMultiClick(x, y, currentTime)
    local timeDiff = currentTime - state.lastMouseUpTime
    local dx = x - state.lastClickPosition.x
    local dy = y - state.lastClickPosition.y
    local distance = math.sqrt(dx * dx + dy * dy)

    local t = timeDiff < DOUBLE_CLICK_INTERVAL
    local d = distance < MAX_CLICK_DISTANCE
    log("t=" .. tostring(t) .. " (timeDiff=" .. string.format("%.3f", timeDiff) .. "/" .. DOUBLE_CLICK_INTERVAL .. "), d=" .. tostring(d) .. " (distance=" .. string.format("%.1f", distance) .. "/" .. MAX_CLICK_DISTANCE .. ")")
    if t and d then
        state.clickCount = math.min(state.clickCount + 1, 3)  -- 限制最大值为 3
        log("检测到连续点击：第 " .. state.clickCount .. " 次点击（时间差：" .. string.format("%.3f", timeDiff) .. "秒，距离：" .. string.format("%.1f", distance) .. "像素）")
    else
        state.clickCount = 1  -- 重置为单击
        log("点击间隔过长或距离过远，重置为单击")
    end

    -- 更新记录
    state.lastMouseUpTime = currentTime
    state.lastClickPosition = {x = x, y = y}

    -- 返回是否是多击（双击或三击）
    local isMultiClick = state.clickCount >= 2
    if isMultiClick then
        log("检测到多击：" .. state.clickCount .. " 击")
    end
    return isMultiClick
end

--- 执行复制操作
--- 通过模拟 Cmd+C 快捷键来复制选中的文字
local function doCopy()
    log("开始执行复制操作")

    -- 先检查是否满足复制条件
    if not shouldCopy() then
        log("不满足复制条件，跳过")
        return  -- 不满足条件，直接返回
    end

    -- 模拟按下 Cmd+C 快捷键
    hs.eventtap.keyStroke({"cmd"}, "c")
    -- 更新上次复制时间
    state.lastCopyTime = hs.timer.secondsSinceEpoch()
    log("复制操作已执行（模拟 Cmd+C）")
end

-- ----------------------------------------
-- 事件监听 / Event Listener
-- ----------------------------------------

--- 鼠标事件监听器
--- 监听三种鼠标事件：按下、抬起、拖拽
local mouseTracker = hs.eventtap.new({
    hs.eventtap.event.types.leftMouseDown,    -- 鼠标左键按下
    hs.eventtap.event.types.leftMouseUp,      -- 鼠标左键抬起
    hs.eventtap.event.types.leftMouseDragged, -- 鼠标左键拖拽
}, function(event)
    local eventType = event:getType()

    -- ----------------------------------------
    -- 鼠标按下事件处理
    -- 重置状态，准备检测新的选择操作
    -- ----------------------------------------
    if eventType == hs.eventtap.event.types.leftMouseDown then
        state.isMouseDown = true   -- 标记鼠标已按下
        state.hasSelection = false -- 重置选中状态
        state.mouseDownTime = hs.timer.secondsSinceEpoch() -- 记录按下时间
        -- 不在这里重置 clickCount，让它在 mouseUp 时更新，以支持双击/三击检测
        state.currentAppExcluded = isExcludedApp()  -- 缓存应用排除状态
        log("鼠标按下事件 - 重置状态，记录时间")
        return false  -- 不阻止事件的默认行为
    end

    -- ----------------------------------------
    -- 鼠标拖拽事件处理
    -- 检测用户是否正在选择文字
    -- ----------------------------------------
    if eventType == hs.eventtap.event.types.leftMouseDragged then
        -- 只有在鼠标按下且当前应用不在排除列表时，才标记为有选中
        if state.isMouseDown and not state.currentAppExcluded then
            state.hasSelection = true
            log("鼠标拖拽事件 - 标记有选中")
        else
            log("鼠标拖拽事件 - 不标记（鼠标未按下或在排除应用中）")
        end
        return false  -- 不阻止事件的默认行为
    end

    -- ----------------------------------------
    -- 鼠标抬起事件处理
    -- 核心逻辑：检测是否有选中文字，如有则自动复制
    -- ----------------------------------------
    if eventType == hs.eventtap.event.types.leftMouseUp then
        local mouseUpTime = hs.timer.secondsSinceEpoch()
        local pressDuration = mouseUpTime - state.mouseDownTime
        state.isMouseDown = false  -- 标记鼠标已抬起

        -- 获取当前鼠标位置
        local location = hs.mouse.getAbsolutePosition()
        local mousePos = {x = location.x, y = location.y}

        -- 检测是否为双击或三击
        local isMultiClick = detectMultiClick(mousePos.x, mousePos.y, mouseUpTime)

        -- 如果当前应用被排除，不执行复制
        if state.currentAppExcluded then
            log("当前应用被排除，跳过复制")
            state.hasSelection = false  -- 重置选中状态
            state.currentAppExcluded = false  -- 清除缓存
            return false
        end
        state.currentAppExcluded = false  -- 清除缓存

        log("鼠标抬起事件 - 按压时长：" .. string.format("%.2f", pressDuration) .. " 秒")

        -- 如果是双击或三击，跳过误触检查
        if isMultiClick then
            log("检测到双击/三击，跳过误触检查")
            state.hasSelection = true
        else
            -- 单击情况下，检查是否为误触
            if pressDuration < MIN_PRESS_DURATION then
                log("按压时间过短（<" .. MIN_PRESS_DURATION .. " 秒），视为误触，跳过复制")
                state.hasSelection = false
                return false
            end
        end

        -- 如果有选中文字，延迟执行复制操作
        if state.hasSelection then
            log("检测到选中文字，准备延迟复制")
            -- 延迟 COPY_DELAY 秒，确保系统已处理完选中事件
            hs.timer.doAfter(COPY_DELAY, function()
                log("延迟执行开始")
                doCopy()
            end)
        else
            log("没有选中文字，跳过复制")
        end

        state.hasSelection = false  -- 重置选中状态
        return false  -- 不阻止事件的默认行为
    end

    log("其他事件类型，不处理")
    return false  -- 其他事件类型，不处理且不阻止
end)

-- ----------------------------------------
-- 模块导出 / Module Exports
-- ----------------------------------------

--- 模块元数据
local M = {}

M.name = "AutoCopy"                        -- 模块名称
M.version = "1.0.0"                        -- 模块版本
M.description = "Automatically copy selected text to clipboard on mouse release"  -- 模块描述

--- 模块初始化函数
--- 启动鼠标事件监听器
function M.init()
    mouseTracker:start()
    log("模块已加载")
end

--- 模块启动函数
--- 如果监听器未运行，则启动它
function M.start()
    if not mouseTracker:isEnabled() then
        mouseTracker:start()
        log("模块已启动")
    else
        log("模块已在运行中")
    end
end

--- 模块停止函数
--- 如果监听器正在运行，则停止它
function M.stop()
    if mouseTracker:isEnabled() then
        mouseTracker:stop()
        log("模块已停止")
    else
        log("模块未运行，无需停止")
    end
end

return M
