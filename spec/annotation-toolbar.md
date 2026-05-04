---
status: design-reference
warning: >
  This is a product design document for HUMAN reference only.
  It may be outdated and DOES NOT represent the current state of the codebase.
  DO NOT use this as implementation instructions.
  Always refer to the actual source code for the current behavior.
---

## Annotation Toolbar

### Purpose

Toolbar 是截图确认后的主要工作区。它要覆盖高频标注和最终操作，但不能让用户感觉像进入了复杂编辑器。

### UI Structure

**Layout**: 选区确认后，选区外区域暗化，toolbar 根据选区位置和屏幕剩余空间自动选择上、下、左、右的合适位置。标注工具和操作按钮分成左右两块，但视觉上贴合为一个紧凑工具条。

**Components**:
- 标注工具区：方框、椭圆、箭头、直线、马赛克、文字。
- 操作按钮区：复制到剪贴板、保存到本地、OCR、Pin 到屏幕窗口顶层。
- 样式控制：颜色、线条粗细、文字字号。

### Annotation Tools

**方框 / 椭圆**

用于标识重点区域。支持自定义颜色和线条粗细。第一版提供默认颜色和线宽，并自动记忆上一次选择。

**箭头 / 直线**

用于指向或强调截图中的信息。支持自定义颜色和线条粗细，同样记忆上一次选择。

**马赛克**

按矩形区域添加，用于遮挡敏感内容。第一版只需要矩形马赛克，不扩展自由笔刷。

**文字**

支持指定颜色和字号，用于在截图上添加简短说明。

### Action Buttons

**复制到剪贴板**

将当前选区和标注结果复制到系统剪贴板。用户选择后应即时完成。

**保存到本地**

将当前选区和标注结果保存到默认保存位置。第一版不引入复杂导出设置。

**OCR**

第一版保留入口，但不实现文字识别。入口存在是为了稳定产品结构，避免未来加入 OCR 时重排 toolbar。

**Pin 到屏幕窗口顶层**

将当前截图结果变成置顶悬浮窗口，方便用户对照其他窗口内容。

### Interactions

- 确认选区 -> 选区外暗化，toolbar 出现。
- 选择标注工具 -> 在选区内添加对应标注。
- 调整颜色 / 线宽 / 字号 -> 应用于当前工具，并作为下一次默认值。
- 点击复制 -> 当前结果进入剪贴板。
- 点击保存 -> 当前结果保存到默认位置。
- 点击 OCR -> 第一版提示后续支持。
- 点击 Pin -> 当前截图以置顶窗口形式显示。

### Open Questions

- [ ] 标注完成后是否需要撤销 / 重做。
- [ ] Pin 窗口是否支持调整大小、透明度或关闭快捷键。
- [ ] 保存文件名是否使用时间戳，或允许用户每次命名。
