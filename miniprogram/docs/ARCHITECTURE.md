# 架构设计 · DCDC 电阻计算器小程序

## 1. 设计原则

| 原则 | 落地方式 |
|---|---|
| 纯前端, 零后端 | 计算逻辑全部放 `utils/calc.js`, 不调用任何网络 API |
| 模块化, 易扩展 | utils/pages/components 三层分离, utils 全部纯函数 |
| 性能优先 | 计算切片 + setData 分页, 避免主线程阻塞 |
| 小程序原生, 不引框架 | 直接用原生组件, 新手友好, 无构建复杂度 |
| 视觉简洁, 适配深色 | CSS 变量 + `prefers-color-scheme` |
| 隐私零收集 | 历史仅本地存储 (wx.storage), 不上报任何用户数据 |

## 2. 模块职责

```
┌──────────────────────────────────────────────┐
│ Pages (UI + 交互 + 生命周期)                  │
│   dcdc / disassemble / history / mine         │
└──────────────┬───────────────────────────────┘
               │ 调用纯函数
┌──────────────▼───────────────────────────────┐
│ utils (纯逻辑, 无 DOM 依赖)                   │
│   calc.js      ← 计算引擎 (移植自 HTML)        │
│   resistor.js  ← 电阻系列常量                  │
│   format.js    ← 数字格式化                    │
│   storage.js   ← wx.storage 包装              │
└──────────────┬───────────────────────────────┘
               │
┌──────────────▼───────────────────────────────┐
│ components (复用 UI)                          │
│   circuit-diagram ← 电路原理图 (Canvas 2D)     │
│   result-card     ← 结果卡片 (两种数据形态)     │
└──────────────────────────────────────────────┘
```

### 2.1 utils/calc.js — 计算核心
- `calculateDCDCResistors(vout, vfb, tolerance, customE6)`: DCDC 分压主入口
- `disassembleResistorCalc(target, precision, options)`: 元器件拆解主入口
- 所有计算为**同步纯函数**, 易于测试
- 输入校验由 Page 层负责, 计算层假设输入已合法

### 2.2 pages/dcdc + pages/disassemble
- 表单状态用 `data` 字段管理
- 计算过程用 `setTimeout(..., 16)` 推入下一帧, 避免阻塞首屏
- 结果列表分页 (`PAGE_SIZE = 60`), 用户主动加载更多
- 一次性最多保存 300 条 (`RESULT_MAX`), 超出截断
- `onShareAppMessage` / `onShareTimeline` 配置分享文案

### 2.3 utils/storage.js
- 复用 `wx.getStorageSync` / `wx.setStorageSync` (数据量小, 同步 API 更简单)
- 历史记录带时间戳, FIFO, 上限 50 条
- 偏好 (`prefs`) 用普通 KV, 用于"复用历史参数"传递

### 2.4 components/result-card
- 通过 `kind: 'dcdc' | 'dis'` 切换两种渲染分支
- `observers` 监听 `item + index`, 自动同步展示字段
- `triggerEvent('copy', { item })` 上抛复制事件, 由 Page 层统一处理剪贴板
- `triggerEvent('select', { item })` 上抛选中事件, Page 层回填到顶部电路图
- **卡片内不含任何图形**, 仅文字与关键参数 (三栏网格 + 底部组合方式行)

**样式来源: 1:1 对齐 V4 网页原版** (`DCDC2_Designer_calculator_V4_mobile.html`)

| 维度 | 处理方式 |
|---|---|
| 换算基准 | 原版 `px × 2 = rpx` (同为 375pt 设计稿) |
| 字号 / 圆角 / 配色 / 边框 / 线条 | **严格还原原版** (含 `#e7f7ec` `#fdeaef` 等实色) |
| 内外间距 | 取原版 **~0.85 倍**, 在保持视觉比例下提高单屏信息密度 |
| 字重 | `.kv .v` 用 700 (原版为 `<b>` 标签) |

> ⚠️ 全局 `app.wxss` **不得重复定义**卡片样式 (`.rc-card` / `.kv` / `.err` / `.method-badge`)。
> 组件为 `styleIsolation: 'apply-shared'`, 全局同名类会覆盖组件样式, 造成不可预期的结果。
> 卡片样式统一收口在 `result-card.wxss`。

