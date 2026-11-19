# DCDC 电阻计算器 · 微信小程序

> 微信小程序版, 移植自 `DCDC2_Designer_calculator_V4_mobile.html`. 纯前端, 无后端, 工程师随身工具.

## 快速链接
- 🚀 **新手必看** → [GETTING_STARTED.md](./docs/GETTING_STARTED.md): 注册 → 开发 → 审核 → 发布 完整流程
- 🏗️ **架构说明** → [ARCHITECTURE.md](./docs/ARCHITECTURE.md): 模块拆分 / 数据流 / 性能策略
- 🧮 **算法来源** → [`./utils/calc.js`](./utils/calc.js): 移植自 HTML, 已做等价校验

## 项目结构
```
dcdc-miniprogram/
├── app.js / app.json / app.wxss / theme.json
├── sitemap.json / project.config.json
├── pages/
│   ├── dcdc/          # DCDC 分压计算 (主页)
│   ├── disassemble/   # 元器件拆解
│   └── help/          # 帮助与说明
├── components/
│   ├── circuit-diagram/  # 电路原理图 (Canvas 2D 绘制, 页面置顶)
│   └── result-card/      # 结果卡片 (dcdc / dis 双模式)
├── utils/
│   ├── resistor.js    # 电阻系列常量 (E6/E12/E24/E96)
│   ├── calc.js        # 计算核心 (纯函数)
│   ├── format.js      # 数字格式化
│   └── storage.js     # 本地存储 + 偏好
├── images/            # tabBar 图标 (81×81 PNG)
├── tools/
│   ├── gen_icons.py         # 零依赖 tabBar 图标生成器
│   ├── preview_circuit.html # 电路图浏览器预览 (双击即看)
│   └── verify_circuit.js    # 电路图绘制越界校验
└── docs/              # 架构与上线文档
```

## 直接运行
1. 下载 [微信开发者工具](https://developers.weixin.qq.com/miniprogram/dev/devtools/download.html)
2. 导入本项目 (项目目录选 `dcdc-miniprogram`)
3. AppID 选择 **测试号** 即可本地体验
4. 真机预览: 工具栏 → 预览 → 扫码

详细上线步骤见 [GETTING_STARTED.md](./docs/GETTING_STARTED.md).

## 核心特性
- ⚡ **DCDC 分压**: 输入 Vout / VFB, 一键得到 RT/RB 组合 (单颗 / 串联 / 并联自动搜索)
- 🔧 **电阻拆解**: 把任意目标值拆解为标准电阻的串联/并联组合
- 🖼️ **电路原理图**: 置顶 Canvas 绘制, 计算后自动回填最优 RT/RB, 点结果卡片可切换方案
- 🌗 **深色模式**: 跟随系统自动切换 (含电路图重绘)
- 📋 **复制/分享**: 一键复制结果到剪贴板, 支持好友 / 朋友圈分享

> 💡 想先看电路图效果? 直接双击 [`tools/preview_circuit.html`](./tools/preview_circuit.html), 
> 浏览器里就能看到浅色/深色 + 4 种场景的真实渲染, 不用启动开发者工具.

## 性能指标
- 主包预估: **< 60 KB** (远小于 2 MB 上限)
- DCDC 计算: **< 50ms** (E6 全集)
- 拆解计算: **< 200ms** (E96 全集 + 自定义)
- 结果列表: 默认 60 条 / 页, 最多展示 300 条 (避免 setData 卡顿)