# Hammerspoon 配置管理工具

模块化 Hammerspoon 配置管理工具，支持动态模块加载和配置管理。

## 功能特性

- **模块化架构**：每个功能独立为一个模块，易于管理和扩展
- **INI 配置**：使用简单的 INI 格式配置模块
- **动态加载**：根据配置自动加载/禁用模块
- **安全可靠**：路径遍历防护、原子文件写入、权限控制
- **Bash 3.2 兼容**：支持 macOS 默认 Bash 版本

## 项目结构

```
hammerspoon_scripts/
├── install.sh              # 安装脚本
├── init.lua                # 生成的 Hammerspoon 配置（自动生成）
├── modules/                # 模块目录
│   └── autocopy/           # 自动复制模块示例
│       ├── init.conf       # 模块配置（INI 格式）
│       └── init.lua        # 模块代码
└── README.md               # 本文件
```

## 快速开始

### 1. 安装 Hammerspoon

```bash
brew install --cask hammerspoon
```

### 2. 运行安装脚本

```bash
cd /path/to/hammerspoon_scripts
chmod +x install.sh
./install.sh
```

### 3. 安装脚本功能

- 检查并安装 Hammerspoon
- 发现所有模块
- 生成 Hammerspoon 配置文件
- 设置安全权限（目录 700，文件 600）
- 自动重新加载配置

## 模块配置

### 创建新模块

1. 创建模块目录

```bash
mkdir -p modules/my-module
```

2. 创建 `init.conf` 配置文件

```ini
[module]
name=My Module
description=Description of what this module does
enable=true
path=init.lua
```

3. 创建 `init.lua` 模块代码

```lua
-- 模块定义
local M = {}

M.name = "My Module"
M.version = "1.0.0"

-- 初始化函数（必须）
function M.init()
    -- 你的代码在这里
    print("My Module 已加载")
end

return M
```

4. 重新运行安装脚本

```bash
./install.sh
```

### 启用/禁用模块

编辑 `modules/{module-name}/init.conf`：

```ini
[module]
enable=false   # 设置为 false 禁用模块
```

然后重新运行 `./install.sh`

## 内置模块

### Auto Copy（自动复制）

选中任意文本后自动复制到剪贴板，无需手动按 Cmd+C。

**配置位置**: `modules/autocopy/init.conf`

**功能特点**:
- 全局生效：在任何应用中选中文字都自动复制
- 松手触发：鼠标/触摸板释放时才复制，避免误触发
- 防抖机制：0.5 秒内重复选中文本不会重复复制
- 应用排除：自动跳过终端类应用

**排除的应用列表**（在 `modules/autocopy/init.lua` 中配置）:
- Terminal
- iTerm2
- Alacritty
- Kitty
- WezTerm

## 安装脚本选项

```bash
./install.sh [选项]

选项:
    -h, --help      显示帮助信息
    -d, --debug     启用调试模式
    -n, --dry-run   试运行（不实际执行）
    --no-reload     安装后不重新加载 Hammerspoon
```

## 快捷键

安装后，以下快捷键全局可用：

- `Ctrl + Option + Cmd + R` - 重新加载 Hammerspoon 配置
- `Ctrl + Option + Cmd + M` - 显示已加载的模块列表

## 故障排查

### Hammerspoon 未运行

```bash
open -a Hammerspoon
```

### 检查 Hammerspoon 控制台

点击菜单栏 Hammerspoon 图标 → Console 查看日志。

### 重新生成配置

```bash
./install.sh
```

### 恢复备份

安装脚本会自动备份现有配置到：

```
~/.hammerspoon/backups/init.lua.backup.{timestamp}
```

## 安全说明

- 配置文件权限设置为 600（仅所有者可读写）
- 配置目录权限设置为 700（仅所有者可访问）
- 安装脚本会验证模块路径，防止路径遍历攻击
- 模块代码在沙箱中运行，出错不会崩溃 Hammerspoon

## 开发指南

### 模块模板

```lua
-- ============================================
-- Module: {Name}
-- Description: {Description}
-- ============================================

local M = {}

M.name = "{Name}"
M.version = "1.0.0"
M.description = "{Description}"

-- 初始化函数（必须）
function M.init()
    -- 模块初始化代码
    print(M.name .. " 已加载")
end

-- 可选：启动函数
function M.start()
    -- 启动模块功能
end

-- 可选：停止函数
function M.stop()
    -- 停止模块功能
end

return M
```

###  Hammerspoon API 参考

- [Hammerspoon 官方文档](https://www.hammerspoon.org/docs/)
- [Lua 5.3 手册](https://www.lua.org/manual/5.3/)

## 更新日志

- **v1.0.0** (2026-03-09)
  - 模块化架构重构
  - 支持 INI 配置文件
  - 自动模块发现
  - 安全权限管理
  - Bash 3.2 兼容

## 许可证

MIT License