### 2.5 components/circuit-diagram — 电路原理图
- Canvas 2D 绘制标准分压反馈网络: `Vout → RT → VFB(节点→FB) → RB → GND`
- 属性: `vout / vfb / rt / rb / method / resistors`
- 绘制元素: 输出轨(T 字形) / 竖向长方形电阻本体 / VFB 节点光晕 / FB 虚线箭头 / 标准接地符号 / 右侧参数标注列
- `wx.onThemeChange` 监听系统深浅色, 自动重绘; `detached` 时注销监听
- 属性变化经 `observers` 触发重绘, Page 层无需手动调用
- 画布 260×254 **逻辑像素**, 按 `pixelRatio` 缩放保证高清 (Retina 不模糊)
- 绘制坐标由 `tools/verify_circuit.js` 自动校验 (越界 / 框体方向 / 垂直顺序)
- 计算完成后自动回填 Top1 最优解; 点击结果卡片可切换图上方案

**电阻符号规范 (IEC 60617 / GB·T 4728)**
- 本体: 矩形, **方向跟随所在支路** — 本图 RT/RB 位于**垂直支路**, 故本体为
  **竖向长方形 (30×58, 比例 1.93:1)**, 高度明显大于宽度
- 引脚: 自本体**上下两端中点**引出 (即 x = cx, 水平居中), 左右对称
- 代号: `RT` / `RB` 标注在本体内居中 (12px); 参数值与组合方式标在右侧标注列

**T 字形连接 (非十字)**
- Vout 输出轨为水平横线, 两端各一个端子圆点 (左: 来自芯片 / 右: 去负载)
- 竖线**只从横线中点向下**引出至 RT 上引脚, **不向上穿透** → 构成 `⊥` 而非 `+`

> ⚠️ 小程序 `image` 标签**不支持 SVG**, 所以电路图用 Canvas 绘制而非内联 SVG — 这是
> 唯一能同时保证"矢量清晰 + 动态数值 + 主题适配"的方案.

## 3. 数据流

```
用户输入表单
   ↓
onInputXxx → setData (本地表单状态)
   ↓
点击「计算」 → setTimeout 16ms
   ↓
utils/calc.js → 返回 results[]
   ↓
decorate() 加上展示字段 (Str / errType / methodClass)
   ↓
slice(0, 60) → setData (shownResults)
   ↓
<result-card wx:for> → 用户看到结果
   ↓
Top1 → setData (diagramRt/Rb/Method) → 电路图自动重绘
   ↓
addHistory() → 写入 wx.storage
```

反向数据流 (结果 → 电路图):
```
点击结果卡片 / 「标到图上」
   ↓
result-card triggerEvent('select', { item })
   ↓
Page.onSelectOne → setData (diagramXxx)
   ↓
circuit-diagram observers 触发 → Canvas 重绘
   ↓
wx.pageScrollTo({ scrollTop: 0 }) 回到顶部看图
```

## 4. 性能策略

### 4.1 计算层
- DCDC 计算: E6 5 × 4 倍率 = 20 值, 单/串/并约 440 候选; × RB 5 ≈ **2.2K 次**比较, 实测 < 10ms
- 拆解 (E96 全开): 384 值 × 串/并 ≈ **147K 次**, 实测 < 200ms

### 4.2 渲染层
- 一次性 `setData` 体积控制在 ~60 条结果以内 (~3KB)
- 用户点击「展开更多」再追加 60 条
- 总数上限 300, 超出截断 (排序后取最优)

### 4.3 启动层
- 主包 = 4 页 + 1 组件 + 4 utils + 8 图标 + 配置 ≈ **40KB** (远低于 2MB)
- 不引 npm, 无第三方框架, 无构建步骤
- `lazyCodeLoading: 'requiredComponents'` 让小程序按需注入

## 5. 视觉与可访问性

