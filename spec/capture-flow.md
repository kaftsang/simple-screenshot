---
status: design-reference
warning: >
  This is a product design document for HUMAN reference only.
  It may be outdated and DOES NOT represent the current state of the codebase.
  DO NOT use this as implementation instructions.
  Always refer to the actual source code for the current behavior.
---

## Capture Flow

### Purpose

截图流程要像微信截图一样直接：用户按快捷键后立即进入截图态，系统帮助用户预选最可能要截的窗口，同时保留拖拽自定义选区的自由度。

### Scenarios

**按快捷键进入截图态**

用户按下自定义快捷键后，当前屏幕被冻结。鼠标移动时，界面跟随箭头展示当前坐标、HEX 和 RGB 值，用于临时取色和精确定位。

**自动预选鼠标所在窗口**

进入截图态后，鼠标所在窗口自动成为预选区。用户单击即可确认该预选区，这让“截当前窗口”成为最短路径。

**拖拽创建自定义选区**

如果预选窗口不是用户想要的区域，用户可以直接拖拽创建矩形选区。选区完成后自动进入确认状态，并显示 toolbar。

**退出截图**

用户按 `Esc` 退出截图态，放弃当前操作并回到正常桌面。

### UI Structure

**Layout**: 全屏覆盖层冻结当前屏幕画面。预选区或拖拽选区保持清晰，非选区区域在确认后暗化。

**Components**:
- 截图覆盖层：承载冻结画面、鼠标跟随信息、预选区和自定义选区。
- 鼠标信息浮层：跟随鼠标显示坐标、HEX、RGB。
- 预选区边框：展示鼠标所在窗口的自动识别结果。
- 自定义选区边框：用户拖拽时形成的矩形区域。

### Interactions

- 自定义快捷键 -> 进入截图态，冻结屏幕。
- 鼠标移动 -> 更新坐标、HEX、RGB 显示，并更新窗口预选区。
- 单击预选区 -> 确认鼠标所在窗口为截图区域。
- 拖拽 -> 创建自定义矩形选区。
- 完成选区 -> 显示 toolbar。
- `Esc` -> 退出截图态。

### Acceptance Notes

- 快捷键触发到截图态展示的目标是 200ms 内。
- 鼠标移动、取色和拖拽选区需要保持流畅，不应出现明显卡顿。
- 选区逻辑优先贴近微信截图，而不是重新发明一套复杂交互。

### Open Questions

- [ ] 多屏场景下是否只冻结当前鼠标所在屏幕，还是冻结所有屏幕。
- [ ] 鼠标所在窗口识别失败时，是否退化为全屏预选或不预选。
