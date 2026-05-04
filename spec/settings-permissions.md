---
status: design-reference
warning: >
  This is a product design document for HUMAN reference only.
  It may be outdated and DOES NOT represent the current state of the codebase.
  DO NOT use this as implementation instructions.
  Always refer to the actual source code for the current behavior.
---

## Settings & Permissions

### Purpose

设置和权限体验要服务于“轻量替代原生截图”。第一版只保留会影响核心截图效率的配置，避免把用户带进复杂偏好设置。

### Permission Onboarding

首次启动显示简洁权限引导页，说明截图工具需要的系统权限，并引导用户完成授权。

可能涉及的权限包括：
- 屏幕录制权限：用于读取屏幕内容并生成截图覆盖层。
- 辅助功能权限：用于全局快捷键、窗口信息或更精确的系统交互。

如果权限缺失，用户应该看到明确、短促的说明，并能回到权限引导继续处理。

### Settings

第一版只保留这些设置：

- 截图快捷键。
- 默认保存位置。

标注颜色和线宽不作为显式设置页配置项。它们有可用默认值，并在用户使用标注工具时自动记忆上一次选择。

### Data Model

第一版只需要本地保存轻量偏好：

- 截图快捷键。
- 默认保存位置。
- 最近一次标注颜色。
- 最近一次线条粗细。
- 最近一次文字字号。

不需要账号、云端数据、截图历史库或数据库。

### Performance Expectations

- 按下快捷键后 200ms 内进入截图态。
- 拖拽选区和取色跟随鼠标不卡顿。
- 复制到剪贴板即时完成。
- 保存到本地即时完成，除非目标位置不可写。

### Error States

- 权限缺失：回到权限引导，提示用户完成授权。
- 默认保存位置不可写：提示用户选择新的保存位置。
- 复制失败：提示用户重试，不保留复杂错误详情。
- OCR 未实现：第一版提示后续支持。

### Open Questions

- [ ] 权限引导页是否需要显示权限状态检查结果。
- [ ] 默认保存位置是否使用桌面、下载目录，还是用户首次选择的位置。
- [ ] 快捷键冲突时是否在设置页内主动提示。
