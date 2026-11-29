#!/usr/bin/env python3
"""生成 DCDC 分压黄金解速查表与 DCDC 衍生 RT 测试序列的高性能交互式查询表格网页。"""
import json
import os

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GOLDEN_JSON = os.path.join(BASE_DIR, "tests", "golden_solutions.json")
DERIVED_JSON = os.path.join(BASE_DIR, "tests", "dcdc_derived_rt.json")
DOCS_DIR = os.path.join(BASE_DIR, "docs")

with open(GOLDEN_JSON, "r", encoding="utf-8") as f:
    golden_data = json.load(f)

with open(DERIVED_JSON, "r", encoding="utf-8") as f:
    derived_data = json.load(f)

# HTML 模板构建
HTML_TEMPLATE = r'''<!DOCTYPE html>
<html lang="zh-CN">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>DCDC 分压黄金解与衍生 RT 交互速查手册</title>
  <style>
    :root {
      --bg-canvas: #0b1015;
      --bg-surface: #141c24;
      --bg-panel: #1a242e;
      --bg-card: #1f2b37;
      --bg-hover: #263544;
      --border: #2e3e4e;
      --border-light: #3e5266;
      --text: #e8ecf0;
      --text-muted: #8fa0b0;
      --accent: #f5a623;
      --accent-dim: rgba(245, 166, 35, 0.15);
      --signal: #7ed957;
      --signal-dim: rgba(126, 217, 87, 0.15);
      --gold: #f5a623;
      --silver: #a0aec0;
      --bronze: #cd7f32;
      --cold-blue: #4ea8de;
      --warm-red: #ff5c5c;
      --font-mono: "SF Mono", "JetBrains Mono", Consolas, "Liberation Mono", Menlo, monospace;
      --font-sans: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
    }

    body.light-theme {
      --bg-canvas: #f4f6f8;
      --bg-surface: #ffffff;
      --bg-panel: #f0f3f6;
      --bg-card: #ffffff;
      --bg-hover: #e8ecf1;
      --border: #cfd8e3;
      --border-light: #b0becd;
      --text: #1a222a;
      --text-muted: #596775;
      --accent: #d48806;
      --accent-dim: rgba(212, 136, 6, 0.12);
      --signal: #389e0d;
      --signal-dim: rgba(56, 158, 13, 0.12);
    }

    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      background-color: var(--bg-canvas);
      color: var(--text);
      font-family: var(--font-sans);
      font-size: 13px;
      line-height: 1.5;
      padding: 16px 24px 40px;
      min-height: 100vh;
    }

    /* 顶部导航与操作栏 */
    header {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-bottom: 16px;
      padding-bottom: 12px;
      border-bottom: 1px solid var(--border);
      flex-wrap: wrap;
      gap: 12px;
    }
    .header-left {
      display: flex;
      align-items: center;
      gap: 12px;
    }
    .logo-badge {
      background: linear-gradient(135deg, #f5a623, #d48806);
      color: #000;
      font-weight: 800;
      padding: 4px 10px;
      border-radius: 6px;
      font-size: 14px;
      letter-spacing: 0.5px;
    }
    .header-title h1 {
      font-size: 18px;
      font-weight: 700;
      color: var(--text);
    }
    .header-title p {
      font-size: 11px;
      color: var(--text-muted);
    }
    .header-actions {
      display: flex;
      align-items: center;
      gap: 8px;
    }

    /* 按钮 */
    .btn {
      display: inline-flex;
      align-items: center;
      gap: 6px;
      padding: 6px 12px;
      border-radius: 6px;
      font-size: 12px;
      font-weight: 600;
      cursor: pointer;
      border: 1px solid var(--border);
      background: var(--bg-surface);
      color: var(--text);
      transition: all 0.15s ease;
      text-decoration: none;
    }
    .btn:hover {
      background: var(--bg-hover);
      border-color: var(--border-light);
    }
    .btn-primary {
      background: var(--accent);
      color: #000;
      border-color: var(--accent);
    }
    .btn-primary:hover {
      background: #e0961d;
    }

    /* Tabs */
    .nav-tabs {
      display: flex;
      gap: 8px;
      margin-bottom: 16px;
      border-bottom: 1px solid var(--border);
      padding-bottom: 8px;
    }
    .tab-btn {
      padding: 8px 16px;
      border-radius: 6px;
      cursor: pointer;
      font-weight: 600;
      font-size: 13px;
      border: 1px solid transparent;
      background: transparent;
      color: var(--text-muted);
      transition: all 0.2s;
    }
    .tab-btn:hover {
      color: var(--text);
      background: var(--bg-panel);
    }
    .tab-btn.active {
      background: var(--bg-surface);
      color: var(--accent);
      border-color: var(--border);
      box-shadow: 0 2px 6px rgba(0,0,0,0.2);
    }
    .tab-badge {
      display: inline-block;
      margin-left: 6px;
      padding: 1px 6px;
      border-radius: 10px;
      font-size: 10px;
      background: var(--bg-panel);
      color: var(--text-muted);
    }
    .tab-btn.active .tab-badge {
      background: var(--accent-dim);
      color: var(--accent);
    }

    /* 统计卡片条 */
    .stats-bar {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(140px, 1fr));
      gap: 12px;
      margin-bottom: 16px;
    }
    .stat-card {
      background: var(--bg-surface);
      border: 1px solid var(--border);
      border-radius: 8px;
      padding: 10px 14px;
    }
    .stat-card .label {
      font-size: 11px;
      color: var(--text-muted);
      margin-bottom: 2px;
    }
    .stat-card .value {
      font-size: 18px;
      font-weight: 700;
      font-family: var(--font-mono);
      color: var(--text);
    }

    /* 胶囊快速筛选行 */
    .quick-chips-row {
      display: flex;
      align-items: center;
      gap: 6px;
      flex-wrap: wrap;
      margin-bottom: 12px;
    }
    .chips-title {
      font-size: 11px;
      font-weight: 700;
      color: var(--text-muted);
      margin-right: 4px;
    }
    .chip {
      padding: 3px 8px;
      border-radius: 12px;
      font-size: 11px;
      font-family: var(--font-mono);
      cursor: pointer;
      border: 1px solid var(--border);
      background: var(--bg-panel);
      color: var(--text);
      transition: all 0.15s;
    }
    .chip:hover {
      border-color: var(--accent);
      color: var(--accent);
    }
    .chip.active {
      background: var(--accent-dim);
      border-color: var(--accent);
      color: var(--accent);
      font-weight: 700;
    }

    /* 筛选与搜索面板 */
    .filter-panel {
      background: var(--bg-surface);
      border: 1px solid var(--border);
      border-radius: 8px;
      padding: 12px 16px;
      margin-bottom: 16px;
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(130px, 1fr));
      gap: 10px;
      align-items: flex-end;
    }
    .filter-group {
      display: flex;
      flex-direction: column;
      gap: 4px;
    }
    .filter-group.search-group {
      grid-column: span 2;
    }
    .filter-group label {
      font-size: 11px;
      font-weight: 600;
      color: var(--text-muted);
    }
    .filter-group input, .filter-group select {
      background: var(--bg-panel);
      border: 1px solid var(--border);
      border-radius: 6px;
      padding: 6px 8px;
      color: var(--text);
      font-size: 12px;
      font-family: var(--font-sans);
      outline: none;
      transition: border-color 0.15s;
    }
    .filter-group input:focus, .filter-group select:focus {
      border-color: var(--accent);
    }
    .filter-group input {
      font-family: var(--font-mono);
    }

    /* 表格容器 */
    .table-container {
      background: var(--bg-surface);
      border: 1px solid var(--border);
      border-radius: 8px;
      overflow-x: auto;
      margin-bottom: 16px;
      box-shadow: 0 4px 12px rgba(0,0,0,0.15);
    }
    table {
      width: 100%;
      border-collapse: collapse;
      text-align: left;
      font-size: 12px;
      white-space: nowrap;
    }
    th, td {
      padding: 8px 12px;
      border-bottom: 1px solid var(--border);
    }
    th {
      background: var(--bg-panel);
      color: var(--text-muted);
      font-weight: 600;
      position: sticky;
      top: 0;
      z-index: 2;
      cursor: pointer;
      user-select: none;
      transition: color 0.15s;
    }
    th:hover {
      color: var(--accent);
    }
    th .sort-icon {
      font-size: 10px;
      margin-left: 4px;
      color: var(--border-light);
    }
    th.sorted .sort-icon {
      color: var(--accent);
    }
    tbody tr:hover {
      background: var(--bg-hover);
    }

    /* 表格数据微样式 */
    .font-mono {
      font-family: var(--font-mono);
    }
    .medal-tag {
      display: inline-flex;
      align-items: center;
      gap: 4px;
      padding: 2px 6px;
      border-radius: 4px;
      font-size: 11px;
      font-weight: 700;
    }
    .medal-gold {
      background: rgba(245, 166, 35, 0.18);
      color: #f5a623;
      border: 1px solid rgba(245, 166, 35, 0.4);
    }
    .medal-silver {
      background: rgba(160, 174, 192, 0.18);
      color: #cbd5e0;
      border: 1px solid rgba(160, 174, 192, 0.4);
    }
    .medal-bronze {
      background: rgba(205, 127, 50, 0.18);
      color: #e2a76f;
      border: 1px solid rgba(205, 127, 50, 0.4);
    }
    .badge-primary {
      font-size: 10px;
      padding: 1px 4px;
      border-radius: 3px;
      background: var(--signal-dim);
      color: var(--signal);
      border: 1px solid rgba(126, 217, 87, 0.3);
      font-weight: 600;
    }
    .badge-secondary {
      font-size: 10px;
      padding: 1px 4px;
      border-radius: 3px;
      background: var(--bg-panel);
      color: var(--text-muted);
      border: 1px solid var(--border);
    }

    /* 误差冷暖渐变色标签 */
    .err-tag {
      display: inline-block;
      padding: 1px 6px;
      border-radius: 4px;
      font-family: var(--font-mono);
      font-size: 11px;
      font-weight: 600;
    }
    .err-zero {
      background: var(--signal-dim);
      color: var(--signal);
    }
    .err-warm {
      background: rgba(245, 166, 35, 0.18);
      color: #f5a623;
    }
    .err-hot {
      background: rgba(255, 92, 92, 0.2);
      color: #ff5c5c;
    }
    .err-cold {
      background: rgba(78, 168, 222, 0.2);
      color: #4ea8de;
    }

    .status-ok {
      color: var(--signal);
      font-weight: bold;
    }
    .status-err {
      color: var(--warm-red);
      font-weight: bold;
    }

    /* 分页与底部控制栏 */
    .pagination-bar {
      display: flex;
      justify-content: space-between;
      align-items: center;
      padding: 8px 4px;
      flex-wrap: wrap;
      gap: 12px;
    }
    .pagination-left {
      font-size: 12px;
      color: var(--text-muted);
    }
    .pagination-controls {
      display: flex;
      align-items: center;
      gap: 6px;
    }

    /* 打印专属区域与样式 */
    .print-header {
      display: none;
    }

    @media print {
      @page {
        size: A4 landscape;
        margin: 10mm 8mm 10mm 8mm;
      }
      body {
        background: #ffffff !important;
        color: #000000 !important;
        padding: 0 !important;
        font-size: 8.5pt !important;
        line-height: 1.2 !important;
      }
      /* 隐藏所有界面交互噪音 */
      header, .nav-tabs, .stats-bar, .quick-chips-row, .filter-panel, .pagination-bar, .no-print, .btn {
        display: none !important;
      }
      .print-header {
        display: block !important;
        margin-bottom: 8px;
        padding-bottom: 4px;
        border-bottom: 1.5pt solid #222;
      }
      .print-header h2 {
        font-size: 14pt;
        font-weight: bold;
        color: #000;
      }
      .print-header .meta {
        font-size: 8pt;
        color: #555;
        margin-top: 2px;
      }
      .table-container {
        border: none !important;
        box-shadow: none !important;
        background: transparent !important;
        overflow: visible !important;
      }
      table {
        width: 100% !important;
        border-collapse: collapse !important;
        font-size: 8pt !important;
        page-break-inside: auto !important;
      }
      thead {
        display: table-header-group !important; /* 关键：每页顶端重复打印表头 */
      }
      tr {
        page-break-inside: avoid !important; /* 关键：防单行拆分 */
        page-break-after: auto !important;
      }
      th, td {
        border: 0.5pt solid #777 !important;
        padding: 3pt 4pt !important;
        color: #000 !important;
        background: transparent !important;
        white-space: normal !important;
      }
      th {
        background-color: #f2f2f2 !important;
        font-weight: bold !important;
        -webkit-print-color-adjust: exact !important;
        print-color-adjust: exact !important;
      }
      .medal-tag, .badge-primary, .badge-secondary, .err-tag {
        background: transparent !important;
        border: none !important;
        color: #000 !important;
        padding: 0 !important;
        font-weight: bold !important;
      }
    }
  </style>
</head>
<body>

  <!-- 打印页眉 (仅打印可见) -->
  <div class="print-header">
    <h2 id="printTitle">DCDC 分压黄金解速查手册</h2>
    <div class="meta" id="printMeta">生成于 HW_clac 设计工具 · A4 工程打印版</div>
  </div>

  <!-- 网页顶栏 -->
  <header class="no-print">
    <div class="header-left">
      <span class="logo-badge">HW_CLAC</span>
      <div class="header-title">
        <h1>DCDC 硬件设计分压速查与测试序列工作台</h1>
        <p>支持筛选、查询、排序、导出与 A4 打印优化 · 覆盖全量 17 芯片基准 × 22 电压 × 971 衍生值</p>
      </div>
    </div>
    <div class="header-actions">
      <button class="btn btn-primary" onclick="window.printTable()">
        <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="6 9 6 2 18 2 18 9"></polyline><path d="M6 18H4a2 2 0 0 1-2-2v-5a2 2 0 0 1 2-2h16a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2h-2"></path><rect x="6" y="14" width="12" height="8"></rect></svg>
        🖨️ 打印表格 / 存为 PDF
      </button>
      <button class="btn" onclick="toggleTheme()">🌓 浅色/深色</button>
      <button class="btn" onclick="resetCurrentFilters()">🔄 重置筛选</button>
    </div>
  </header>

  <!-- 选项卡切换 -->
  <div class="nav-tabs no-print">
    <button class="tab-btn active" id="tabBtnGolden" onclick="switchTab('golden')">
      🥇 DCDC 分压黄金解速查表 <span class="tab-badge" id="tabCountGolden">344</span>
    </button>
    <button class="tab-btn" id="tabBtnDerived" onclick="switchTab('derived')">
      🧪 DCDC 衍生 RT 测试序列 <span class="tab-badge" id="tabCountDerived">971</span>
    </button>
  </div>

  <!-- ==================== TAB 1: 黄金解速查表 ==================== -->
  <div id="sectionGolden">
    <!-- 统计卡片 -->
    <div class="stats-bar no-print">
      <div class="stat-card">
        <div class="label">覆盖场景数</div>
        <div class="value" id="goldStatScenes">172</div>
      </div>
      <div class="stat-card">
        <div class="label">🥇 金牌场景 (免校准)</div>
        <div class="value" style="color:var(--gold)" id="goldStatGold">75</div>
      </div>
      <div class="stat-card">
        <div class="label">🥈 银牌场景 (≤0.5%)</div>
        <div class="value" style="color:var(--silver)" id="goldStatSilver">80</div>
      </div>
      <div class="stat-card">
        <div class="label">🥉 铜牌场景 (≤1.0%)</div>
        <div class="value" style="color:var(--bronze)" id="goldStatBronze">17</div>
      </div>
      <div class="stat-card">
        <div class="label">当前匹配记录</div>
        <div class="value" style="color:var(--accent)" id="goldStatCurrent">344</div>
      </div>
    </div>

    <!-- 快捷胶囊 -->
    <div class="quick-chips-row no-print">
      <span class="chips-title">常用 Vout:</span>
      <span class="chip active" onclick="setGoldenVoutChip(this, 'ALL')">全部</span>
      <span class="chip" onclick="setGoldenVoutChip(this, '0.9')">0.9V</span>
      <span class="chip" onclick="setGoldenVoutChip(this, '1.0')">1.0V</span>
      <span class="chip" onclick="setGoldenVoutChip(this, '1.05')">1.05V</span>
      <span class="chip" onclick="setGoldenVoutChip(this, '1.2')">1.2V</span>
      <span class="chip" onclick="setGoldenVoutChip(this, '1.5')">1.5V</span>
      <span class="chip" onclick="setGoldenVoutChip(this, '1.8')">1.8V</span>
      <span class="chip" onclick="setGoldenVoutChip(this, '2.5')">2.5V</span>
      <span class="chip" onclick="setGoldenVoutChip(this, '3.3')">3.3V</span>
      <span class="chip" onclick="setGoldenVoutChip(this, '5.0')">5.0V</span>
      <span class="chip" onclick="setGoldenVoutChip(this, '12.0')">12V</span>
      <span class="chip" onclick="setGoldenVoutChip(this, '24.0')">24V</span>
    </div>

    <!-- 筛选面板 -->
    <div class="filter-panel no-print">
      <div class="filter-group search-group">
        <label>🔍 全文即时检索 (场景 / 阻值 / 构成方式 / 芯片)</label>
        <input type="text" id="goldSearch" placeholder="例如：3.3V 0.6V 或 10k 并联" oninput="applyGoldenFilters()">
      </div>
      <div class="filter-group">
        <label>输出 Vout</label>
        <select id="goldFilterVout" onchange="applyGoldenFilters()">
          <option value="ALL">全部 Vout</option>
        </select>
      </div>
      <div class="filter-group">
        <label>基准 VFB</label>
        <select id="goldFilterVfb" onchange="applyGoldenFilters()">
          <option value="ALL">全部 VFB</option>
        </select>
      </div>
      <div class="filter-group">
        <label>奖牌等级</label>
        <select id="goldFilterMedal" onchange="applyGoldenFilters()">
          <option value="ALL">全部奖牌</option>
          <option value="gold">🥇 仅金牌 (0% 误差最优)</option>
          <option value="silver">🥈 仅银牌 (≤0.5%)</option>
          <option value="bronze">🥉 仅铜牌 (≤1.0%)</option>
        </select>
      </div>
      <div class="filter-group">
        <label>推荐层级</label>
        <select id="goldFilterRank" onchange="applyGoldenFilters()">
          <option value="ALL">全部解 (首选+备选)</option>
          <option value="1">仅看首选 (TOP 1)</option>
          <option value="2">仅看备选 (TOP 2)</option>
        </select>
      </div>
      <div class="filter-group">
        <label>RB 阻值</label>
        <select id="goldFilterRb" onchange="applyGoldenFilters()">
          <option value="ALL">全部 RB</option>
        </select>
      </div>
      <div class="filter-group">
        <label>RT 构成</label>
        <select id="goldFilterMethod" onchange="applyGoldenFilters()">
          <option value="ALL">全部构成</option>
          <option value="单颗">单颗电阻</option>
          <option value="串联">两颗串联</option>
          <option value="并联">两颗并联</option>
        </select>
      </div>
      <div class="filter-group">
        <label>误差范围</label>
        <select id="goldFilterErr" onchange="applyGoldenFilters()">
          <option value="ALL">全部误差</option>
          <option value="ZERO">0% 完美绝对精确</option>
          <option value="0.1">|误差| ≤ 0.1%</option>
          <option value="0.2">|误差| ≤ 0.2%</option>
          <option value="0.5">|误差| ≤ 0.5%</option>
        </select>
      </div>
    </div>

    <!-- 表格 -->
    <div class="table-container">
      <table id="tableGolden">
        <thead>
          <tr>
            <th onclick="sortGolden('vout')">目标输出电压 Vout<span class="sort-icon">▲▼</span></th>
            <th onclick="sortGolden('vfb')">芯片反馈基准 VFB<span class="sort-icon">▲▼</span></th>
            <th onclick="sortGolden('k')">分压比 K (RT÷RB)<span class="sort-icon">▲▼</span></th>
            <th onclick="sortGolden('medal')">奖牌等级<span class="sort-icon">▲▼</span></th>
            <th onclick="sortGolden('rank')">推荐顺序<span class="sort-icon">▲▼</span></th>
            <th onclick="sortGolden('rt')">上偏置 RT 贴片配方<span class="sort-icon">▲▼</span></th>
            <th onclick="sortGolden('rb')">下偏置 RB 阻值<span class="sort-icon">▲▼</span></th>
            <th onclick="sortGolden('actual_vout')">实际输出电压<span class="sort-icon">▲▼</span></th>
            <th onclick="sortGolden('error_percent')">输出误差<span class="sort-icon">▲▼</span></th>
            <th onclick="sortGolden('current_str')">分压回路电流<span class="sort-icon">▲▼</span></th>
            <th onclick="sortGolden('score')">综合评分<span class="sort-icon">▲▼</span></th>
          </tr>
        </thead>
        <tbody id="tbodyGolden">
          <!-- JS 动态渲染 -->
        </tbody>
      </table>
    </div>

    <!-- 黄金解分页栏 -->
    <div class="pagination-bar no-print">
      <div class="pagination-left" id="goldPageInfo">显示 1 - 25 / 共 344 条</div>
      <div class="pagination-controls">
        <label>每页显示：</label>
        <select id="goldPageSize" onchange="changeGoldPageSize(this.value)">
          <option value="25">25 条</option>
          <option value="50">50 条</option>
          <option value="100">100 条</option>
          <option value="ALL">全部显示 (适合整表查看)</option>
        </select>
        <button class="btn" onclick="prevGoldPage()">上一页</button>
        <span id="goldCurrentPage" style="font-weight: bold; margin: 0 4px;">1</span>
        <button class="btn" onclick="nextGoldPage()">下一页</button>
      </div>
    </div>
  </div>


  <!-- ==================== TAB 2: DCDC 衍生 RT 测试序列 ==================== -->
  <div id="sectionDerived" style="display:none;">
    <!-- 统计卡片 -->
    <div class="stats-bar no-print">
      <div class="stat-card">
        <div class="label">全量衍生 RT</div>
        <div class="value" id="derivedStatTotal">971</div>
      </div>
      <div class="stat-card">
        <div class="label">E6+E24@1% 有解</div>
        <div class="value status-ok" id="derivedStatSol">949 (97.7%)</div>
      </div>
      <div class="stat-card">
        <div class="label">可拆解域内覆盖率</div>
        <div class="value status-ok">100%</div>
      </div>
      <div class="stat-card">
        <div class="label">超限无解 (RT>1000k)</div>
        <div class="value" style="color:var(--text-muted)">22 (2.3%)</div>
      </div>
      <div class="stat-card">
        <div class="label">当前匹配记录</div>
        <div class="value" style="color:var(--accent)" id="derivedStatCurrent">971</div>
      </div>
    </div>

    <!-- 快捷胶囊 -->
    <div class="quick-chips-row no-print">
      <span class="chips-title">快捷预设:</span>
      <span class="chip active" onclick="setDerivedFilterPreset(this, 'ALL')">全部 971 项</span>
      <span class="chip" onclick="setDerivedFilterPreset(this, 'UI_PICKS')">UI 精选 14 项</span>
      <span class="chip" onclick="setDerivedFilterPreset(this, 'SOL')">仅看有解 (949项)</span>
      <span class="chip" onclick="setDerivedFilterPreset(this, 'UNSOL')">仅看超限无解 (22项)</span>
      <span class="chip" onclick="setDerivedFilterPreset(this, 'ZERO')">0% 绝对精确</span>
      <span class="chip" onclick="setDerivedFilterPreset(this, 'SINGLE')">仅看单颗贴片</span>
      <span class="chip" onclick="setDerivedFilterPreset(this, 'K_LOW')">小 K (&lt;1)</span>
      <span class="chip" onclick="setDerivedFilterPreset(this, 'K_HIGH')">大 K (&ge;8)</span>
    </div>

    <!-- 筛选面板 -->
    <div class="filter-panel no-print">
      <div class="filter-group search-group">
        <label>🔍 全文即时检索 (RT / 场景 / 芯片型号如 MP1584 / 构成方式 / 阻值)</label>
        <input type="text" id="derivedSearch" placeholder="例如：MP1584 或 733.333 或 10k 并联" oninput="applyDerivedFilters()">
      </div>
      <div class="filter-group">
        <label>输出 Vout</label>
        <select id="derivedFilterVout" onchange="applyDerivedFilters()">
          <option value="ALL">全部 Vout</option>
        </select>
      </div>
      <div class="filter-group">
        <label>基准 VFB / 芯片</label>
        <select id="derivedFilterVfb" onchange="applyDerivedFilters()">
          <option value="ALL">全部 VFB / 芯片</option>
        </select>
      </div>
      <div class="filter-group">
        <label>RB 阻值</label>
        <select id="derivedFilterRb" onchange="applyDerivedFilters()">
          <option value="ALL">全部 RB</option>
          <option value="10">10k</option>
          <option value="22">22k</option>
          <option value="47">47k</option>
          <option value="100">100k</option>
        </select>
      </div>
      <div class="filter-group">
        <label>可行性状态</label>
        <select id="derivedFilterSol" onchange="applyDerivedFilters()">
          <option value="ALL">全部状态</option>
          <option value="SOL">✓ 默认口径有解</option>
          <option value="UNSOL">✗ 超限无解 (RT&gt;1000k)</option>
        </select>
      </div>
      <div class="filter-group">
        <label>构成方式</label>
        <select id="derivedFilterMethod" onchange="applyDerivedFilters()">
          <option value="ALL">全部构成</option>
          <option value="单个电阻">单个电阻</option>
          <option value="串联">两颗串联</option>
          <option value="并联">两颗并联</option>
          <option value="无解">无解</option>
        </select>
      </div>
      <div class="filter-group">
        <label>K 比率区间</label>
        <select id="derivedFilterKRange" onchange="applyDerivedFilters()">
          <option value="ALL">全部 K</option>
          <option value="K_LT_1">小 K (&lt; 1)</option>
          <option value="K_1_3">中 K (1 ~ 3)</option>
          <option value="K_3_8">较高 K (3 ~ 8)</option>
          <option value="K_GTE_8">大 K (&ge; 8)</option>
        </select>
      </div>
    </div>

    <!-- 表格 -->
    <div class="table-container">
      <table id="tableDerived">
        <thead>
          <tr>
            <th onclick="sortDerived('rt')">目标阻值 RT (kΩ)<span class="sort-icon">▲▼</span></th>
            <th onclick="sortDerived('vout')">目标输出电压 Vout<span class="sort-icon">▲▼</span></th>
            <th onclick="sortDerived('vfb')">芯片反馈基准 VFB<span class="sort-icon">▲▼</span></th>
            <th onclick="sortDerived('vfb_note')">芯片代表型号<span class="sort-icon">▲▼</span></th>
            <th onclick="sortDerived('k')">分压比 K (RT÷RB)<span class="sort-icon">▲▼</span></th>
            <th onclick="sortDerived('rb')">下偏置 RB 阻值<span class="sort-icon">▲▼</span></th>
            <th onclick="sortDerived('sol_e6e24_1pct')">可拆解状态 (E6+E24@1%)<span class="sort-icon">▲▼</span></th>
            <th onclick="sortDerived('top_method')">最优贴片构成<span class="sort-icon">▲▼</span></th>
            <th onclick="sortDerived('top_parts_str')">最优拆解贴片配方<span class="sort-icon">▲▼</span></th>
            <th onclick="sortDerived('top_err_pct')">拆解误差<span class="sort-icon">▲▼</span></th>
          </tr>
        </thead>
        <tbody id="tbodyDerived">
          <!-- JS 动态渲染 -->
        </tbody>
      </table>
    </div>

    <!-- 衍生序列分页栏 -->
    <div class="pagination-bar no-print">
      <div class="pagination-left" id="derivedPageInfo">显示 1 - 25 / 共 971 条</div>
      <div class="pagination-controls">
        <label>每页显示：</label>
        <select id="derivedPageSize" onchange="changeDerivedPageSize(this.value)">
          <option value="25">25 条</option>
          <option value="50">50 条</option>
          <option value="100">100 条</option>
          <option value="ALL">全部显示 (适合整表查看与打印)</option>
        </select>
        <button class="btn" onclick="prevDerivedPage()">上一页</button>
        <span id="derivedCurrentPage" style="font-weight: bold; margin: 0 4px;">1</span>
        <button class="btn" onclick="nextDerivedPage()">下一页</button>
      </div>
    </div>
  </div>

  <!-- 内嵌全量 JSON 数据 -->
  <script>
    const RAW_GOLDEN = __RAW_GOLDEN_JSON__;
    const RAW_DERIVED = __RAW_DERIVED_JSON__;

    // 当前 Tab
    let currentTab = 'golden';

    // 状态管理：黄金解
    let goldenFiltered = [...RAW_GOLDEN.entries];
    let goldenSortCol = 'score';
    let goldenSortAsc = false;
    let goldenPage = 1;
    let goldenPageSize = 25;

    // 状态管理：衍生 RT
    let derivedFiltered = [...RAW_DERIVED.entries];
    // 为 derived 添加派生字段便于检索和排序
    derivedFiltered.forEach(item => {
      item.scene = `${item.vout}V @ ${item.vfb}V`;
      item.top_parts_str = (item.top_parts && item.top_parts.length) 
        ? item.top_parts.map(v => v.toString()).join(item.top_method === '并联' ? ' ‖ ' : (item.top_method === '串联' ? ' + ' : ''))
        : '—';
    });
    let derivedSortCol = 'rt';
    let derivedSortAsc = true;
    let derivedPage = 1;
    let derivedPageSize = 25;

    // 页面初始化
    window.addEventListener('DOMContentLoaded', () => {
      // 从 URL hash 读取 tab，如 #derived
      const hash = window.location.hash.replace('#', '');
      if (hash === 'derived' || hash === 'rt') {
        switchTab('derived');
      } else {
        switchTab('golden');
      }

      initGoldenDropdowns();
      initDerivedDropdowns();

      applyGoldenFilters();
      applyDerivedFilters();
    });

    // 切换 Tab
    function switchTab(tab) {
      currentTab = tab;
      const tabG = document.getElementById('tabBtnGolden');
      const tabD = document.getElementById('tabBtnDerived');
      const secG = document.getElementById('sectionGolden');
      const secD = document.getElementById('sectionDerived');
      const printTitle = document.getElementById('printTitle');

      if (tab === 'golden') {
        tabG.classList.add('active');
        tabD.classList.remove('active');
        secG.style.display = 'block';
        secD.style.display = 'none';
        printTitle.innerText = 'DCDC 分压黄金解速查手册 (奖牌制)';
        window.location.hash = 'golden';
      } else {
        tabD.classList.add('active');
        tabG.classList.remove('active');
        secD.style.display = 'block';
        secG.style.display = 'none';
        printTitle.innerText = 'DCDC 衍生 RT 测试序列清单 (971项)';
        window.location.hash = 'derived';
      }
    }

    // 浅色/深色模式切换
    function toggleTheme() {
      document.body.classList.toggle('light-theme');
    }

    // ==================== 黄金解逻辑 ====================
    function initGoldenDropdowns() {
      const voutSel = document.getElementById('goldFilterVout');
      const vfbSel = document.getElementById('goldFilterVfb');
      const rbSel = document.getElementById('goldFilterRb');

      // Vout 下拉
      RAW_GOLDEN.vouts.forEach(v => {
        const opt = document.createElement('option');
        opt.value = v.toString();
        opt.innerText = `${v}V`;
        voutSel.appendChild(opt);
      });

      // VFB 下拉
      RAW_GOLDEN.vfbs.forEach(v => {
        const opt = document.createElement('option');
        opt.value = v.toString();
        opt.innerText = `${v}V`;
        vfbSel.appendChild(opt);
      });

      // RB 下拉：提取出现过的 RB
      const rbs = Array.from(new Set(RAW_GOLDEN.entries.map(e => e.rb))).sort((a,b) => a - b);
      rbs.forEach(rb => {
        const opt = document.createElement('option');
        opt.value = rb.toString();
        opt.innerText = `${rb}kΩ`;
        rbSel.appendChild(opt);
      });
    }

    function setGoldenVoutChip(el, vout) {
      document.querySelectorAll('#sectionGolden .quick-chips-row .chip').forEach(c => c.classList.remove('active'));
      el.classList.add('active');
      document.getElementById('goldFilterVout').value = vout;
      applyGoldenFilters();
    }

    function applyGoldenFilters() {
      const q = document.getElementById('goldSearch').value.trim().toLowerCase();
      const vout = document.getElementById('goldFilterVout').value;
      const vfb = document.getElementById('goldFilterVfb').value;
      const medal = document.getElementById('goldFilterMedal').value;
      const rank = document.getElementById('goldFilterRank').value;
      const rb = document.getElementById('goldFilterRb').value;
      const method = document.getElementById('goldFilterMethod').value;
      const err = document.getElementById('goldFilterErr').value;

      const keywords = q ? q.split(/\s+/).filter(Boolean) : [];

      goldenFiltered = RAW_GOLDEN.entries.filter(item => {
        if (vout !== 'ALL' && Math.abs(item.vout - parseFloat(vout)) > 1e-6) return false;
        if (vfb !== 'ALL' && Math.abs(item.vfb - parseFloat(vfb)) > 1e-6) return false;
        if (medal !== 'ALL' && item.medal !== medal) return false;
        if (rank !== 'ALL' && item.rank.toString() !== rank) return false;
        if (rb !== 'ALL' && Math.abs(item.rb - parseFloat(rb)) > 1e-6) return false;
        if (method !== 'ALL' && item.rt_method !== method) return false;

        if (err === 'ZERO' && Math.abs(item.error_percent) > 1e-9) return false;
        if (err === '0.1' && Math.abs(item.error_percent) > 0.1) return false;
        if (err === '0.2' && Math.abs(item.error_percent) > 0.2) return false;
        if (err === '0.5' && Math.abs(item.error_percent) > 0.5) return false;

        if (keywords.length > 0) {
          const text = `${item.scene} ${item.k} ${item.medal_label} ${item.rt_desc} ${item.rb}k ${item.actual_vout}V ${item.error_percent}% ${item.current_str} ${item.score}`.toLowerCase();
          for (const kw of keywords) {
            if (!text.includes(kw)) return false;
          }
        }
        return true;
      });

      // 排序
      sortGoldenData();
      goldenPage = 1;
      renderGoldenTable();
      updateGoldenStats();
    }

    function sortGolden(col) {
      if (goldenSortCol === col) {
        goldenSortAsc = !goldenSortAsc;
      } else {
        goldenSortCol = col;
        goldenSortAsc = (col === 'score' || col === 'actual_vout') ? false : true;
      }
      sortGoldenData();
      renderGoldenTable();
    }

    function sortGoldenData() {
      goldenFiltered.sort((a, b) => {
        let vA = a[goldenSortCol];
        let vB = b[goldenSortCol];
        if (goldenSortCol === 'medal') {
          const rankMap = { 'gold': 0, 'silver': 1, 'bronze': 2 };
          vA = rankMap[a.medal];
          vB = rankMap[b.medal];
        }
        if (typeof vA === 'string') {
          return goldenSortAsc ? vA.localeCompare(vB) : vB.localeCompare(vA);
        }
        return goldenSortAsc ? (vA - vB) : (vB - vA);
      });
    }

    function renderGoldenTable() {
      const tbody = document.getElementById('tbodyGolden');
      tbody.innerHTML = '';

      const total = goldenFiltered.length;
      const size = goldenPageSize === 'ALL' ? total : parseInt(goldenPageSize, 10);
      const start = (goldenPage - 1) * size;
      const end = goldenPageSize === 'ALL' ? total : Math.min(start + size, total);
      const rows = goldenFiltered.slice(start, end);

      if (rows.length === 0) {
        tbody.innerHTML = '<tr><td colspan="11" style="text-align:center;padding:24px;color:var(--text-muted)">没有匹配的黄金解记录，请调整筛选条件</td></tr>';
      } else {
        rows.forEach(item => {
          const tr = document.createElement('tr');

          // 奖牌样式
          const medalCls = item.medal === 'gold' ? 'medal-gold' : (item.medal === 'silver' ? 'medal-silver' : 'medal-bronze');
          // 误差色彩逻辑
          let errCls = 'err-warm';
          if (Math.abs(item.error_percent) < 0.0001) errCls = 'err-zero';
          else if (item.error_percent > 0.5) errCls = 'err-hot';
          else if (item.error_percent < 0) errCls = 'err-cold';

          // 推荐顺序 Badge
          const rankBadge = item.is_primary ? '<span class="badge-primary">首选</span>' : '<span class="badge-secondary">备选</span>';

          tr.innerHTML = `
            <td class="font-mono" style="font-weight:700">${item.vout}V</td>
            <td class="font-mono">${item.vfb}V</td>
            <td class="font-mono">${item.k.toFixed(4).replace(/\.?0+$/, '')}</td>
            <td><span class="medal-tag ${medalCls}">${item.medal_label}</span></td>
            <td>${rankBadge}</td>
            <td class="font-mono"><strong>${item.rt_fmt}k</strong> (${partsToStr(item.rt_parts, item.rt_method)} ${item.rt_method})</td>
            <td class="font-mono">${item.rb_fmt}k</td>
            <td class="font-mono">${item.actual_vout.toFixed(4)}V</td>
            <td><span class="err-tag ${errCls}">${(item.error_percent >= 0 ? '+' : '') + item.error_percent.toFixed(3)}%</span></td>
            <td class="font-mono">${item.current_str}</td>
            <td class="font-mono" style="font-weight:700;color:var(--accent)">${item.score.toFixed(1)}</td>
          `;
          tbody.appendChild(tr);
        });
      }

      // 更新分页信息
      const pageInfo = document.getElementById('goldPageInfo');
      const curPageSpan = document.getElementById('goldCurrentPage');
      if (total === 0) {
        pageInfo.innerText = '共 0 条记录';
        curPageSpan.innerText = '0 / 0';
      } else {
        pageInfo.innerText = `显示 ${start + 1} - ${end} / 共 ${total} 条 (总全量 ${RAW_GOLDEN.entries.length})`;
        const maxPage = goldenPageSize === 'ALL' ? 1 : Math.ceil(total / size);
        curPageSpan.innerText = `${goldenPage} / ${maxPage}`;
      }
    }

    function partsToStr(parts, method) {
      if (!parts || !parts.length) return '';
      const sep = method === '并联' ? '‖' : '+';
      return parts.map(v => v.toString()).join(sep);
    }

    function updateGoldenStats() {
      document.getElementById('goldStatCurrent').innerText = goldenFiltered.length;
    }

    function changeGoldPageSize(val) {
      goldenPageSize = val;
      goldenPage = 1;
      renderGoldenTable();
    }
    function prevGoldPage() {
      if (goldenPage > 1) {
        goldenPage--;
        renderGoldenTable();
      }
    }
    function nextGoldPage() {
      const size = goldenPageSize === 'ALL' ? goldenFiltered.length : parseInt(goldenPageSize, 10);
      const maxPage = Math.ceil(goldenFiltered.length / size);
      if (goldenPage < maxPage) {
        goldenPage++;
        renderGoldenTable();
      }
    }


    // ==================== 衍生 RT 测试序列逻辑 ====================
    function initDerivedDropdowns() {
      const voutSel = document.getElementById('derivedFilterVout');
      const vfbSel = document.getElementById('derivedFilterVfb');

      // Vout 下拉
      RAW_DERIVED.vouts.forEach(v => {
        const opt = document.createElement('option');
        opt.value = v.toString();
        opt.innerText = `${v}V`;
        voutSel.appendChild(opt);
      });

      // VFB 下拉
      RAW_DERIVED.vfbs.forEach(item => {
        const opt = document.createElement('option');
        opt.value = item.vfb.toString();
        opt.innerText = `${item.vfb}V (${item.note})`;
        vfbSel.appendChild(opt);
      });
    }

    function setDerivedFilterPreset(el, preset) {
      document.querySelectorAll('#sectionDerived .quick-chips-row .chip').forEach(c => c.classList.remove('active'));
      el.classList.add('active');

      // 重置所有筛选
      document.getElementById('derivedSearch').value = '';
      document.getElementById('derivedFilterVout').value = 'ALL';
      document.getElementById('derivedFilterVfb').value = 'ALL';
      document.getElementById('derivedFilterRb').value = 'ALL';
      document.getElementById('derivedFilterSol').value = 'ALL';
      document.getElementById('derivedFilterMethod').value = 'ALL';
      document.getElementById('derivedFilterKRange').value = 'ALL';

      if (preset === 'UI_PICKS') {
        const uiPickRts = new Set(RAW_DERIVED.ui_picks.map(p => p.rt));
        derivedFiltered = RAW_DERIVED.entries.filter(e => uiPickRts.has(e.rt));
        derivedSortCol = 'k';
        derivedSortAsc = true;
        sortDerivedData();
        derivedPage = 1;
        renderDerivedTable();
        document.getElementById('derivedStatCurrent').innerText = derivedFiltered.length;
        return;
      } else if (preset === 'SOL') {
        document.getElementById('derivedFilterSol').value = 'SOL';
      } else if (preset === 'UNSOL') {
        document.getElementById('derivedFilterSol').value = 'UNSOL';
      } else if (preset === 'ZERO') {
        document.getElementById('derivedSearch').value = '0.000';
      } else if (preset === 'SINGLE') {
        document.getElementById('derivedFilterMethod').value = '单个电阻';
      } else if (preset === 'K_LOW') {
        document.getElementById('derivedFilterKRange').value = 'K_LT_1';
      } else if (preset === 'K_HIGH') {
        document.getElementById('derivedFilterKRange').value = 'K_GTE_8';
      }

      applyDerivedFilters();
    }

    function applyDerivedFilters() {
      const q = document.getElementById('derivedSearch').value.trim().toLowerCase();
      const vout = document.getElementById('derivedFilterVout').value;
      const vfb = document.getElementById('derivedFilterVfb').value;
      const rb = document.getElementById('derivedFilterRb').value;
      const sol = document.getElementById('derivedFilterSol').value;
      const method = document.getElementById('derivedFilterMethod').value;
      const kRange = document.getElementById('derivedFilterKRange').value;

      const keywords = q ? q.split(/\s+/).filter(Boolean) : [];

      derivedFiltered = RAW_DERIVED.entries.filter(item => {
        if (vout !== 'ALL' && Math.abs(item.vout - parseFloat(vout)) > 1e-6) return false;
        if (vfb !== 'ALL' && Math.abs(item.vfb - parseFloat(vfb)) > 1e-6) return false;
        if (rb !== 'ALL' && Math.abs(item.rb - parseFloat(rb)) > 1e-6) return false;

        if (sol === 'SOL' && !item.sol_e6e24_1pct) return false;
        if (sol === 'UNSOL' && item.sol_e6e24_1pct) return false;

        if (method !== 'ALL' && item.top_method !== method) return false;

        if (kRange === 'K_LT_1' && item.k >= 1.0) return false;
        if (kRange === 'K_1_3' && (item.k < 1.0 || item.k >= 3.0)) return false;
        if (kRange === 'K_3_8' && (item.k < 3.0 || item.k >= 8.0)) return false;
        if (kRange === 'K_GTE_8' && item.k < 8.0) return false;

        if (keywords.length > 0) {
          const text = `${item.rt} ${item.scene} ${item.vfb_note} ${item.k} ${item.rb}k ${item.top_method} ${item.top_parts_str} ${item.top_err_pct}%`.toLowerCase();
          for (const kw of keywords) {
            if (!text.includes(kw)) return false;
          }
        }
        return true;
      });

      sortDerivedData();
      derivedPage = 1;
      renderDerivedTable();
      document.getElementById('derivedStatCurrent').innerText = derivedFiltered.length;
    }

    function sortDerived(col) {
      if (derivedSortCol === col) {
        derivedSortAsc = !derivedSortAsc;
      } else {
        derivedSortCol = col;
        derivedSortAsc = true;
      }
      sortDerivedData();
      renderDerivedTable();
    }

    function sortDerivedData() {
      derivedFiltered.sort((a, b) => {
        let vA = a[derivedSortCol];
        let vB = b[derivedSortCol];
        if (typeof vA === 'string') {
          return derivedSortAsc ? vA.localeCompare(vB) : vB.localeCompare(vA);
        }
        return derivedSortAsc ? (vA - vB) : (vB - vA);
      });
    }

    function renderDerivedTable() {
      const tbody = document.getElementById('tbodyDerived');
      tbody.innerHTML = '';

      const total = derivedFiltered.length;
      const size = derivedPageSize === 'ALL' ? total : parseInt(derivedPageSize, 10);
      const start = (derivedPage - 1) * size;
      const end = derivedPageSize === 'ALL' ? total : Math.min(start + size, total);
      const rows = derivedFiltered.slice(start, end);

      if (rows.length === 0) {
        tbody.innerHTML = '<tr><td colspan="10" style="text-align:center;padding:24px;color:var(--text-muted)">没有匹配的衍生 RT 记录</td></tr>';
      } else {
        rows.forEach(item => {
          const tr = document.createElement('tr');

          // 可行性标识
          const solIcon = item.sol_e6e24_1pct ? '<span class="status-ok">✓ 有解</span>' : '<span class="status-err">✗ 超限</span>';
          
          // 误差标签
          let errTag = '—';
          if (item.top_err_pct !== null && item.sol_e6e24_1pct) {
            const errVal = item.top_err_pct;
            const cls = Math.abs(errVal) < 0.001 ? 'err-zero' : (errVal > 0.5 ? 'err-hot' : 'err-warm');
            errTag = `<span class="err-tag ${cls}">${errVal.toFixed(3)}%</span>`;
          }

          tr.innerHTML = `
            <td class="font-mono"><strong>${item.rt >= 100 ? item.rt.toFixed(1) : (item.rt >= 10 ? item.rt.toFixed(2) : item.rt.toFixed(4)).replace(/\.?0+$/, '')}</strong></td>
            <td class="font-mono" style="font-weight:700">${item.vout}V</td>
            <td class="font-mono">${item.vfb}V</td>
            <td><span style="color:var(--text-muted)">${item.vfb_note || '—'}</span></td>
            <td class="font-mono">${item.k.toFixed(4).replace(/\.?0+$/, '')}</td>
            <td class="font-mono">${item.rb}k</td>
            <td>${solIcon}</td>
            <td>${item.top_method || '—'}</td>
            <td class="font-mono"><strong>${item.top_parts_str}</strong></td>
            <td>${errTag}</td>
          `;
          tbody.appendChild(tr);
        });
      }

      // 更新分页信息
      const pageInfo = document.getElementById('derivedPageInfo');
      const curPageSpan = document.getElementById('derivedCurrentPage');
      if (total === 0) {
        pageInfo.innerText = '共 0 条记录';
        curPageSpan.innerText = '0 / 0';
      } else {
        pageInfo.innerText = `显示 ${start + 1} - ${end} / 共 ${total} 条 (总全量 ${RAW_DERIVED.entries.length})`;
        const maxPage = derivedPageSize === 'ALL' ? 1 : Math.ceil(total / size);
        curPageSpan.innerText = `${derivedPage} / ${maxPage}`;
      }
    }

    function changeDerivedPageSize(val) {
      derivedPageSize = val;
      derivedPage = 1;
      renderDerivedTable();
    }
    function prevDerivedPage() {
      if (derivedPage > 1) {
        derivedPage--;
        renderDerivedTable();
      }
    }
    function nextDerivedPage() {
      const size = derivedPageSize === 'ALL' ? derivedFiltered.length : parseInt(derivedPageSize, 10);
      const maxPage = Math.ceil(derivedFiltered.length / size);
      if (derivedPage < maxPage) {
        derivedPage++;
        renderDerivedTable();
      }
    }

    // 重置当前 Tab 的所有筛选
    function resetCurrentFilters() {
      if (currentTab === 'golden') {
        document.getElementById('goldSearch').value = '';
        document.getElementById('goldFilterVout').value = 'ALL';
        document.getElementById('goldFilterVfb').value = 'ALL';
        document.getElementById('goldFilterMedal').value = 'ALL';
        document.getElementById('goldFilterRank').value = 'ALL';
        document.getElementById('goldFilterRb').value = 'ALL';
        document.getElementById('goldFilterMethod').value = 'ALL';
        document.getElementById('goldFilterErr').value = 'ALL';
        document.querySelectorAll('#sectionGolden .quick-chips-row .chip').forEach(c => c.classList.remove('active'));
        document.querySelector('#sectionGolden .quick-chips-row .chip').classList.add('active');
        applyGoldenFilters();
      } else {
        document.getElementById('derivedSearch').value = '';
        document.getElementById('derivedFilterVout').value = 'ALL';
        document.getElementById('derivedFilterVfb').value = 'ALL';
        document.getElementById('derivedFilterRb').value = 'ALL';
        document.getElementById('derivedFilterSol').value = 'ALL';
        document.getElementById('derivedFilterMethod').value = 'ALL';
        document.getElementById('derivedFilterKRange').value = 'ALL';
        document.querySelectorAll('#sectionDerived .quick-chips-row .chip').forEach(c => c.classList.remove('active'));
        document.querySelector('#sectionDerived .quick-chips-row .chip').classList.add('active');
        applyDerivedFilters();
      }
    }

    // ==================== 专属打印处理 ====================
    let savedGoldPageSize = 25;
    let savedDerivedPageSize = 25;

    window.printTable = function() {
      // 准备打印元数据
      const printMeta = document.getElementById('printMeta');
      const now = new Date();
      const dateStr = `${now.getFullYear()}-${String(now.getMonth()+1).padStart(2,'0')}-${String(now.getDate()).padStart(2,'0')} ${String(now.getHours()).padStart(2,'0')}:${String(now.getMinutes()).padStart(2,'0')}`;
      
      if (currentTab === 'golden') {
        printMeta.innerText = `DCDC 分压黄金解速查 · 当前筛选包含 ${goldenFiltered.length} 条记录 · 打印时间：${dateStr} · 建议 A4 横向`;
      } else {
        printMeta.innerText = `DCDC 衍生 RT 测试序列 · 当前筛选包含 ${derivedFiltered.length} 条记录 · 打印时间：${dateStr} · 建议 A4 横向`;
      }

      window.print();
    };

    // 监听打印前事件：临时全量展开当前筛选，避免只打印第 1 页
    window.addEventListener('beforeprint', () => {
      savedGoldPageSize = goldenPageSize;
      savedDerivedPageSize = derivedPageSize;

      goldenPageSize = 'ALL';
      renderGoldenTable();

      derivedPageSize = 'ALL';
      renderDerivedTable();
    });

    // 监听打印后事件：恢复分页
    window.addEventListener('afterprint', () => {
      goldenPageSize = savedGoldPageSize;
      renderGoldenTable();

      derivedPageSize = savedDerivedPageSize;
      renderDerivedTable();
    });
  </script>
</body>
</html>
'''

