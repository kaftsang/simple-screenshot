---
status: design-reference
warning: >
  This is a product design document for HUMAN reference only.
  It may be outdated and DOES NOT represent the current state of the codebase.
  DO NOT use this as implementation instructions.
  Always refer to the actual source code for the current behavior.
---

## Core Problem

普通办公用户需要一个比 macOS 原生截图更顺手的轻量截图工具，把快速选区、标注、马赛克、取色、复制、保存、OCR 入口和贴图整合到一个低打扰流程里。

## Target Users

主要用户是日常办公用户，使用场景接近微信截图：临时截取页面、文档、聊天、报表或问题截图，并快速标注后发给别人或保存下来。他们关心的是速度、少配置、操作直觉和结果可靠，而不是复杂素材管理或专业设计功能。

## Core Scenarios (by priority)

### 1. 快速截图并复制

用户按下自定义快捷键进入截图态，屏幕被冻结，鼠标所在窗口被自动预选。用户可以单击确认预选窗口，也可以拖拽创建自定义选区。选区确认后出现 toolbar，用户可直接复制到剪贴板。

**Acceptance criteria:**
- 按下快捷键后 200ms 内进入截图态。
- 鼠标所在窗口自动形成预选区，单击可确认。
- 拖拽可以创建自定义矩形选区。
- 确认选区后 toolbar 自动出现，并根据空间避让。
- 复制到剪贴板在确认后即时完成。

### 2. 截图标注后保存

用户确认选区后，选区外区域暗化以聚焦视觉中心。用户可以使用方框、椭圆、箭头、直线、马赛克和文字工具进行轻量标注，再保存到本地默认位置。

**Acceptance criteria:**
- 选区外暗化不会遮挡选区内容。
- 标注工具支持颜色和线条粗细；默认值可用，并自动记忆上一次选择。
- 马赛克按矩形区域添加。
- 文字支持指定颜色和字号。
- 保存到本地在用户确认后即时完成。

### 3. 截图后进一步处理

用户可以在选区确认后选择 OCR 或 Pin 到屏幕窗口顶层。第一版 OCR 只保留入口，不实现识别能力；Pin 用于把截图结果悬浮在屏幕上，方便对照。

**Acceptance criteria:**
- toolbar 中可见 OCR 入口，但第一版可以提示“后续支持”。
- Pin 操作能把当前截图以置顶窗口形式显示。
- 置顶窗口不进入复杂历史库或云同步流程。

## Key Design Decisions

- **体验参照**: 选区逻辑整体参考微信截图，因为目标用户已经熟悉这种截图确认方式。
- **产品定位**: 极简替代 macOS 原生截图，而不是完整素材管理工具，因为第一版价值在于快速完成一次截图任务。
- **自动预选**: 截图进入后预选鼠标所在窗口，因为这是普通办公场景里最常见、最高效的默认选区。
- **Toolbar 布局**: 标注工具和操作按钮左右两块贴合成紧凑工具条，并根据屏幕空间自动上下左右避让，因为它需要靠近选区但不能挡住关键内容。
- **设置策略**: 第一版只提供必要配置，标注颜色和线宽使用默认值并记忆上一次选择，因为显式配置越多，轻量感越弱。
- **权限体验**: 首次启动提供简洁权限引导页，因为 macOS 截图和全局快捷键相关权限容易成为用户首次使用阻断点。

## Tech Stack & Constraints

- **App**: 原生 Swift / SwiftUI + AppKit，因为目标是贴近 macOS 原生体验，并需要处理截图覆盖层、全局快捷键、窗口置顶等系统能力。
- **Backend**: 无后端，因为第一版不做账号、云同步或分享链接。
- **Database**: 第一版不需要数据库；仅保存用户设置和最近一次标注参数。
- **OCR**: 第一版只保留入口，后续再决定是否使用 macOS Vision OCR 或其他方案。
- **Runtime**: 本地 macOS app，离线可用；除未来可能的云 OCR 外，不依赖网络。

## Explicitly Out of Scope

- 录屏 / GIF — 偏离截图主流程，复杂度高。
- 云同步 — 第一版没有账号和跨设备场景。
- 截图历史库 — 会把轻量工具推向素材管理产品。
- 多屏复杂配置 — 第一版先覆盖常规单屏或系统默认多屏行为。
- AI 总结 OCR 内容 — 第一版 OCR 都只保留入口，AI 能力后置。
- 分享链接 — 需要云端存储和权限模型，不符合本地轻量定位。
- 滚动截图 — 未来可能做，但第一版不纳入。
- 窗口阴影美化 — 未来可能做，但第一版优先保证流程效率。

## Pending Decisions

- [ ] OCR 后续使用 macOS Vision 本地识别，还是第三方云 OCR。
- [ ] Pin 到屏幕的窗口是否支持缩放、透明度、关闭快捷键等增强控制。
- [ ] 多屏场景第一版采用系统默认行为后，是否需要补充更细的屏幕选择逻辑。

## Module Index

- `spec/capture-flow.md` — 截图进入、预选区、拖拽选区、确认和退出流程。
- `spec/annotation-toolbar.md` — 选区暗化、toolbar 布局、标注工具和操作按钮。
- `spec/settings-permissions.md` — 首次权限引导、设置项和性能体验标准。