- 颜色: CSS 变量统一在 `app.wxss` 定义, 深色模式通过 `@media (prefers-color-scheme: dark)` 覆盖
- 字号: 28rpx 基准, 关键值 ≥ 30rpx (满足微信无障碍 ≥ 30rpx 建议)
- 间距: 8 / 12 / 16 / 24 rpx 阶梯化
- 安全区: `padding-bottom: env(safe-area-inset-bottom)` 适配 iPhone 底部

## 6. 扩展路线

| 优先级 | 方向 | 工作量 |
|---|---|---|
| P1 | 微信云开发: 跨设备同步历史 | 1 天 |
| P1 | 云函数: 用户计算日志匿名聚合, 辅助后续优化算法 | 半天 |
| P2 | 增加更多分压拓扑 (LDO, Buck-Boost) | 2 天 |
| P2 | 收藏方案到云端 (多设备同步) | 1 天 |
| P3 | H5 版同步发布 (react-native-web 或 taro 重构) | 1 周 |
| P3 | 接插件市场: 实现"扫料盘读电阻" 拍照识别 | 2 周 |

## 7. 已知坑位 / 避坑要点

1. **app.json `lazyCodeLoading`** 必须在真机预览前确认, 否则部分组件不会按需加载
2. **CSS 变量** 用 `page` 选择器定义, 子组件用 `styleIsolation: 'apply-shared'` 继承
3. **`prefers-color-scheme`** 媒体查询在基础库 ≥ 3.0 才生效; 已在 `project.config.json` 设定 `libVersion: 3.4.0`
4. **tabBar 图标** 必须是本地 PNG, 不能用 SVG/外链; 已用 Python 零依赖生成
5. **个人主体** 不能开通微信支付, 也不能用客服消息; 工具类无影响
6. **setData 数据量** 控制在 1MB 以内, 我们单页最大 ~3KB, 安全
7. **`styleIsolation`** 推荐 `apply-shared`, 让组件继承全局样式变量 (避免重复定义)
8. **小程序 `image` 不支持 SVG**: 矢量图形只能走 Canvas 绘制 或 预先生成 PNG, 不能内联/外链 SVG
9. **Canvas 2D 必须 `type="2d"`**: 在 `ready` 后用 `createSelectorQuery().fields({ node: true })` 取节点; 旧 `wx.createCanvasContext` 已废弃
10. **Canvas 高清缩放**: 必须 `canvas.width = cssWidth * dpr` 再 `ctx.scale(dpr, dpr)`, 否则 Retina 屏模糊
11. **Canvas 主题切换**: `prefers-color-scheme` 对 Canvas 无效 (画在像素上), 必须监听 `wx.onThemeChange` 手动重绘
12. **组件内 Canvas 选择器**: 用 `wx.createSelectorQuery().in(this)`, 不加 `.in(this)` 在组件里取不到节点

## 8. 目录与文件职责表

| 文件 | 职责 |
|---|---|
| `app.js` | 全局数据 + 启动钩子 |
| `app.json` | 页面注册 + tabBar + 主题 |
| `app.wxss` | 全局样式 + CSS 变量 + 深色适配 |
| `theme.json` | 系统深色模式令牌 (darkmode 配置) |
| `sitemap.json` | 微信搜索收录规则 |
| `project.config.json` | 项目配置 (AppID / libVersion / 编译) |
| `utils/resistor.js` | E 系列电阻基础值常量 |
| `utils/calc.js` | 计算核心 (纯函数) |
| `utils/format.js` | 数字格式化 (避免浮点尾巴) |
| `utils/storage.js` | 本地存储封装 |
| `pages/dcdc/*` | DCDC 分压计算 |
| `pages/disassemble/*` | 元器件拆解 |
| `pages/history/*` | 历史记录列表 |
| `pages/mine/*` | 关于 + 反馈 |
| `components/result-card/*` | 结果卡片组件 (复制 / 选中上抛) |
| `components/circuit-diagram/*` | 电路原理图组件 (Canvas 2D 绘制) |
| `images/tab_*.png` | tabBar 图标 (normal / active) |
| `tools/gen_icons.py` | tabBar 图标生成脚本 (可重跑) |
| `tools/preview_circuit.html` | 电路图浏览器预览页 (双击即看, 含深浅色 + 4 场景) |
| `tools/verify_circuit.js` | 电路图绘制越界校验 (mock canvas) |