# 替换内嵌 JSON 数据
html_content = HTML_TEMPLATE.replace(
    '__RAW_GOLDEN_JSON__', json.dumps(golden_data, ensure_ascii=False)
).replace(
    '__RAW_DERIVED_JSON__', json.dumps(derived_data, ensure_ascii=False)
)

# 写入三个 HTML 入口
out_unified = os.path.join(DOCS_DIR, "DCDC设计速查与测试序列-交互表格.html")
out_golden = os.path.join(DOCS_DIR, "黄金解速查表.html")
out_derived = os.path.join(DOCS_DIR, "DCDC衍生RT测试序列.html")

# 1. 主页面
with open(out_unified, "w", encoding="utf-8") as f:
    f.write(html_content)
print(f"已生成主集成表格: {out_unified}")

# 2. 黄金解速查表.html（默认打开 golden）
with open(out_golden, "w", encoding="utf-8") as f:
    f.write(html_content)
print(f"已生成独立速查表: {out_golden}")

# 3. DCDC衍生RT测试序列.html（默认打开 derived）
derived_html_content = html_content.replace(
    "switchTab('golden');", "switchTab('derived');"
)
with open(out_derived, "w", encoding="utf-8") as f:
    f.write(derived_html_content)
print(f"已生成独立测试序列: {out_derived}")

print("全部交互式 HTML 表格生成成功！")
