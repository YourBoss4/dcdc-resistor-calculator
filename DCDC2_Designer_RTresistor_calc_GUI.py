"""
DCDC 电阻设计器 V4.0 — 融合 HW_clac 统一算法核心与库存库
DCDC Resistor Designer V4.0 — Unified with HW_clac Core Engine & Inventory

Pure Python 3 standard library implementation (tkinter / ttk).
Directly powered by core/dcdc_core.py and core/inventory.py.
Supports live Chinese / English / Bilingual (中文 / EN / 双语) switching.
"""

from __future__ import annotations

import os
import re
import time
import unicodedata
import tkinter as tk
from tkinter import filedialog, font as tkfont, messagebox, ttk
from typing import Dict, List, Optional, Sequence, Tuple

from core import dcdc_core as dc
from core import inventory as inv


# Display cap to keep Treeview snappy on huge inventory searches
MAX_DISPLAY_RESULTS = 300

# Available inventory preset keys in display order
INVENTORY_KEYS: Tuple[str, ...] = (
    "R50W_E24_plus",
    "R100W_plus",
    "R50W_plus",
    "R50W_100W",
    "E24_values",
    "E96_values",
)

# Presentation-layer mapping only (internal method literals stay Chinese per HW_clac contract)
METHOD_EN: Dict[str, str] = {
    "单颗": "Single",
    "单个电阻": "Single",
    "串联": "Series",
    "并联": "Parallel",
    "三并": "3-Parallel",
}

METHOD_BI: Dict[str, str] = {
    "单颗": "单颗/1R",
    "单个电阻": "单颗/1R",
    "串联": "串联/Ser",
    "并联": "并联/Par",
    "三并": "三并/3P",
}


# =============================================================================
# Internationalization Dictionary (zh / en / bi)
# =============================================================================

TRANSLATIONS: Dict[str, Dict[str, str]] = {
    "zh": {
        "app_title": "DCDC 电阻设计器",
        "app_subtitle": "分压网络 · 阻值拆解 · K比例 · 逆推降本",
        "lang_zh": "中文",
        "lang_en": "EN",
        "lang_bi": "双语",
        "btn_about": "关于",
        "tab_dcdc": "DCDC 分压",
        "tab_dis": "元器件拆解",
        "tab_k": "K 比例设计",
        "tab_rev": "电阻逆推",
        "sec_schematic": "实时电路原理图",
        "sec_results": "计算结果",
        "sec_detail": "详情与说明",
        "btn_calc": "开始计算",
        "btn_copy": "复制选中",
        "btn_copy_all": "复制全部",
        "btn_export": "导出 TXT",
        "btn_clear": "清空",
        "lbl_vout": "目标输出 VOUT (V)",
        "lbl_vfb": "反馈基准 VFB (V)",
        "lbl_tol": "正误差上限 (+%)",
        "lbl_tol_hint": "负误差下界固定 -1%；设 0 为精确匹配",
        "lbl_rb_mode": "RB 取值模式",
        "rb_common": "常用5值 [4.7~100]",
        "rb_extended": "扩展 E6 [4~100]",
        "rb_inventory": "真实库存库",
        "lbl_inventory": "选择库存库",
        "lbl_custom_r": "自定义/补充阻值 (支持 4R7 / 2K2 / 470Ω / 10k)",
        "chk_prefer_par": "并联优先（预留 Cff 电容位不改板）",
        "lbl_target_r": "目标阻值 R (kΩ)",
        "lbl_precision_pct": "允许误差 (±%)",
        "lbl_series": "启用系列",
        "lbl_series_e6_full": "E6 (含1.5)",
        "lbl_k_target": "目标比例 K = R1 / R2",
        "lbl_k_mode": "求解模式",
        "k_basic": "基础 (多档位扩展)",
        "k_advanced": "高级 (串并组合/三并)",
        "chk_strict_k": "严格按目标 K（关闭多档位偏移）",
        "lbl_max_parts": "单侧最多颗数",
        "lbl_r_bounds": "R1 / R2 范围 (kΩ)",
        "lbl_forbidden": "禁用阻值 (逗号分隔)",
        "lbl_rev_note": "仅使用手动勾选系列，不自动升级；并联比上限 2000×",
        "kpi_total": "匹配方案",
        "kpi_best_err": "最优误差",
        "kpi_pick": "推荐配置",
        "col_idx": "#",
        "col_vout": "Vout (V)",
        "col_err_mv": "误差(mV)",
        "col_err_pct": "误差(%)",
        "col_rt": "RT (kΩ)",
        "col_rb": "RB (kΩ)",
        "col_method": "方式",
        "col_parts": "用料组合 (kΩ)",
        "col_actual_r": "实际(kΩ)",
        "col_delta_r": "ΔR(kΩ)",
        "col_k_tgt": "目标 K",
        "col_k_act": "实际 K",
        "col_r1": "R1 (kΩ)",
        "col_r2": "R2 (kΩ)",
        "col_series": "系列标签",
        "col_count": "颗数",
        "sch_idle_dcdc": "点击结果行实时预览电路",
        "sch_idle_generic": "运行计算并点击结果行查看原理图",
        "sch_formula_dcdc": "Vout = VFB × (1 + RT / RB)",
        "sch_formula_k": "K = R1 / R2",
        "sch_formula_single": "R = R1",
        "sch_formula_series": "R = R1 + R2",
        "sch_formula_parallel": "R = (R1 × R2) / (R1 + R2)",
        "sch_formula_parallel3": "1/R = 1/R1 + 1/R2 + 1/R3",
        "err_title": "输入错误",
        "warn_title": "提示",
        "info_title": "信息",
        "err_invalid_num": "请输入有效的数字。",
        "err_vout_lt_vfb": "VOUT 必须大于 VFB，且两者均为正数（无源分压物理约束）。",
        "err_no_series": "请至少勾选一个电阻系列（E6 / E12 / E24）。",
        "msg_no_results": "当前条件下未找到匹配方案，可尝试放宽容差或切换为“真实库存库”模式。",
        "msg_done": "计算完成：共 {total} 组（展示前 {shown} 组） | 耗时 {ms:.1f} ms",
        "msg_done_all": "计算完成：共 {total} 组方案 | 耗时 {ms:.1f} ms",
        "msg_ready": "就绪 · 算法核心与 HW_clac 完全一致 · 按 Enter 快速计算，Ctrl+S 导出报告",
        "msg_copied": "已复制到剪贴板。",
        "msg_nothing_copy": "没有可复制的内容。",
        "msg_exported": "已导出到: {path}",
        "msg_export_empty": "请先运行计算再导出结果。",
        "detail_dcdc": (
            "第 [{idx}] 组  |  {method} · {count} 颗  |  输出 {vout} V (目标 {target} V, {err_mv:+.2f} mV / {err_pct:+.3f}%)\n"
            "RT = {rt} kΩ ({expr})  |  RB = {rb} kΩ  |  RT/RB = {ratio:.4f}"
        ),
        "detail_dis": (
            "第 [{idx}] 组拆解  |  {method}  |  目标 {target} kΩ → 实际 {actual} kΩ\n"
            "偏差: {delta:+.4f} kΩ ({err_pct:+.3f}%)  |  {expr}"
        ),
        "detail_k_basic": (
            "第 [{idx}] 组比例  |  {direct}  |  目标档位 K = {k_tgt:.4f} → 实际 K = {k_act:.5f} (误差 {err_pct:+.3f}%)\n"
            "R1 = {r1} kΩ  |  R2 = {r2} kΩ"
        ),
        "detail_k_adv": (
            "第 [{idx}] 组高级 K  |  总颗数 {count}  |  实际 K = {k_act:.5f} (误差 {err_pct:+.3f}%)\n"
            "R1 = {r1} kΩ [{m1}: {e1}]  |  R2 = {r2} kΩ [{m2}: {e2}]"
        ),
        "detail_rev": (
            "第 [{idx}] 组逆推  |  {method} · [{tags}]  |  目标 {target} kΩ → 实际 {actual} kΩ\n"
            "偏差: {delta:+.4f} kΩ ({err_pct:+.3f}%)  |  {expr}"
        ),
        "tag_direct": "E24单颗直出",
        "tag_calc": "需组合/非标",
        "note_dcdc": "刻意设计：颗数最少 > 并联优先(不改PCB) > 零误差 > 正误差(过压裕量) > 负误差(下界-1%)；E6 分压不含 1.5。",
        "note_dis": "刻意设计：拆解使用完整 E6(含 1.5)，纯误差升序排序，同分时 单颗 < 并联 < 串联。",
        "note_k": "刻意设计：基础模式采用 [k-0.01, k, k+0.01, k+0.02, k+0.03] 多档位；高级模式支持 1/2/3 并延迟求解。",
        "note_rev": "刻意设计：仅使用手动勾选系列（不自动升级），支持同值组合（如 10∥10），并联比上限 2000×。",
        "export_hdr_dcdc": "DCDC 分压电阻计算结果",
        "export_hdr_dis": "元器件拆解计算结果",
        "export_hdr_k": "K 比例设计计算结果",
        "export_hdr_rev": "电阻逆推降本计算结果",
        "about_title": "关于",
        "about_body": (
            "DCDC 电阻设计器 V4.0（融合 HW_clac 核心）\n"
            "作者: 谭树杰 (TT)\n\n"
            "四大核心工具：\n"
            "1. DCDC 分压设计 — 常用5值 / 扩展E6 / 真实库存库三种 RB 模式\n"
            "2. 元器件拆解 — 完整 E6/E12/E24/E96 与自定义阻值误差升序拆解\n"
            "3. K 比例设计 — 基础多档位 + 高级串/并/三并渐进求解\n"
            "4. 电阻逆推降本 — 手动系列勾选（不自动升级），并联比上限 2000×\n\n"
            "统一算法真源：core/dcdc_core.py + core/inventory.py\n"
            "设计契约详见：docs/DESIGN_DECISIONS.md\n"
            "附带权威网页版：web/index.html（双语离线可用）"
        ),
    },
    "en": {
        "app_title": "DCDC Resistor Designer",
        "app_subtitle": "Divider · Disassemble · K-Ratio · Reverse Cost-Down",
        "lang_zh": "中文",
        "lang_en": "EN",
        "lang_bi": "Dual",
        "btn_about": "About",
        "tab_dcdc": "DCDC Divider",
        "tab_dis": "Disassemble",
        "tab_k": "K-Ratio",
        "tab_rev": "Reverse",
        "sec_schematic": "Live Schematic",
        "sec_results": "Results",
        "sec_detail": "Details & Notes",
        "btn_calc": "Calculate",
        "btn_copy": "Copy Row",
        "btn_copy_all": "Copy All",
        "btn_export": "Export TXT",
        "btn_clear": "Clear",
        "lbl_vout": "Target VOUT (V)",
        "lbl_vfb": "Reference VFB (V)",
        "lbl_tol": "Pos Tolerance (+%)",
        "lbl_tol_hint": "Lower bound fixed at -1%; 0 = exact match",
        "lbl_rb_mode": "RB Mode",
        "rb_common": "Common 5 [4.7~100]",
        "rb_extended": "Extended E6 [4~100]",
        "rb_inventory": "Inventory Library",
        "lbl_inventory": "Inventory Set",
        "lbl_custom_r": "Custom Values (4R7 / 2K2 / 470Ω / 10k)",
        "chk_prefer_par": "Prefer parallel (reuse Cff pad, no PCB change)",
        "lbl_target_r": "Target R (kΩ)",
        "lbl_precision_pct": "Tolerance (±%)",
        "lbl_series": "Series",
        "lbl_series_e6_full": "E6 (w/ 1.5)",
        "lbl_k_target": "Target Ratio K = R1 / R2",
        "lbl_k_mode": "Solver Mode",
        "k_basic": "Basic (multi-offset)",
        "k_advanced": "Advanced (S/P/3P)",
        "chk_strict_k": "Strict K (disable multi-offset targets)",
        "lbl_max_parts": "Max parts / side",
        "lbl_r_bounds": "R1 / R2 Bounds (kΩ)",
        "lbl_forbidden": "Forbidden values (comma sep)",
        "lbl_rev_note": "Manual series only (no auto-upgrade); parallel ratio ≤ 2000×",
        "kpi_total": "Matches",
        "kpi_best_err": "Best Error",
        "kpi_pick": "Top Pick",
        "col_idx": "#",
        "col_vout": "Vout (V)",
        "col_err_mv": "Err(mV)",
        "col_err_pct": "Err(%)",
        "col_rt": "RT (kΩ)",
        "col_rb": "RB (kΩ)",
        "col_method": "Type",
        "col_parts": "Parts (kΩ)",
        "col_actual_r": "Actual(kΩ)",
        "col_delta_r": "ΔR(kΩ)",
        "col_k_tgt": "Target K",
        "col_k_act": "Actual K",
        "col_r1": "R1 (kΩ)",
        "col_r2": "R2 (kΩ)",
        "col_series": "Series Tags",
        "col_count": "Parts",
        "sch_idle_dcdc": "Select a row to preview schematic",
        "sch_idle_generic": "Run calculation and select a row",
        "sch_formula_dcdc": "Vout = VFB × (1 + RT / RB)",
        "sch_formula_k": "K = R1 / R2",
        "sch_formula_single": "R = R1",
        "sch_formula_series": "R = R1 + R2",
        "sch_formula_parallel": "R = (R1 × R2) / (R1 + R2)",
        "sch_formula_parallel3": "1/R = 1/R1 + 1/R2 + 1/R3",
        "err_title": "Input Error",
        "warn_title": "Notice",
        "info_title": "Information",
        "err_invalid_num": "Please enter valid numbers.",
        "err_vout_lt_vfb": "VOUT must be greater than VFB, and both must be positive.",
        "err_no_series": "Select at least one resistor series (E6 / E12 / E24).",
        "msg_no_results": "No matching combinations found. Try widening tolerance or switching to Inventory Library.",
        "msg_done": "Done: {total} matches (showing top {shown}) | {ms:.1f} ms",
        "msg_done_all": "Done: {total} matches | {ms:.1f} ms",
        "msg_ready": "Ready · Unified with HW_clac core · Press Enter to run, Ctrl+S to export",
        "msg_copied": "Copied to clipboard.",
        "msg_nothing_copy": "Nothing to copy.",
        "msg_exported": "Exported to: {path}",
        "msg_export_empty": "Run a calculation before exporting results.",
        "detail_dcdc": (
            "Option [{idx}]  |  {method} · {count} pcs  |  Vout {vout} V (Target {target} V, {err_mv:+.2f} mV / {err_pct:+.3f}%)\n"
            "RT = {rt} kΩ ({expr})  |  RB = {rb} kΩ  |  RT/RB = {ratio:.4f}"
        ),
        "detail_dis": (
            "Match [{idx}]  |  {method}  |  Target {target} kΩ → Actual {actual} kΩ\n"
            "Deviation: {delta:+.4f} kΩ ({err_pct:+.3f}%)  |  {expr}"
        ),
        "detail_k_basic": (
            "Ratio [{idx}]  |  {direct}  |  Target K = {k_tgt:.4f} → Actual K = {k_act:.5f} ({err_pct:+.3f}%)\n"
            "R1 = {r1} kΩ  |  R2 = {r2} kΩ"
        ),
        "detail_k_adv": (
            "Adv K [{idx}]  |  Total {count} pcs  |  Actual K = {k_act:.5f} ({err_pct:+.3f}%)\n"
            "R1 = {r1} kΩ [{m1}: {e1}]  |  R2 = {r2} kΩ [{m2}: {e2}]"
        ),
        "detail_rev": (
            "Reverse [{idx}]  |  {method} · [{tags}]  |  Target {target} kΩ → Actual {actual} kΩ\n"
            "Deviation: {delta:+.4f} kΩ ({err_pct:+.3f}%)  |  {expr}"
        ),
        "tag_direct": "Direct E24",
        "tag_calc": "Combo / Non-E24",
        "note_dcdc": "Design rules: Fewest parts > Parallel first (Cff pad) > Zero err > Overvoltage > Undervoltage (-1% floor); DCDC E6 omits 1.5.",
        "note_dis": "Design rules: Full E6 (with 1.5), sorted purely by error ascending; tie-breaker Single < Parallel < Series.",
        "note_k": "Design rules: Basic mode checks [k-0.01..k+0.03]; Advanced mode supports lazy 3-parallel solver.",
        "note_rev": "Design rules: Manual series selection only (no auto-upgrade); identical pairs allowed; parallel ratio ≤ 2000×.",
        "export_hdr_dcdc": "DCDC Voltage Divider Results",
        "export_hdr_dis": "Component Disassembly Results",
        "export_hdr_k": "K-Ratio Design Results",
        "export_hdr_rev": "Reverse Cost-Down Resistor Results",
        "about_title": "About",
        "about_body": (
            "DCDC Resistor Designer V4.0 (Unified with HW_clac)\n"
            "Author: Shujie Tan (TT)\n\n"
            "Four Integrated Tools:\n"
            "1. DCDC Divider — Common 5 / Extended E6 / Real Inventory RB modes\n"
            "2. Disassemble — Full E6/E12/E24/E96 + custom, sorted by error ascending\n"
            "3. K-Ratio — Basic multi-offset + Advanced S/P/3P progressive solver\n"
            "4. Reverse Cost-Down — Manual series only, parallel ratio ≤ 2000×\n\n"
            "Single Source of Truth: core/dcdc_core.py + core/inventory.py\n"
            "Design Contract: docs/DESIGN_DECISIONS.md\n"
            "Companion Offline Web App: web/index.html (bilingual)"
        ),
    },
}

BI_COMPACT: Dict[str, str] = {
    "app_title": "DCDC 电阻设计器 / Designer",
    "app_subtitle": "",
    "btn_about": "关于/About",
    "tab_dcdc": "分压/DCDC",
    "tab_dis": "拆解/Dis",
    "tab_k": "K比例/K",
    "tab_rev": "逆推/Rev",
    "sec_schematic": "实时原理图 / Live Schematic",
    "sec_results": "计算结果 / Results",
    "sec_detail": "详情 / Details",
    "btn_calc": "开始计算 / Calculate",
    "btn_copy": "复制/Copy",
    "btn_copy_all": "全部/All",
    "btn_export": "导出/TXT",
    "btn_clear": "清空/Clear",
    "kpi_total": "匹配 / Matches",
    "kpi_best_err": "最优误差 / Best",
    "kpi_pick": "推荐 / Top Pick",
    "col_vout": "Vout(V)",
    "col_err_mv": "误差(mV)",
    "col_err_pct": "误差(%)",
    "col_method": "方式/Type",
    "col_parts": "组合 / Parts (kΩ)",
    "col_actual_r": "实际(kΩ)",
    "col_delta_r": "ΔR(kΩ)",
    "col_k_tgt": "目标K",
    "col_k_act": "实际K",
    "col_series": "系列/Tags",
    "col_count": "颗数",
    "lbl_k_target": "目标 K / Target K",
    "lbl_precision_pct": "误差(±%) / Tol",
    "k_basic": "基础/Basic",
    "k_advanced": "高级(三并)/Adv",
    "chk_strict_k": "严格按目标 K / Strict K",
    "lbl_rb_mode": "RB 模式 / RB Mode",
    "lbl_custom_r": "自定义 / Custom (4R7, 2K2, 10k)",
    "lbl_tol_hint": "负下界 -1%；0=精确 / -1% floor; 0=exact",
    "lbl_max_parts": "单侧颗数 / Max pcs",
    "lbl_forbidden": "禁用阻值 / Forbidden",
    "lbl_r_bounds": "R1 / R2 范围 / Bounds (kΩ)",
}


def tr(lang: str, key: str, **kwargs) -> str:
    if lang == "bi":
        if key in BI_COMPACT:
            text = BI_COMPACT[key]
            return text.format(**kwargs) if kwargs else text
        z = TRANSLATIONS["zh"][key]
        e = TRANSLATIONS["en"][key]
        if kwargs:
            z = z.format(**kwargs)
            e = e.format(**kwargs)
        if z == e:
            return z
        if "\n" in z or "\n" in e:
            return f"{z}\n— — —\n{e}"
        return f"{z} / {e}"
    text = TRANSLATIONS.get(lang, TRANSLATIONS["zh"])[key]
    return text.format(**kwargs) if kwargs else text


def tr_method(lang: str, method: str) -> str:
    if lang == "en":
        return METHOD_EN.get(method, method)
    if lang == "bi":
        return METHOD_BI.get(method, method)
    return method


# =============================================================================
# Formatting & Parsing Helpers (Delegating to core.dcdc_core)
# =============================================================================

def format_num(val: float, max_decimals: int = 3) -> str:
    if abs(val) < 1e-12:
        return "0"
    text = f"{val:.{max_decimals}f}"
    if "." in text:
        text = text.rstrip("0").rstrip(".")
    return "0" if text == "-0" else text


def parse_custom_friendly(raw: str) -> List[float]:
    """Normalize Chinese commas, semicolons and spaces before calling HW_clac parser."""
    if not raw or not raw.strip():
        return []
    normalized = re.sub(r"[,，;；\s]+", ",", raw.strip())
    return dc.parse_custom_resistors(normalized)


def fmt_expr(resistors: Sequence[float], method: str) -> str:
    if method in ("单颗", "单个电阻") or len(resistors) == 1:
        return f"{format_num(resistors[0], 3)} kΩ"
    parts = [format_num(r, 3) for r in resistors]
    if method == "串联":
        return " + ".join(parts) + " kΩ"
    return " ∥ ".join(parts) + " kΩ"


def display_width(text: str) -> int:
    return sum(2 if unicodedata.east_asian_width(ch) in ("W", "F") else 1 for ch in str(text))


def pad_cell(text: str, width: int) -> str:
    s = str(text)
    return s + " " * max(0, width - display_width(s))


def format_export(mode: str, lang: str, rows: Sequence[Dict], meta: Dict, params: Dict) -> str:
    hdr_key = {"dcdc": "export_hdr_dcdc", "dis": "export_hdr_dis", "k": "export_hdr_k", "rev": "export_hdr_rev"}[mode]
    lines = [f"=== {tr(lang, hdr_key)} ==="]
    lines.append(f"Params: {params}  |  Total: {meta.get('total_found', len(rows))}")
    lines.append("-" * 100)

    if mode == "dcdc":
        lines.append(" ".join(pad_cell(h, w) for h, w in (("#", 5), ("Vout(V)", 10), ("Err(mV)", 10), ("Err(%)", 10), ("RT(kΩ)", 10), ("RB(kΩ)", 9), ("Type", 12), ("Parts", 24))))
        for i, r in enumerate(rows, 1):
            lines.append(" ".join(pad_cell(v, w) for v, w in (
                (i, 5), (f"{r['actual_vout']:.4f}", 10), (f"{r['error_mv']:+.2f}", 10),
                (f"{r['error_percent']:+.3f}", 10), (format_num(r["rt"]), 10), (format_num(r["rb"]), 9),
                (tr_method(lang, r["method"]), 12), (fmt_expr(r["resistors"], r["method"]), 24),
            )))
    elif mode == "dis":
        lines.append(" ".join(pad_cell(h, w) for h, w in (("#", 5), ("Actual(kΩ)", 12), ("ΔR(kΩ)", 11), ("Err(%)", 10), ("Type", 12), ("Parts", 26))))
        tgt = params["target"]
        for i, r in enumerate(rows, 1):
            delta = r["total"] - tgt
            lines.append(" ".join(pad_cell(v, w) for v, w in (
                (i, 5), (format_num(r["total"]), 12), (f"{delta:+.4f}", 11),
                (f"{r['error']*100:+.3f}", 10), (tr_method(lang, r["method"]), 12), (fmt_expr(r["resistors"], r["method"]), 26),
            )))
    elif mode == "k":
        if meta.get("k_mode") == "basic":
            lines.append(" ".join(pad_cell(h, w) for h, w in (("#", 5), ("TargetK", 10), ("ActualK", 10), ("Err(%)", 10), ("R1(kΩ)", 10), ("R2(kΩ)", 10), ("Note", 18))))
            for i, r in enumerate(rows, 1):
                lines.append(" ".join(pad_cell(v, w) for v, w in (
                    (i, 5), (f"{r['k_target']:.4f}", 10), (f"{r['k_actual']:.5f}", 10),
                    (f"{r['error']*100:+.3f}", 10), (format_num(r["r1"]), 10), (format_num(r["r2"]), 10),
                    (tr(lang, "tag_direct" if r["direct"] else "tag_calc"), 18),
                )))
        else:
            lines.append(" ".join(pad_cell(h, w) for h, w in (("#", 5), ("ActualK", 10), ("Err(%)", 10), ("Pcs", 5), ("R1", 24), ("R2", 24))))
            for i, r in enumerate(rows, 1):
                e1 = fmt_expr(r["r1_way"]["parts"], r["r1_way"]["method"])
                e2 = fmt_expr(r["r2_way"]["parts"], r["r2_way"]["method"])
                cnt = r["r1_way"]["count"] + r["r2_way"]["count"]
                lines.append(" ".join(pad_cell(v, w) for v, w in (
                    (i, 5), (f"{r['k_actual']:.5f}", 10), (f"{r['error']*100:+.3f}", 10), (cnt, 5), (e1, 24), (e2, 24),
                )))
    else:
        tgt = params["target"]
        lines.append(" ".join(pad_cell(h, w) for h, w in (("#", 5), ("Actual(kΩ)", 12), ("ΔR(kΩ)", 11), ("Err(%)", 10), ("Type", 12), ("Tags", 12), ("Parts", 24))))
        for i, r in enumerate(rows, 1):
            vals = [v for v, _ in r["resistors"]]
            delta = r["value"] - tgt
            err_pct = (delta / tgt) * 100.0
            tags = "+".join(dict.fromkeys(r["series_tags"]))
            lines.append(" ".join(pad_cell(v, w) for v, w in (
                (i, 5), (format_num(r["value"]), 12), (f"{delta:+.4f}", 11),
                (f"{err_pct:+.3f}", 10), (tr_method(lang, r["method"]), 12), (tags, 12), (fmt_expr(vals, r["method"]), 24),
            )))
    lines.append("")
    return "\n".join(lines)


# =============================================================================
# Theme (Warm Paper Engineering Palette aligned with HW_clac/web/index.html)
# =============================================================================

PALETTE = {
    "bg": "#F5F3EE",
    "surface": "#FFFFFF",
    "surface_alt": "#FBFAF6",
    "border": "#E2DDD2",
    "border_strong": "#CFC8B8",
    "header_bg": "#1B1B18",
    "header_fg": "#F5F3EE",
    "header_muted": "#A8A49B",
    "text": "#1B1B18",
    "text_muted": "#5C5A52",
    "text_hint": "#7E7B72",
    "chip_bg": "#F3F0E8",
    "chip_border": "#D4CEC0",
    "stripe": "#FAF8F3",
    "select_bg": "#F4E8D1",
    "status_bg": "#EAE6DC",
    "wire": "#3A3934",
    "res_fill": "#EFECE3",
    "res_stroke": "#1B1B18",
    # Error color scale from HW_clac DcdcTheme.errorColor
    "err_zero": "#2F7D46",
    "err_over": "#B95012",
    "err_under": "#0369A1",
    # Mode accents matching web/index.html
    "m_dcdc": "#B97014",
    "m_dcdc_hover": "#96580D",
    "m_dis": "#0F766E",
    "m_dis_hover": "#0B5C55",
    "m_k": "#2563EB",
    "m_k_hover": "#1D4ED8",
    "m_rev": "#2F7D46",
    "m_rev_hover": "#235F35",
}


def pick_fonts(root: tk.Tk) -> Tuple[str, str]:
    available = set(tkfont.families(root))
    sans = next((f for f in (
        "Microsoft YaHei UI", "PingFang SC", "Noto Sans CJK SC",
        "WenQuanYi Micro Hei", "Segoe UI", "Helvetica Neue", "DejaVu Sans",
    ) if f in available), "TkDefaultFont")
    mono = next((f for f in (
        "Cascadia Mono", "JetBrains Mono", "Noto Sans Mono CJK SC",
        "Consolas", "Menlo", "DejaVu Sans Mono",
    ) if f in available), "TkFixedFont")
    return sans, mono


# =============================================================================
# Live Vector Schematic Canvas
# =============================================================================

class SchematicCanvas(tk.Canvas):
    """Dynamic-height vector schematic for Divider (RT/RB, R1/R2) & 1/2/3-part equivalents."""

    def __init__(self, master: tk.Widget, sans_font: str, mono_font: str, **kwargs):
        super().__init__(master, bg=PALETTE["surface"], highlightthickness=0, bd=0, height=168, **kwargs)
        self.sans_font = sans_font
        self.mono_font = mono_font
        self.lang = "zh"
        self.state: Dict = {"kind": "idle", "text_key": "sch_idle_dcdc"}
        self.bind("<Configure>", lambda _e: self.redraw())

    def set_lang(self, lang: str) -> None:
        self.lang = lang
        self.redraw()

    def show_idle(self, text_key: str) -> None:
        self.state = {"kind": "idle", "text_key": text_key}
        self.redraw()

    def show_divider(self, top_lbl: str, mid_lbl: str, bot_lbl: str,
                     r1_name: str, r1_val: str, r1_expr: str,
                     r2_name: str, r2_val: str, r2_expr: str,
                     footer: str, accent: str) -> None:
        self.state = {
            "kind": "divider", "top": top_lbl, "mid": mid_lbl, "bot": bot_lbl,
            "r1_name": r1_name, "r1_val": r1_val, "r1_expr": r1_expr,
            "r2_name": r2_name, "r2_val": r2_val, "r2_expr": r2_expr,
            "footer": footer, "accent": accent,
        }
        self.redraw()

    def show_network(self, eq_text: str, err_text: str, method: str,
                     resistors: Sequence[float], accent: str) -> None:
        self.state = {
            "kind": "network", "eq": eq_text, "err": err_text,
            "method": method, "parts": list(resistors), "accent": accent,
        }
        self.redraw()

    def redraw(self) -> None:
        self.delete("all")
        w = max(self.winfo_width(), 280)
        h = max(self.winfo_height(), 156)
        kind = self.state.get("kind", "idle")
        if kind == "divider":
            self._draw_divider(w, h)
        elif kind == "network":
            self._draw_network(w, h)
        else:
            self.create_text(
                w / 2, h / 2,
                text=tr(self.lang, self.state.get("text_key", "sch_idle_dcdc")),
                fill=PALETTE["text_hint"], font=(self.sans_font, 9),
            )

    def _res_v(self, cx: float, y1: float, y2: float, stroke: str, hw: float = 10) -> None:
        self.create_rectangle(cx - hw, y1, cx + hw, y2, fill=PALETTE["res_fill"], outline=stroke, width=2)

    def _res_h(self, x1: float, x2: float, cy: float, stroke: str, hh: float = 10) -> None:
        self.create_rectangle(x1, cy - hh, x2, cy + hh, fill=PALETTE["res_fill"], outline=stroke, width=2)

    def _draw_divider(self, w: float, h: float) -> None:
        s = self.state
        cx = w * 0.42
        wire = PALETTE["wire"]
        accent = s["accent"]

        top_y = max(14, h * 0.08)
        footer_y = h - 10
        gnd_y = footer_y - 25
        span = max(80, gnd_y - top_y)
        r1_y1, r1_y2 = top_y + span * 0.08, top_y + span * 0.41
        mid_y = top_y + span * 0.50
        r2_y1, r2_y2 = top_y + span * 0.59, top_y + span * 0.92

        self.create_line(cx, top_y, cx, r1_y1, fill=wire, width=2)
        self._res_v(cx, r1_y1, r1_y2, accent)
        self.create_line(cx, r1_y2, cx, r2_y1, fill=wire, width=2)
        self._res_v(cx, r2_y1, r2_y2, PALETTE["res_stroke"])
        self.create_line(cx, r2_y2, cx, gnd_y, fill=wire, width=2)

        # Top rail
        self.create_line(cx - 18, top_y, cx + 18, top_y, fill=accent, width=2.5)
        self.create_oval(cx - 3.5, top_y - 3.5, cx + 3.5, top_y + 3.5, fill=accent, outline="")
        self.create_text(cx + 26, top_y, text=s["top"], anchor="w", fill=accent, font=(self.mono_font, 10, "bold"))

        # Mid tap
        fx = cx - 64
        self.create_line(fx, mid_y, cx, mid_y, fill=wire, width=2)
        self.create_oval(cx - 3.5, mid_y - 3.5, cx + 3.5, mid_y + 3.5, fill=wire, outline="")
        self.create_oval(fx - 3.5, mid_y - 3.5, fx + 3.5, mid_y + 3.5, fill=PALETTE["surface"], outline=accent, width=2)
        self.create_text(fx - 8, mid_y, text=s["mid"], anchor="e", fill=PALETTE["text"], font=(self.mono_font, 9, "bold"))

        # R1 / R2 labels
        cy1, cy2 = (r1_y1 + r1_y2) / 2, (r2_y1 + r2_y2) / 2
        self.create_text(cx - 16, cy1, text=s["r1_name"], anchor="e", fill=PALETTE["text"], font=(self.sans_font, 9, "bold"))
        self.create_text(cx + 16, cy1 - (6 if s["r1_expr"] else 0), text=s["r1_val"], anchor="w", fill=PALETTE["text"], font=(self.mono_font, 9, "bold"))
        if s["r1_expr"]:
            self.create_text(cx + 16, cy1 + 8, text=s["r1_expr"], anchor="w", fill=PALETTE["text_muted"], font=(self.mono_font, 8))

        self.create_text(cx - 16, cy2, text=s["r2_name"], anchor="e", fill=PALETTE["text"], font=(self.sans_font, 9, "bold"))
        self.create_text(cx + 16, cy2 - (6 if s["r2_expr"] else 0), text=s["r2_val"], anchor="w", fill=PALETTE["text"], font=(self.mono_font, 9, "bold"))
        if s["r2_expr"]:
            self.create_text(cx + 16, cy2 + 8, text=s["r2_expr"], anchor="w", fill=PALETTE["text_muted"], font=(self.mono_font, 8))

        # Ground
        self.create_line(cx - 14, gnd_y, cx + 14, gnd_y, fill=wire, width=2)
        self.create_line(cx - 9, gnd_y + 4, cx + 9, gnd_y + 4, fill=wire, width=1.8)
        self.create_line(cx - 4, gnd_y + 8, cx + 4, gnd_y + 8, fill=wire, width=1.5)
        self.create_text(cx + 22, gnd_y + 2, text=s["bot"], anchor="w", fill=PALETTE["text_muted"], font=(self.mono_font, 8, "bold"))

        self.create_text(w / 2, footer_y, text=s["footer"], fill=PALETTE["text_muted"], font=(self.mono_font, 8))

    def _draw_network(self, w: float, h: float) -> None:
        s = self.state
        parts = s["parts"]
        method = s["method"]
        accent = s["accent"]
        wire = PALETTE["wire"]
        cy = h * 0.48
        lx, rx = 34, w - 34

        self.create_text(w / 2, 16, text=f"{s['eq']}   ({s['err']})", fill=accent, font=(self.mono_font, 9, "bold"))
        self.create_oval(lx - 3.5, cy - 3.5, lx + 3.5, cy + 3.5, fill=PALETTE["surface"], outline=accent, width=2)
        self.create_oval(rx - 3.5, cy - 3.5, rx + 3.5, cy + 3.5, fill=PALETTE["surface"], outline=accent, width=2)

        if method in ("单颗", "单个电阻") or len(parts) == 1:
            rx1, rx2 = w * 0.34, w * 0.66
            self.create_line(lx + 4, cy, rx1, cy, fill=wire, width=2)
            self._res_h(rx1, rx2, cy, accent, hh=12)
            self.create_line(rx2, cy, rx - 4, cy, fill=wire, width=2)
            self.create_text(w / 2, cy - 22, text=f"R1 = {format_num(parts[0])} kΩ", fill=PALETTE["text"], font=(self.mono_font, 9, "bold"))
            fkey = "sch_formula_single"
        elif method == "串联":
            rw = min(76, (rx - lx) * 0.27)
            gap = 24
            mid = w / 2
            a1, a2 = mid - gap / 2 - rw, mid - gap / 2
            b1, b2 = mid + gap / 2, mid + gap / 2 + rw
            self.create_line(lx + 4, cy, a1, cy, fill=wire, width=2)
            self._res_h(a1, a2, cy, accent, hh=11)
            self.create_line(a2, cy, b1, cy, fill=wire, width=2)
            self._res_h(b1, b2, cy, accent, hh=11)
            self.create_line(b2, cy, rx - 4, cy, fill=wire, width=2)
            self.create_text((a1 + a2) / 2, cy - 20, text=f"{format_num(parts[0])} kΩ", fill=PALETTE["text"], font=(self.mono_font, 8, "bold"))
            self.create_text((b1 + b2) / 2, cy - 20, text=f"{format_num(parts[1])} kΩ", fill=PALETTE["text"], font=(self.mono_font, 8, "bold"))
            fkey = "sch_formula_series"
        elif method == "三并" and len(parts) == 3:
            ys = [cy - 32, cy, cy + 32]
            bx1, bx2 = lx + 40, rx - 40
            rx1, rx2 = w * 0.36, w * 0.64
            self.create_line(lx + 4, cy, bx1, cy, fill=wire, width=2)
            self.create_line(bx2, cy, rx - 4, cy, fill=wire, width=2)
            self.create_line(bx1, ys[0], bx1, ys[2], fill=wire, width=2)
            self.create_line(bx2, ys[0], bx2, ys[2], fill=wire, width=2)
            for y, rv in zip(ys, parts):
                self.create_line(bx1, y, rx1, y, fill=wire, width=2)
                self._res_h(rx1, rx2, y, accent, hh=8)
                self.create_line(rx2, y, bx2, y, fill=wire, width=2)
                self.create_text(w / 2, y, text=f"{format_num(rv)} k", fill=PALETTE["text"], font=(self.mono_font, 7, "bold"))
            fkey = "sch_formula_parallel3"
        else:
            yt, yb = cy - 26, cy + 26
            bx1, bx2 = lx + 42, rx - 42
            rx1, rx2 = w * 0.35, w * 0.65
            self.create_line(lx + 4, cy, bx1, cy, fill=wire, width=2)
            self.create_line(bx2, cy, rx - 4, cy, fill=wire, width=2)
            self.create_line(bx1, yt, bx1, yb, fill=wire, width=2)
            self.create_line(bx2, yt, bx2, yb, fill=wire, width=2)
            self.create_oval(bx1 - 3, cy - 3, bx1 + 3, cy + 3, fill=wire, outline="")
            self.create_oval(bx2 - 3, cy - 3, bx2 + 3, cy + 3, fill=wire, outline="")
            self.create_line(bx1, yt, rx1, yt, fill=wire, width=2)
            self._res_h(rx1, rx2, yt, accent, hh=10)
            self.create_line(rx2, yt, bx2, yt, fill=wire, width=2)
            self.create_line(bx1, yb, rx1, yb, fill=wire, width=2)
            self._res_h(rx1, rx2, yb, accent, hh=10)
            self.create_line(rx2, yb, bx2, yb, fill=wire, width=2)
            self.create_text(w / 2, yt - 17, text=f"R1 = {format_num(parts[0])} kΩ", fill=PALETTE["text"], font=(self.mono_font, 8, "bold"))
            self.create_text(w / 2, yb + 17, text=f"R2 = {format_num(parts[1])} kΩ", fill=PALETTE["text"], font=(self.mono_font, 8, "bold"))
            fkey = "sch_formula_parallel"

        self.create_text(w / 2, h - 10, text=tr(self.lang, fkey), fill=PALETTE["text_muted"], font=(self.mono_font, 8))


# =============================================================================
# Main Desktop Application (V4.0)
# =============================================================================

class DCDCDesignerApp(tk.Tk):
    def __init__(self, initial_lang: str = "zh"):
        super().__init__()
        self.lang = initial_lang
        self.sans_font, self.mono_font = pick_fonts(self)

        self.current_mode = "dcdc"  # "dcdc" | "dis" | "k" | "rev"
        self.last_results: List[Dict] = []
        self.last_meta: Dict = {}
        self.last_params: Dict = {}

        # Variables — DCDC
        self.var_vout = tk.StringVar(value="3.3")
        self.var_vfb = tk.StringVar(value="0.6")
        self.var_tol = tk.StringVar(value="1")
        self.var_rb_mode = tk.StringVar(value=dc.RB_MODE_INVENTORY)
        self.var_inv_name = tk.StringVar(value="R50W_E24_plus")
        self.var_custom = tk.StringVar(value="")
        self.var_prefer_par = tk.BooleanVar(value=True)

        # Variables — Disassemble
        self.var_dis_r = tk.StringVar(value="33")
        self.var_dis_tol = tk.StringVar(value="1")
        self.var_dis_e6 = tk.BooleanVar(value=True)
        self.var_dis_e12 = tk.BooleanVar(value=True)
        self.var_dis_e24 = tk.BooleanVar(value=False)
        self.var_dis_e96 = tk.BooleanVar(value=False)
        self.var_dis_custom = tk.StringVar(value="")

        # Variables — K-Ratio
        self.var_k_val = tk.StringVar(value="4.5")
        self.var_k_tol = tk.StringVar(value="0.5")
        self.var_k_mode = tk.StringVar(value="basic")
        self.var_k_strict = tk.BooleanVar(value=False)
        self.var_k_max_parts = tk.StringVar(value="2")
        self.var_k_r1_min = tk.StringVar(value="5")
        self.var_k_r1_max = tk.StringVar(value="1500")
        self.var_k_r2_min = tk.StringVar(value="4")
        self.var_k_r2_max = tk.StringVar(value="100")
        self.var_k_e6 = tk.BooleanVar(value=False)
        self.var_k_e24 = tk.BooleanVar(value=True)
        self.var_k_e96 = tk.BooleanVar(value=False)
        self.var_k_user = tk.StringVar(value="")
        self.var_k_forbid = tk.StringVar(value="")

        # Variables — Reverse Cost-Down
        self.var_rev_r = tk.StringVar(value="12.5")
        self.var_rev_tol = tk.StringVar(value="1")
        self.var_rev_e6 = tk.BooleanVar(value=True)
        self.var_rev_e12 = tk.BooleanVar(value=False)
        self.var_rev_e24 = tk.BooleanVar(value=False)

        # Status & KPIs
        self.var_status = tk.StringVar()
        self.var_kpi_total = tk.StringVar(value="—")
        self.var_kpi_err = tk.StringVar(value="—")
        self.var_kpi_pick = tk.StringVar(value="—")

        self.geometry("1280x840")
        self.minsize(1140, 760)
        self.configure(bg=PALETTE["bg"])

        self._setup_styles()
        self._build_layout()
        self.apply_language(self.lang)
        self.schematic.show_idle("sch_idle_dcdc")

        self.bind("<Return>", lambda _e: self.run_active())
        self.bind("<Control-s>", lambda _e: self.export_results())
        self.bind("<Control-S>", lambda _e: self.export_results())

        self.after(80, lambda: self.run_dcdc() if self.current_mode == "dcdc" else None)

    def _mode_accent(self, mode: str) -> Tuple[str, str]:
        return {
            "dcdc": (PALETTE["m_dcdc"], PALETTE["m_dcdc_hover"]),
            "dis": (PALETTE["m_dis"], PALETTE["m_dis_hover"]),
            "k": (PALETTE["m_k"], PALETTE["m_k_hover"]),
            "rev": (PALETTE["m_rev"], PALETTE["m_rev_hover"]),
        }[mode]

    def _setup_styles(self) -> None:
        self.style = ttk.Style(self)
        self.style.theme_use("clam")
        st = self.style

        st.configure(".", background=PALETTE["bg"], foreground=PALETTE["text"], font=(self.sans_font, 9))
        st.configure("Card.TFrame", background=PALETTE["surface"])
        st.configure("Card.TLabel", background=PALETTE["surface"], foreground=PALETTE["text"], font=(self.sans_font, 9))
        st.configure("Field.TLabel", background=PALETTE["surface"], foreground=PALETTE["text_muted"], font=(self.sans_font, 9, "bold"))
        st.configure("Hint.TLabel", background=PALETTE["surface"], foreground=PALETTE["text_hint"], font=(self.sans_font, 8))
        st.configure("Section.TLabel", background=PALETTE["surface"], foreground=PALETTE["text"], font=(self.sans_font, 10, "bold"))
        st.configure("Card.TCheckbutton", background=PALETTE["surface"], foreground=PALETTE["text"], font=(self.sans_font, 9))
        st.map("Card.TCheckbutton", background=[("active", PALETTE["surface"])])
        st.configure("Card.TRadiobutton", background=PALETTE["surface"], foreground=PALETTE["text"], font=(self.sans_font, 9))
        st.map("Card.TRadiobutton", background=[("active", PALETTE["surface"])])

        st.configure(
            "Modern.TEntry", fieldbackground=PALETTE["surface_alt"], foreground=PALETTE["text"],
            bordercolor=PALETTE["border_strong"], lightcolor=PALETTE["border_strong"], darkcolor=PALETTE["border_strong"],
            padding=(7, 5),
        )
        st.map("Modern.TEntry", bordercolor=[("focus", PALETTE["m_dcdc"])])

        st.configure(
            "Chip.TButton", background=PALETTE["chip_bg"], foreground=PALETTE["text"],
            font=(self.mono_font, 8), bordercolor=PALETTE["chip_border"], borderwidth=1, padding=(4, 2), width=-4,
        )
        st.map("Chip.TButton", background=[("active", "#E8E2D4")])

        st.configure(
            "Secondary.TButton", background=PALETTE["chip_bg"], foreground=PALETTE["text"],
            font=(self.sans_font, 9), bordercolor=PALETTE["chip_border"], borderwidth=1, padding=(10, 5),
        )
        st.map("Secondary.TButton", background=[("active", "#E8E2D4")])

        st.configure("Mode.TNotebook", background=PALETTE["surface"], borderwidth=0, tabmargins=(0, 0, 0, 0))
        st.configure(
            "Mode.TNotebook.Tab", background="#ECE8DE", foreground=PALETTE["text_muted"],
            font=(self.sans_font, 9, "bold"), padding=(9, 7), borderwidth=0,
        )
        st.map(
            "Mode.TNotebook.Tab",
            background=[("selected", PALETTE["surface"]), ("active", "#E3DEC8")],
            foreground=[("selected", PALETTE["text"])],
        )

        st.configure(
            "Result.Treeview", background=PALETTE["surface"], fieldbackground=PALETTE["surface"],
            foreground=PALETTE["text"], font=(self.mono_font, 9), rowheight=26, borderwidth=0,
        )
        st.configure(
            "Result.Treeview.Heading", background="#F1EDE4", foreground=PALETTE["text"],
            font=(self.sans_font, 9, "bold"), bordercolor=PALETTE["border"], padding=(5, 6),
        )
        st.map("Result.Treeview", background=[("selected", PALETTE["select_bg"])], foreground=[("selected", PALETTE["text"])])
        self._apply_mode_accent("dcdc")

    def _apply_mode_accent(self, mode: str) -> None:
        acc, hov = self._mode_accent(mode)
        self.style.configure("Primary.TButton", background=acc, foreground="#FFFFFF", font=(self.sans_font, 10, "bold"), borderwidth=0, padding=(12, 8))
        self.style.map("Primary.TButton", background=[("active", hov), ("pressed", hov)])
        self.style.map("Modern.TEntry", bordercolor=[("focus", acc)])
        if hasattr(self, "lbl_kpi_pick_val"):
            self.lbl_kpi_pick_val.configure(fg=acc)

    def _card(self, parent: tk.Widget) -> tk.Frame:
        return tk.Frame(parent, bg=PALETTE["surface"], highlightbackground=PALETTE["border"], highlightthickness=1, bd=0)

    def _build_layout(self) -> None:
        self.grid_rowconfigure(1, weight=1)
        self.grid_columnconfigure(0, weight=1)

        # Header bar
        header = tk.Frame(self, bg=PALETTE["header_bg"], height=56)
        header.grid(row=0, column=0, sticky="ew")
        header.grid_columnconfigure(0, weight=1)

        title_box = tk.Frame(header, bg=PALETTE["header_bg"])
        title_box.grid(row=0, column=0, sticky="w", padx=18, pady=9)

        mark = tk.Label(title_box, text="Ω", bg=PALETTE["m_dcdc"], fg="#1B1B18", font=(self.mono_font, 12, "bold"), padx=7, pady=1)
        mark.pack(side="left", padx=(0, 10))
        self.lbl_app_title = tk.Label(title_box, bg=PALETTE["header_bg"], fg=PALETTE["header_fg"], font=(self.sans_font, 14, "bold"))
        self.lbl_app_title.pack(side="left")
        tk.Label(title_box, text="V4.0", bg="#32312C", fg="#E8DFCE", font=(self.mono_font, 8, "bold"), padx=6, pady=1).pack(side="left", padx=(10, 0))
        self.lbl_app_subtitle = tk.Label(title_box, bg=PALETTE["header_bg"], fg=PALETTE["header_muted"], font=(self.sans_font, 9))
        self.lbl_app_subtitle.pack(side="left", padx=(14, 0))

        ctrl_box = tk.Frame(header, bg=PALETTE["header_bg"])
        ctrl_box.grid(row=0, column=1, sticky="e", padx=18, pady=9)

        self.lang_buttons: Dict[str, tk.Button] = {}
        seg = tk.Frame(ctrl_box, bg="#32312C", padx=2, pady=2)
        seg.pack(side="left", padx=(0, 10))
        for code in ("zh", "en", "bi"):
            btn = tk.Button(seg, bd=0, relief="flat", cursor="hand2", font=(self.sans_font, 8, "bold"), padx=10, pady=4,
                            command=lambda c=code: self.apply_language(c))
            btn.pack(side="left", padx=1)
            self.lang_buttons[code] = btn

        self.btn_about = tk.Button(
            ctrl_box, bg="#32312C", fg="#F5F3EE", activebackground="#4A4840", activeforeground="#FFFFFF",
            bd=0, relief="flat", cursor="hand2", font=(self.sans_font, 8, "bold"), padx=12, pady=5, command=self.show_about,
        )
        self.btn_about.pack(side="left")

        # Main body
        body = tk.Frame(self, bg=PALETTE["bg"])
        body.grid(row=1, column=0, sticky="nsew", padx=14, pady=10)
        body.grid_rowconfigure(0, weight=1)
        body.grid_columnconfigure(0, weight=0, minsize=404)
        body.grid_columnconfigure(1, weight=1)

        left = tk.Frame(body, bg=PALETTE["bg"], width=404)
        left.grid(row=0, column=0, sticky="ns", padx=(0, 12))
        left.grid_propagate(False)
        left.grid_columnconfigure(0, weight=1)
        left.grid_rowconfigure(0, weight=0)
        left.grid_rowconfigure(1, weight=1, minsize=185)

        self._build_controls_card(left).grid(row=0, column=0, sticky="ew", pady=(0, 10))
        self._build_schematic_card(left).grid(row=1, column=0, sticky="nsew")

        self._build_results_card(body).grid(row=0, column=1, sticky="nsew")

        # Status bar
        status_bar = tk.Frame(self, bg=PALETTE["status_bg"], height=26)
        status_bar.grid(row=2, column=0, sticky="ew")
        self.lbl_status = tk.Label(status_bar, textvariable=self.var_status, bg=PALETTE["status_bg"], fg=PALETTE["text_muted"],
                                   font=(self.sans_font, 8), anchor="w", padx=14, pady=3)
        self.lbl_status.pack(side="left", fill="x", expand=True)

    def _build_controls_card(self, parent: tk.Widget) -> tk.Frame:
        card = self._card(parent)
        self.nb = ttk.Notebook(card, style="Mode.TNotebook")
        self.nb.pack(fill="both", expand=True, padx=1, pady=1)

        self.nb.add(self._build_tab_dcdc(self.nb), text="")
        self.nb.add(self._build_tab_dis(self.nb), text="")
        self.nb.add(self._build_tab_k(self.nb), text="")
        self.nb.add(self._build_tab_rev(self.nb), text="")
        self.nb.bind("<<NotebookTabChanged>>", self._on_tab_changed)
        return card

    def _build_tab_dcdc(self, nb: ttk.Notebook) -> ttk.Frame:
        f = ttk.Frame(nb, style="Card.TFrame", padding=(12, 10))
        f.grid_columnconfigure(0, weight=1)
        f.grid_columnconfigure(1, weight=1)

        self.lbl_vout = ttk.Label(f, style="Field.TLabel")
        self.lbl_vout.grid(row=0, column=0, columnspan=2, sticky="w")
        ttk.Entry(f, textvariable=self.var_vout, style="Modern.TEntry", font=(self.mono_font, 10)).grid(row=1, column=0, columnspan=2, sticky="ew", pady=(2, 3))
        vc = ttk.Frame(f, style="Card.TFrame")
        vc.grid(row=2, column=0, columnspan=2, sticky="w", pady=(0, 7))
        for v in ("1.0", "1.2", "1.8", "3.3", "5.0"):
            ttk.Button(vc, text=f"{v}V", style="Chip.TButton", takefocus=False, command=lambda x=v: self.var_vout.set(x)).pack(side="left", padx=(0, 5))

        self.lbl_vfb = ttk.Label(f, style="Field.TLabel")
        self.lbl_vfb.grid(row=3, column=0, sticky="w", padx=(0, 6))
        self.lbl_tol = ttk.Label(f, style="Field.TLabel")
        self.lbl_tol.grid(row=3, column=1, sticky="w", padx=(6, 0))
        ttk.Entry(f, textvariable=self.var_vfb, style="Modern.TEntry", font=(self.mono_font, 10)).grid(row=4, column=0, sticky="ew", padx=(0, 6), pady=(2, 3))
        ttk.Entry(f, textvariable=self.var_tol, style="Modern.TEntry", font=(self.mono_font, 10)).grid(row=4, column=1, sticky="ew", padx=(6, 0), pady=(2, 3))

        fc = ttk.Frame(f, style="Card.TFrame")
        fc.grid(row=5, column=0, sticky="w", padx=(0, 6))
        for v in ("0.6", "0.8", "1.0", "1.2"):
            ttk.Button(fc, text=v, style="Chip.TButton", takefocus=False, width=4, command=lambda x=v: self.var_vfb.set(x)).pack(side="left", padx=(0, 3))
        tc = ttk.Frame(f, style="Card.TFrame")
        tc.grid(row=5, column=1, sticky="w", padx=(6, 0))
        for v in ("0", "0.1", "1", "2", "3"):
            ttk.Button(tc, text=f"{v}%", style="Chip.TButton", takefocus=False, width=3, command=lambda x=v: self.var_tol.set(x)).pack(side="left", padx=(0, 2))

        self.lbl_tol_hint = ttk.Label(f, style="Hint.TLabel")
        self.lbl_tol_hint.grid(row=6, column=0, columnspan=2, sticky="w", pady=(3, 7))

        # RB Mode selector + Inventory dropdown
        self.lbl_rb_mode = ttk.Label(f, style="Field.TLabel")
        self.lbl_rb_mode.grid(row=7, column=0, columnspan=2, sticky="w")
        rb_box = ttk.Frame(f, style="Card.TFrame")
        rb_box.grid(row=8, column=0, columnspan=2, sticky="ew", pady=(2, 4))
        self.rb_radios = {}
        for mode_val, key in ((dc.RB_MODE_COMMON, "rb_common"), (dc.RB_MODE_EXTENDED, "rb_extended"), (dc.RB_MODE_INVENTORY, "rb_inventory")):
            rb = ttk.Radiobutton(rb_box, variable=self.var_rb_mode, value=mode_val, style="Card.TRadiobutton", command=self._toggle_inv_state)
            rb.pack(anchor="w", pady=1)
            self.rb_radios[key] = rb

        inv_row = ttk.Frame(f, style="Card.TFrame")
        inv_row.grid(row=9, column=0, columnspan=2, sticky="ew", pady=(2, 7))
        inv_row.grid_columnconfigure(1, weight=1)
        self.lbl_inventory = ttk.Label(inv_row, style="Card.TLabel")
        self.lbl_inventory.grid(row=0, column=0, sticky="w", padx=(0, 8))
        self.cmb_inv = ttk.Combobox(inv_row, textvariable=self.var_inv_name, values=list(INVENTORY_KEYS), state="readonly", font=(self.mono_font, 9))
        self.cmb_inv.grid(row=0, column=1, sticky="ew")

        # Custom unit-aware input
        self.lbl_custom_r = ttk.Label(f, style="Field.TLabel")
        self.lbl_custom_r.grid(row=10, column=0, columnspan=2, sticky="w")
        ttk.Entry(f, textvariable=self.var_custom, style="Modern.TEntry", font=(self.mono_font, 9)).grid(row=11, column=0, columnspan=2, sticky="ew", pady=(2, 5))

        self.chk_prefer_par = ttk.Checkbutton(f, variable=self.var_prefer_par, style="Card.TCheckbutton")
        self.chk_prefer_par.grid(row=12, column=0, columnspan=2, sticky="w", pady=(0, 8))

        self.btn_calc_dcdc = ttk.Button(f, style="Primary.TButton", command=self.run_dcdc)
        self.btn_calc_dcdc.grid(row=13, column=0, columnspan=2, sticky="ew")
        return f

    def _build_tab_dis(self, nb: ttk.Notebook) -> ttk.Frame:
        f = ttk.Frame(nb, style="Card.TFrame", padding=(12, 10))
        f.grid_columnconfigure(0, weight=1)

        self.lbl_dis_r = ttk.Label(f, style="Field.TLabel")
        self.lbl_dis_r.grid(row=0, column=0, sticky="w")
        ttk.Entry(f, textvariable=self.var_dis_r, style="Modern.TEntry", font=(self.mono_font, 11)).grid(row=1, column=0, sticky="ew", pady=(2, 8))

        self.lbl_dis_tol = ttk.Label(f, style="Field.TLabel")
        self.lbl_dis_tol.grid(row=2, column=0, sticky="w")
        ttk.Entry(f, textvariable=self.var_dis_tol, style="Modern.TEntry", font=(self.mono_font, 10)).grid(row=3, column=0, sticky="ew", pady=(2, 4))
        chips = ttk.Frame(f, style="Card.TFrame")
        chips.grid(row=4, column=0, sticky="w", pady=(0, 10))
        for v in ("0.1", "0.5", "1", "2", "5"):
            ttk.Button(chips, text=f"±{v}%", style="Chip.TButton", takefocus=False, command=lambda x=v: self.var_dis_tol.set(x)).pack(side="left", padx=(0, 4))

        self.lbl_dis_series = ttk.Label(f, style="Field.TLabel")
        self.lbl_dis_series.grid(row=5, column=0, sticky="w", pady=(0, 3))
        srow = ttk.Frame(f, style="Card.TFrame")
        srow.grid(row=6, column=0, sticky="w", pady=(0, 10))
        self.chk_dis_e6 = ttk.Checkbutton(srow, variable=self.var_dis_e6, style="Card.TCheckbutton")
        self.chk_dis_e6.pack(side="left", padx=(0, 8))
        ttk.Checkbutton(srow, text="E12", variable=self.var_dis_e12, style="Card.TCheckbutton").pack(side="left", padx=(0, 8))
        ttk.Checkbutton(srow, text="E24", variable=self.var_dis_e24, style="Card.TCheckbutton").pack(side="left", padx=(0, 8))
        ttk.Checkbutton(srow, text="E96", variable=self.var_dis_e96, style="Card.TCheckbutton").pack(side="left")

        self.lbl_dis_custom = ttk.Label(f, style="Field.TLabel")
        self.lbl_dis_custom.grid(row=7, column=0, sticky="w")
        ttk.Entry(f, textvariable=self.var_dis_custom, style="Modern.TEntry", font=(self.mono_font, 9)).grid(row=8, column=0, sticky="ew", pady=(2, 12))

        self.btn_calc_dis = ttk.Button(f, style="Primary.TButton", command=self.run_disassemble)
        self.btn_calc_dis.grid(row=9, column=0, sticky="ew")
        return f

    def _build_tab_k(self, nb: ttk.Notebook) -> ttk.Frame:
        f = ttk.Frame(nb, style="Card.TFrame", padding=(12, 10))
        f.grid_columnconfigure(0, weight=1)
        f.grid_columnconfigure(1, weight=1)

        self.lbl_k_val = ttk.Label(f, style="Field.TLabel")
        self.lbl_k_val.grid(row=0, column=0, sticky="w", padx=(0, 6))
        self.lbl_k_tol = ttk.Label(f, style="Field.TLabel")
        self.lbl_k_tol.grid(row=0, column=1, sticky="w", padx=(6, 0))
        ttk.Entry(f, textvariable=self.var_k_val, style="Modern.TEntry", font=(self.mono_font, 10)).grid(row=1, column=0, sticky="ew", padx=(0, 6), pady=(2, 4))
        ttk.Entry(f, textvariable=self.var_k_tol, style="Modern.TEntry", font=(self.mono_font, 10)).grid(row=1, column=1, sticky="ew", padx=(6, 0), pady=(2, 4))

        kc = ttk.Frame(f, style="Card.TFrame")
        kc.grid(row=2, column=0, columnspan=2, sticky="w", pady=(0, 6))
        for v in ("0", "0.1", "0.5", "1", "2"):
            ttk.Button(kc, text=f"±{v}%", style="Chip.TButton", takefocus=False, command=lambda x=v: self.var_k_tol.set(x)).pack(side="left", padx=(0, 4))

        self.lbl_k_mode = ttk.Label(f, style="Field.TLabel")
        self.lbl_k_mode.grid(row=3, column=0, columnspan=2, sticky="w")
        mr = ttk.Frame(f, style="Card.TFrame")
        mr.grid(row=4, column=0, columnspan=2, sticky="w", pady=(2, 4))
        self.rb_k_basic = ttk.Radiobutton(mr, variable=self.var_k_mode, value="basic", style="Card.TRadiobutton", command=self._toggle_k_state)
        self.rb_k_basic.pack(side="left", padx=(0, 12))
        self.rb_k_adv = ttk.Radiobutton(mr, variable=self.var_k_mode, value="adv", style="Card.TRadiobutton", command=self._toggle_k_state)
        self.rb_k_adv.pack(side="left")

        self.chk_strict_k = ttk.Checkbutton(f, variable=self.var_k_strict, style="Card.TCheckbutton")
        self.chk_strict_k.grid(row=5, column=0, columnspan=2, sticky="w", pady=(0, 5))

        # Bounds
        self.lbl_r_bounds = ttk.Label(f, style="Field.TLabel")
        self.lbl_r_bounds.grid(row=6, column=0, columnspan=2, sticky="w")
        bgrid = ttk.Frame(f, style="Card.TFrame")
        bgrid.grid(row=7, column=0, columnspan=2, sticky="ew", pady=(2, 5))
        for col, (lbl, var) in enumerate((("R1≥", self.var_k_r1_min), ("R1≤", self.var_k_r1_max), ("R2≥", self.var_k_r2_min), ("R2≤", self.var_k_r2_max))):
            ttk.Label(bgrid, text=lbl, style="Hint.TLabel").grid(row=0, column=col * 2, padx=(4 if col else 0, 2))
            ttk.Entry(bgrid, textvariable=var, style="Modern.TEntry", width=6, font=(self.mono_font, 8)).grid(row=0, column=col * 2 + 1)

        # Advanced options
        self.adv_frame = ttk.Frame(f, style="Card.TFrame")
        self.adv_frame.grid(row=8, column=0, columnspan=2, sticky="ew", pady=(2, 6))
        self.adv_frame.grid_columnconfigure(1, weight=1)

        self.lbl_max_parts = ttk.Label(self.adv_frame, style="Card.TLabel")
        self.lbl_max_parts.grid(row=0, column=0, sticky="w", padx=(0, 8))
        ttk.Combobox(self.adv_frame, textvariable=self.var_k_max_parts, values=["1", "2", "3"], width=4, state="readonly").grid(row=0, column=1, sticky="w")

        sbox = ttk.Frame(self.adv_frame, style="Card.TFrame")
        sbox.grid(row=1, column=0, columnspan=2, sticky="w", pady=(4, 4))
        ttk.Checkbutton(sbox, text="E6", variable=self.var_k_e6, style="Card.TCheckbutton").pack(side="left", padx=(0, 10))
        ttk.Checkbutton(sbox, text="E24", variable=self.var_k_e24, style="Card.TCheckbutton").pack(side="left", padx=(0, 10))
        ttk.Checkbutton(sbox, text="E96", variable=self.var_k_e96, style="Card.TCheckbutton").pack(side="left")

        self.lbl_forbidden = ttk.Label(self.adv_frame, style="Field.TLabel")
        self.lbl_forbidden.grid(row=2, column=0, columnspan=2, sticky="w")
        ttk.Entry(self.adv_frame, textvariable=self.var_k_forbid, style="Modern.TEntry", font=(self.mono_font, 8)).grid(row=3, column=0, columnspan=2, sticky="ew", pady=(2, 4))

        self.btn_calc_k = ttk.Button(f, style="Primary.TButton", command=self.run_k_ratio)
        self.btn_calc_k.grid(row=9, column=0, columnspan=2, sticky="ew", pady=(4, 0))
        self._toggle_k_state()
        return f

    def _build_tab_rev(self, nb: ttk.Notebook) -> ttk.Frame:
        f = ttk.Frame(nb, style="Card.TFrame", padding=(12, 10))
        f.grid_columnconfigure(0, weight=1)

        self.lbl_rev_r = ttk.Label(f, style="Field.TLabel")
        self.lbl_rev_r.grid(row=0, column=0, sticky="w")
        ttk.Entry(f, textvariable=self.var_rev_r, style="Modern.TEntry", font=(self.mono_font, 11)).grid(row=1, column=0, sticky="ew", pady=(2, 8))

        self.lbl_rev_tol = ttk.Label(f, style="Field.TLabel")
        self.lbl_rev_tol.grid(row=2, column=0, sticky="w")
        ttk.Entry(f, textvariable=self.var_rev_tol, style="Modern.TEntry", font=(self.mono_font, 10)).grid(row=3, column=0, sticky="ew", pady=(2, 4))
        chips = ttk.Frame(f, style="Card.TFrame")
        chips.grid(row=4, column=0, sticky="w", pady=(0, 10))
        for v in ("0.5", "1", "2", "5"):
            ttk.Button(chips, text=f"±{v}%", style="Chip.TButton", takefocus=False, command=lambda x=v: self.var_rev_tol.set(x)).pack(side="left", padx=(0, 5))

        self.lbl_rev_series = ttk.Label(f, style="Field.TLabel")
        self.lbl_rev_series.grid(row=5, column=0, sticky="w", pady=(0, 4))
        srow = ttk.Frame(f, style="Card.TFrame")
        srow.grid(row=6, column=0, sticky="w", pady=(0, 6))
        ttk.Checkbutton(srow, text="E6", variable=self.var_rev_e6, style="Card.TCheckbutton").pack(side="left", padx=(0, 14))
        ttk.Checkbutton(srow, text="E12", variable=self.var_rev_e12, style="Card.TCheckbutton").pack(side="left", padx=(0, 14))
        ttk.Checkbutton(srow, text="E24", variable=self.var_rev_e24, style="Card.TCheckbutton").pack(side="left")

        self.lbl_rev_note = ttk.Label(f, style="Hint.TLabel", wraplength=360)
        self.lbl_rev_note.grid(row=7, column=0, sticky="w", pady=(2, 14))

        self.btn_calc_rev = ttk.Button(f, style="Primary.TButton", command=self.run_reverse)
        self.btn_calc_rev.grid(row=8, column=0, sticky="ew")
        return f

    def _build_schematic_card(self, parent: tk.Widget) -> tk.Frame:
        card = self._card(parent)
        inner = ttk.Frame(card, style="Card.TFrame", padding=(12, 8))
        inner.pack(fill="both", expand=True)
        self.lbl_sec_sch = ttk.Label(inner, style="Section.TLabel")
        self.lbl_sec_sch.pack(anchor="w", pady=(0, 2))
        self.schematic = SchematicCanvas(inner, self.sans_font, self.mono_font)
        self.schematic.pack(fill="both", expand=True)
        return card

    def _build_results_card(self, parent: tk.Widget) -> tk.Frame:
        card = self._card(parent)
        card.grid_columnconfigure(0, weight=1)
        card.grid_rowconfigure(2, weight=1)

        top = ttk.Frame(card, style="Card.TFrame", padding=(14, 10, 14, 6))
        top.grid(row=0, column=0, sticky="ew")
        top.grid_columnconfigure(0, weight=1)
        self.lbl_sec_results = ttk.Label(top, style="Section.TLabel")
        self.lbl_sec_results.grid(row=0, column=0, sticky="w")

        actions = ttk.Frame(top, style="Card.TFrame")
        actions.grid(row=0, column=1, sticky="e")
        self.btn_copy = ttk.Button(actions, style="Secondary.TButton", command=self.copy_selected, takefocus=False)
        self.btn_copy.pack(side="left", padx=(0, 5))
        self.btn_copy_all = ttk.Button(actions, style="Secondary.TButton", command=self.copy_all, takefocus=False)
        self.btn_copy_all.pack(side="left", padx=(0, 5))
        self.btn_export = ttk.Button(actions, style="Secondary.TButton", command=self.export_results, takefocus=False)
        self.btn_export.pack(side="left", padx=(0, 5))
        self.btn_clear = ttk.Button(actions, style="Secondary.TButton", command=self.clear_results, takefocus=False)
        self.btn_clear.pack(side="left")

        # KPI strip
        kpi_bar = tk.Frame(card, bg=PALETTE["surface_alt"], highlightbackground=PALETTE["border"], highlightthickness=1)
        kpi_bar.grid(row=1, column=0, sticky="ew", padx=14, pady=(0, 8))
        for i in range(3):
            kpi_bar.grid_columnconfigure(i, weight=1)

        self.lbl_kpi_total_t, _ = self._kpi_cell(kpi_bar, 0, self.var_kpi_total, PALETTE["text"])
        self.lbl_kpi_err_t, _ = self._kpi_cell(kpi_bar, 1, self.var_kpi_err, PALETTE["err_zero"])
        self.lbl_kpi_pick_t, self.lbl_kpi_pick_val = self._kpi_cell(kpi_bar, 2, self.var_kpi_pick, PALETTE["m_dcdc"])

        # Table
        wrap = tk.Frame(card, bg=PALETTE["surface"])
        wrap.grid(row=2, column=0, sticky="nsew", padx=14)
        wrap.grid_rowconfigure(0, weight=1)
        wrap.grid_columnconfigure(0, weight=1)

        self.tree = ttk.Treeview(wrap, style="Result.Treeview", show="headings", selectmode="browse")
        self.tree.grid(row=0, column=0, sticky="nsew")
        vs = ttk.Scrollbar(wrap, orient="vertical", command=self.tree.yview)
        vs.grid(row=0, column=1, sticky="ns")
        hs = ttk.Scrollbar(wrap, orient="horizontal", command=self.tree.xview)
        hs.grid(row=1, column=0, sticky="ew")
        self.tree.configure(yscrollcommand=vs.set, xscrollcommand=hs.set)

        self.tree.tag_configure("odd", background=PALETTE["stripe"])
        self.tree.tag_configure("even", background=PALETTE["surface"])
        self.tree.tag_configure("err_zero", foreground=PALETTE["err_zero"])
        self.tree.tag_configure("err_over", foreground=PALETTE["err_over"])
        self.tree.tag_configure("err_under", foreground=PALETTE["err_under"])
        self.tree.bind("<<TreeviewSelect>>", self._on_select)

        # Detail panel
        dw = ttk.Frame(card, style="Card.TFrame", padding=(14, 8, 14, 12))
        dw.grid(row=3, column=0, sticky="ew")
        dw.grid_columnconfigure(0, weight=1)
        self.lbl_sec_detail = ttk.Label(dw, style="Field.TLabel")
        self.lbl_sec_detail.grid(row=0, column=0, sticky="w", pady=(0, 3))
        self.txt_detail = tk.Text(
            dw, height=6, wrap="word", bg=PALETTE["surface_alt"], fg=PALETTE["text"],
            font=(self.mono_font, 9), relief="flat", highlightbackground=PALETTE["border"],
            highlightthickness=1, padx=10, pady=7, state="disabled",
        )
        self.txt_detail.grid(row=1, column=0, sticky="ew")
        return card

    def _kpi_cell(self, parent: tk.Widget, col: int, var: tk.StringVar, fg: str) -> Tuple[tk.Label, tk.Label]:
        cell = tk.Frame(parent, bg=PALETTE["surface_alt"], padx=12, pady=7)
        cell.grid(row=0, column=col, sticky="ew")
        lt = tk.Label(cell, bg=PALETTE["surface_alt"], fg=PALETTE["text_hint"], font=(self.sans_font, 8), anchor="w")
        lt.pack(anchor="w")
        lv = tk.Label(cell, textvariable=var, bg=PALETTE["surface_alt"], fg=fg, font=(self.mono_font, 11, "bold"), anchor="w")
        lv.pack(anchor="w", pady=(1, 0))
        return lt, lv

    # -------------------------------------------------------------------------
    # State Toggles & i18n
    # -------------------------------------------------------------------------

    def _toggle_inv_state(self) -> None:
        self.cmb_inv.configure(state="readonly" if self.var_rb_mode.get() == dc.RB_MODE_INVENTORY else "disabled")

    def _toggle_k_state(self) -> None:
        is_adv = self.var_k_mode.get() == "adv"
        state = "normal" if is_adv else "disabled"
        self.chk_strict_k.configure(state="disabled" if is_adv else "normal")
        for w in self.adv_frame.winfo_children():
            if isinstance(w, (ttk.Entry, ttk.Combobox)):
                w.configure(state="readonly" if isinstance(w, ttk.Combobox) and is_adv else state)
            elif isinstance(w, ttk.Frame):
                for sub in w.winfo_children():
                    if isinstance(sub, ttk.Checkbutton):
                        sub.configure(state=state)

    def apply_language(self, lang: str) -> None:
        self.lang = lang
        self.title(tr(lang, "app_title"))
        self.lbl_app_title.configure(text=tr(lang, "app_title"))
        self.lbl_app_subtitle.configure(text=tr(lang, "app_subtitle"))
        self.btn_about.configure(text=tr(lang, "btn_about"))

        acc, hov = self._mode_accent(self.current_mode)
        for code, btn in self.lang_buttons.items():
            label = {"zh": "中文", "en": "EN", "bi": "Dual" if lang == "en" else "双语"}[code]
            active = code == lang
            btn.configure(text=label, bg=acc if active else "#32312C", fg="#FFFFFF" if active else "#D6D2C7",
                          activebackground=hov if active else "#4A4840", activeforeground="#FFFFFF")

        for i, key in enumerate(("tab_dcdc", "tab_dis", "tab_k", "tab_rev")):
            self.nb.tab(i, text=tr(lang, key))

        # DCDC tab
        self.lbl_vout.configure(text=tr(lang, "lbl_vout"))
        self.lbl_vfb.configure(text=tr(lang, "lbl_vfb"))
        self.lbl_tol.configure(text=tr(lang, "lbl_tol"))
        self.lbl_tol_hint.configure(text=tr(lang, "lbl_tol_hint"))
        self.lbl_rb_mode.configure(text=tr(lang, "lbl_rb_mode"))
        for key, rb in self.rb_radios.items():
            rb.configure(text=tr(lang, key))
        self.lbl_inventory.configure(text=tr(lang, "lbl_inventory"))
        self.lbl_custom_r.configure(text=tr(lang, "lbl_custom_r"))
        self.chk_prefer_par.configure(text=tr(lang, "chk_prefer_par"))
        self.btn_calc_dcdc.configure(text=tr(lang, "btn_calc"))

        # Disassemble tab
        self.lbl_dis_r.configure(text=tr(lang, "lbl_target_r"))
        self.lbl_dis_tol.configure(text=tr(lang, "lbl_precision_pct"))
        self.lbl_dis_series.configure(text=tr(lang, "lbl_series"))
        self.chk_dis_e6.configure(text=tr(lang, "lbl_series_e6_full"))
        self.lbl_dis_custom.configure(text=tr(lang, "lbl_custom_r"))
        self.btn_calc_dis.configure(text=tr(lang, "btn_calc"))

        # K tab
        self.lbl_k_val.configure(text=tr(lang, "lbl_k_target"))
        self.lbl_k_tol.configure(text=tr(lang, "lbl_precision_pct"))
        self.lbl_k_mode.configure(text=tr(lang, "lbl_k_mode"))
        self.rb_k_basic.configure(text=tr(lang, "k_basic"))
        self.rb_k_adv.configure(text=tr(lang, "k_advanced"))
        self.chk_strict_k.configure(text=tr(lang, "chk_strict_k"))
        self.lbl_r_bounds.configure(text=tr(lang, "lbl_r_bounds"))
        self.lbl_max_parts.configure(text=tr(lang, "lbl_max_parts"))
        self.lbl_forbidden.configure(text=tr(lang, "lbl_forbidden"))
        self.btn_calc_k.configure(text=tr(lang, "btn_calc"))

        # Rev tab
        self.lbl_rev_r.configure(text=tr(lang, "lbl_target_r"))
        self.lbl_rev_tol.configure(text=tr(lang, "lbl_precision_pct"))
        self.lbl_rev_series.configure(text=tr(lang, "lbl_series"))
        self.lbl_rev_note.configure(text=tr(lang, "lbl_rev_note"))
        self.btn_calc_rev.configure(text=tr(lang, "btn_calc"))

        # Shared
        self.lbl_sec_sch.configure(text=tr(lang, "sec_schematic"))
        self.lbl_sec_results.configure(text=tr(lang, "sec_results"))
        self.lbl_sec_detail.configure(text=tr(lang, "sec_detail"))
        self.btn_copy.configure(text=tr(lang, "btn_copy"))
        self.btn_copy_all.configure(text=tr(lang, "btn_copy_all"))
        self.btn_export.configure(text=tr(lang, "btn_export"))
        self.btn_clear.configure(text=tr(lang, "btn_clear"))
        self.lbl_kpi_total_t.configure(text=tr(lang, "kpi_total"))
        self.lbl_kpi_err_t.configure(text=tr(lang, "kpi_best_err"))
        self.lbl_kpi_pick_t.configure(text=tr(lang, "kpi_pick"))

        self.schematic.set_lang(lang)
        self._config_columns(self.current_mode)
        if self.last_results:
            self._populate_rows(self.last_results, keep_sel=True)
            self._update_kpis()
        else:
            self.var_status.set(tr(lang, "msg_ready"))
            self._set_detail(tr(lang, f"note_{self.current_mode}"))

    def _on_tab_changed(self, _e=None) -> None:
        modes = ("dcdc", "dis", "k", "rev")
        new_mode = modes[self.nb.index(self.nb.select())]
        if new_mode == self.current_mode:
            return
        self.current_mode = new_mode
        self._apply_mode_accent(new_mode)
        self.clear_results()
        self.apply_language(self.lang)

    def run_active(self) -> None:
        {"dcdc": self.run_dcdc, "dis": self.run_disassemble, "k": self.run_k_ratio, "rev": self.run_reverse}[self.current_mode]()

    # -------------------------------------------------------------------------
    # Calculations (Calling HW_clac core directly)
    # -------------------------------------------------------------------------

    def run_dcdc(self) -> None:
        try:
            vout = float(self.var_vout.get().strip())
            vfb = float(self.var_vfb.get().strip())
            tol = float(self.var_tol.get().strip())
        except ValueError:
            messagebox.showerror(tr(self.lang, "err_title"), tr(self.lang, "err_invalid_num"))
            return
        if vout <= 0 or vfb <= 0 or vfb >= vout:
            messagebox.showerror(tr(self.lang, "err_title"), tr(self.lang, "err_vout_lt_vfb"))
            return
        if tol < 0:
            messagebox.showerror(tr(self.lang, "err_title"), tr(self.lang, "err_invalid_num"))
            return

        rb_mode = self.var_rb_mode.get()
        inv_list = inv.INVENTORIES.get(self.var_inv_name.get()) if rb_mode == dc.RB_MODE_INVENTORY else None
        custom = parse_custom_friendly(self.var_custom.get())

        t0 = time.perf_counter()
        results = dc.calculate_dcdc_resistors(
            vout=vout, vfb=vfb, tolerance=tol,
            custom_e6=custom or None,
            rb_mode=rb_mode,
            inventory=inv_list,
            prefer_parallel=self.var_prefer_par.get(),
        )
        ms = (time.perf_counter() - t0) * 1000.0
        self._finish_run("dcdc", results, {"vout": vout, "vfb": vfb, "tol": tol, "rb_mode": rb_mode}, ms)

    def run_disassemble(self) -> None:
        try:
            target = float(self.var_dis_r.get().strip())
            tol_pct = float(self.var_dis_tol.get().strip() or "1")
            if target <= 0 or tol_pct < 0:
                raise ValueError()
        except ValueError:
            messagebox.showerror(tr(self.lang, "err_title"), tr(self.lang, "err_invalid_num"))
            return

        custom = parse_custom_friendly(self.var_dis_custom.get())
        t0 = time.perf_counter()
        results = dc.disassemble_resistor(
            target=target, precision=tol_pct / 100.0,
            e6=self.var_dis_e6.get(), e12=self.var_dis_e12.get(),
            e24=self.var_dis_e24.get(), e96=self.var_dis_e96.get(),
            custom=custom or None,
        )
        ms = (time.perf_counter() - t0) * 1000.0
        self._finish_run("dis", results, {"target": target, "tol": tol_pct}, ms)

    def run_k_ratio(self) -> None:
        try:
            k_val = float(self.var_k_val.get().strip())
            tol_pct = float(self.var_k_tol.get().strip() or "0.5")
            r1_min = float(self.var_k_r1_min.get().strip())
            r1_max = float(self.var_k_r1_max.get().strip())
            r2_min = float(self.var_k_r2_min.get().strip())
            r2_max = float(self.var_k_r2_max.get().strip())
            if k_val <= 0 or tol_pct < 0 or r1_min <= 0 or r2_min <= 0 or r1_max < r1_min or r2_max < r2_min:
                raise ValueError()
        except ValueError:
            messagebox.showerror(tr(self.lang, "err_title"), tr(self.lang, "err_invalid_num"))
            return

        k_mode = self.var_k_mode.get()
        t0 = time.perf_counter()
        if k_mode == "basic":
            results = dc.find_k_ratio_resistors(
                k=k_val, precision=tol_pct / 100.0,
                r2_min=r2_min, r2_max=r2_max, r1_min=r1_min, r1_max=r1_max,
                multi_offset=not self.var_k_strict.get(),
                strict_k=self.var_k_strict.get(),
            )
        else:
            forbidden = parse_custom_friendly(self.var_k_forbid.get())
            results = dc.solve_k_ratio_advanced(
                target_k=k_val, tolerance=tol_pct / 100.0,
                forbidden=forbidden or None,
                use_e24=self.var_k_e24.get(), use_e96=self.var_k_e96.get(), use_e6=self.var_k_e6.get(),
                r1_bounds=(r1_min, r1_max), r2_bounds=(r2_min, r2_max),
                max_parts=int(self.var_k_max_parts.get()),
                max_results=MAX_DISPLAY_RESULTS,
            )
        ms = (time.perf_counter() - t0) * 1000.0
        self._finish_run("k", results, {"k": k_val, "tol": tol_pct, "mode": k_mode}, ms, extra_meta={"k_mode": k_mode})

    def run_reverse(self) -> None:
        try:
            target = float(self.var_rev_r.get().strip())
            tol_pct = float(self.var_rev_tol.get().strip() or "1")
            if target <= 0 or tol_pct < 0:
                raise ValueError()
        except ValueError:
            messagebox.showerror(tr(self.lang, "err_title"), tr(self.lang, "err_invalid_num"))
            return

        picked = [name for flag, name in ((self.var_rev_e6.get(), "E6"), (self.var_rev_e12.get(), "E12"), (self.var_rev_e24.get(), "E24")) if flag]
        if not picked:
            messagebox.showwarning(tr(self.lang, "warn_title"), tr(self.lang, "err_no_series"))
            return

        t0 = time.perf_counter()
        out = dc.reverse_resistor(target=target, precision=tol_pct / 100.0, series=",".join(picked))
        ms = (time.perf_counter() - t0) * 1000.0
        self._finish_run("rev", out["results"], {"target": target, "tol": tol_pct, "series": ",".join(picked)}, ms)

    def _finish_run(self, mode: str, all_results: List[Dict], params: Dict, ms: float, extra_meta: Optional[Dict] = None) -> None:
        self.current_mode = mode
        total = len(all_results)
        shown = all_results[:MAX_DISPLAY_RESULTS]
        self.last_results = shown
        self.last_params = params
        self.last_meta = {"total_found": total, "elapsed_ms": ms, **(extra_meta or {})}

        self._config_columns(mode)
        self._populate_rows(shown)
        self._update_kpis()

        if not shown:
            msg = tr(self.lang, "msg_no_results")
            self.var_status.set(msg)
            self._set_detail(f"{msg}\n{tr(self.lang, f'note_{mode}')}")
            self.schematic.show_idle("sch_idle_dcdc" if mode == "dcdc" else "sch_idle_generic")
            return

        if total > len(shown):
            self.var_status.set(tr(self.lang, "msg_done", total=total, shown=len(shown), ms=ms))
        else:
            self.var_status.set(tr(self.lang, "msg_done_all", total=total, ms=ms))

        first = self.tree.get_children()[0]
        self.tree.selection_set(first)
        self.tree.focus(first)
        self._show_detail(0)

    # -------------------------------------------------------------------------
    # Table / KPI / Schematic Rendering
    # -------------------------------------------------------------------------

    def _config_columns(self, mode: str) -> None:
        if mode == "dcdc":
            cols = (
                ("idx", "col_idx", 38, "center"), ("vout", "col_vout", 90, "center"),
                ("err_mv", "col_err_mv", 82, "center"), ("err_pct", "col_err_pct", 82, "center"),
                ("rt", "col_rt", 80, "center"), ("rb", "col_rb", 72, "center"),
                ("method", "col_method", 86, "center"), ("parts", "col_parts", 180, "w"),
            )
        elif mode == "dis":
            cols = (
                ("idx", "col_idx", 42, "center"), ("actual", "col_actual_r", 104, "center"),
                ("delta", "col_delta_r", 96, "center"), ("err_pct", "col_err_pct", 88, "center"),
                ("method", "col_method", 92, "center"), ("parts", "col_parts", 220, "w"),
            )
        elif mode == "k":
            if self.last_meta.get("k_mode", self.var_k_mode.get()) == "basic":
                cols = (
                    ("idx", "col_idx", 42, "center"), ("k_tgt", "col_k_tgt", 92, "center"),
                    ("k_act", "col_k_act", 98, "center"), ("err_pct", "col_err_pct", 88, "center"),
                    ("r1", "col_r1", 92, "center"), ("r2", "col_r2", 92, "center"),
                    ("series", "col_series", 130, "center"),
                )
            else:
                cols = (
                    ("idx", "col_idx", 40, "center"), ("k_act", "col_k_act", 92, "center"),
                    ("err_pct", "col_err_pct", 84, "center"), ("count", "col_count", 52, "center"),
                    ("r1", "col_r1", 210, "w"), ("r2", "col_r2", 180, "w"),
                )
        else:
            cols = (
                ("idx", "col_idx", 42, "center"), ("actual", "col_actual_r", 100, "center"),
                ("delta", "col_delta_r", 92, "center"), ("err_pct", "col_err_pct", 86, "center"),
                ("method", "col_method", 90, "center"), ("series", "col_series", 92, "center"),
                ("parts", "col_parts", 180, "w"),
            )
        self.tree.configure(columns=[c[0] for c in cols])
        for cid, key, w, anc in cols:
            self.tree.heading(cid, text=tr(self.lang, key))
            self.tree.column(cid, width=w, minwidth=min(w, 36), anchor=anc, stretch=(cid in ("parts", "r1")))

    def _populate_rows(self, rows: Sequence[Dict], keep_sel: bool = False) -> None:
        sel_idx = self._sel_index() if keep_sel else None
        for rid in self.tree.get_children():
            self.tree.delete(rid)

        mode = self.current_mode
        for i, r in enumerate(rows):
            stripe = "odd" if i % 2 else "even"
            if mode == "dcdc":
                ep = r["error_percent"]
                etag = "err_zero" if abs(r["error_mv"]) < 0.001 else ("err_over" if ep > 0 else "err_under")
                vals = (
                    i + 1, f"{r['actual_vout']:.4f}", f"{r['error_mv']:+.2f}", f"{ep:+.3f}%",
                    format_num(r["rt"]), format_num(r["rb"]), tr_method(self.lang, r["method"]),
                    fmt_expr(r["resistors"], r["method"]),
                )
            elif mode == "dis":
                tgt = self.last_params["target"]
                delta = r["total"] - tgt
                etag = "err_zero" if r["error"] < 1e-6 else ("err_over" if delta > 0 else "err_under")
                vals = (
                    i + 1, format_num(r["total"]), f"{delta:+.4f}", f"{r['error']*100:.3f}%",
                    tr_method(self.lang, r["method"]), fmt_expr(r["resistors"], r["method"]),
                )
            elif mode == "k":
                etag = "err_zero" if r["error"] < 1e-6 else "err_over"
                if self.last_meta.get("k_mode") == "basic":
                    vals = (
                        i + 1, f"{r['k_target']:.4f}", f"{r['k_actual']:.5f}", f"{r['error']*100:.3f}%",
                        format_num(r["r1"]), format_num(r["r2"]), tr(self.lang, "tag_direct" if r["direct"] else "tag_calc"),
                    )
                else:
                    cnt = r["r1_way"]["count"] + r["r2_way"]["count"]
                    vals = (
                        i + 1, f"{r['k_actual']:.5f}", f"{r['error']*100:.3f}%", cnt,
                        fmt_expr(r["r1_way"]["parts"], r["r1_way"]["method"]),
                        fmt_expr(r["r2_way"]["parts"], r["r2_way"]["method"]),
                    )
            else:
                tgt = self.last_params["target"]
                delta = r["value"] - tgt
                ep = (delta / tgt) * 100.0
                etag = "err_zero" if abs(delta) < 1e-6 else ("err_over" if delta > 0 else "err_under")
                rvals = [v for v, _ in r["resistors"]]
                tags = "+".join(dict.fromkeys(r["series_tags"]))
                vals = (
                    i + 1, format_num(r["value"]), f"{delta:+.4f}", f"{ep:+.3f}%",
                    tr_method(self.lang, r["method"]), tags, fmt_expr(rvals, r["method"]),
                )
            self.tree.insert("", "end", iid=str(i), values=vals, tags=(stripe, etag))

        if sel_idx is not None and 0 <= sel_idx < len(rows):
            self.tree.selection_set(str(sel_idx))
            self._show_detail(sel_idx)

    def _update_kpis(self) -> None:
        self.var_kpi_total.set(str(self.last_meta.get("total_found", len(self.last_results))))
        if not self.last_results:
            self.var_kpi_err.set("—")
            self.var_kpi_pick.set("—")
            return
        b = self.last_results[0]
        m = self.current_mode
        if m == "dcdc":
            self.var_kpi_err.set(f"{b['error_percent']:+.3f}%")
            self.var_kpi_pick.set(f"RT {format_num(b['rt'], 2)} / RB {format_num(b['rb'], 2)} kΩ")
        elif m == "dis":
            self.var_kpi_err.set(f"{b['error']*100:.3f}%")
            self.var_kpi_pick.set(fmt_expr(b["resistors"], b["method"]))
        elif m == "k":
            self.var_kpi_err.set(f"{b['error']*100:.3f}%")
            self.var_kpi_pick.set(f"{format_num(b['r1'], 2)} / {format_num(b['r2'], 2)} kΩ")
        else:
            tgt = self.last_params["target"]
            self.var_kpi_err.set(f"{(b['value']-tgt)/tgt*100:+.3f}%")
            self.var_kpi_pick.set(fmt_expr([v for v, _ in b["resistors"]], b["method"]))

    def _sel_index(self) -> Optional[int]:
        sel = self.tree.selection()
        if not sel:
            return None
        try:
            return int(sel[0])
        except ValueError:
            return None

    def _on_select(self, _e=None) -> None:
        idx = self._sel_index()
        if idx is not None and 0 <= idx < len(self.last_results):
            self._show_detail(idx)

    def _show_detail(self, idx: int) -> None:
        r = self.last_results[idx]
        m = self.current_mode
        acc, _ = self._mode_accent(m)

        if m == "dcdc":
            expr = fmt_expr(r["resistors"], r["method"])
            self._set_detail(tr(
                self.lang, "detail_dcdc", idx=idx + 1, method=tr_method(self.lang, r["method"]),
                count=r["resistor_count"], vout=f"{r['actual_vout']:.4f}", target=self.last_params["vout"],
                err_mv=r["error_mv"], err_pct=r["error_percent"], rt=format_num(r["rt"]),
                expr=expr, rb=format_num(r["rb"]), ratio=r["rt"] / r["rb"],
            ))
            self.schematic.show_divider(
                top_lbl=f"{r['actual_vout']:.3f} V", mid_lbl=f"{self.last_params['vfb']:.2f} V", bot_lbl="GND",
                r1_name="RT", r1_val=f"{format_num(r['rt'])} kΩ", r1_expr=expr if r["method"] != "单颗" else "",
                r2_name="RB", r2_val=f"{format_num(r['rb'])} kΩ", r2_expr="",
                footer=f"ΔV = {r['error_mv']:+.2f} mV ({r['error_percent']:+.3f}%)", accent=acc,
            )
        elif m == "dis":
            tgt = self.last_params["target"]
            delta = r["total"] - tgt
            expr = fmt_expr(r["resistors"], r["method"])
            self._set_detail(tr(
                self.lang, "detail_dis", idx=idx + 1, method=tr_method(self.lang, r["method"]),
                target=format_num(tgt), actual=format_num(r["total"]), delta=delta,
                err_pct=r["error"] * 100.0, expr=expr,
            ))
            self.schematic.show_network(f"R_eq = {format_num(r['total'])} kΩ", f"{r['error']*100:.3f}%", r["method"], r["resistors"], acc)
        elif m == "k":
            if self.last_meta.get("k_mode") == "basic":
                self._set_detail(tr(
                    self.lang, "detail_k_basic", idx=idx + 1,
                    direct=tr(self.lang, "tag_direct" if r["direct"] else "tag_calc"),
                    k_tgt=r["k_target"], k_act=r["k_actual"], err_pct=r["error"] * 100.0,
                    r1=format_num(r["r1"]), r2=format_num(r["r2"]),
                ))
                self.schematic.show_divider(
                    top_lbl="VIN", mid_lbl="VOUT", bot_lbl="GND",
                    r1_name="R1", r1_val=f"{format_num(r['r1'])} kΩ", r1_expr="",
                    r2_name="R2", r2_val=f"{format_num(r['r2'])} kΩ", r2_expr="",
                    footer=f"K = R1/R2 = {r['k_actual']:.5f} ({r['error']*100:.3f}%)", accent=acc,
                )
            else:
                e1 = fmt_expr(r["r1_way"]["parts"], r["r1_way"]["method"])
                e2 = fmt_expr(r["r2_way"]["parts"], r["r2_way"]["method"])
                self._set_detail(tr(
                    self.lang, "detail_k_adv", idx=idx + 1,
                    count=r["r1_way"]["count"] + r["r2_way"]["count"],
                    k_act=r["k_actual"], err_pct=r["error"] * 100.0,
                    r1=format_num(r["r1"]), m1=tr_method(self.lang, r["r1_way"]["method"]), e1=e1,
                    r2=format_num(r["r2"]), m2=tr_method(self.lang, r["r2_way"]["method"]), e2=e2,
                ))
                self.schematic.show_divider(
                    top_lbl="VIN", mid_lbl="VOUT", bot_lbl="GND",
                    r1_name="R1", r1_val=f"{format_num(r['r1'])} kΩ", r1_expr=e1 if r["r1_way"]["count"] > 1 else "",
                    r2_name="R2", r2_val=f"{format_num(r['r2'])} kΩ", r2_expr=e2 if r["r2_way"]["count"] > 1 else "",
                    footer=f"K = {r['k_actual']:.5f} ({r['error']*100:.3f}%)", accent=acc,
                )
        else:
            tgt = self.last_params["target"]
            delta = r["value"] - tgt
            rvals = [v for v, _ in r["resistors"]]
            tags = "+".join(dict.fromkeys(r["series_tags"]))
            expr = fmt_expr(rvals, r["method"])
            self._set_detail(tr(
                self.lang, "detail_rev", idx=idx + 1, method=tr_method(self.lang, r["method"]),
                tags=tags, target=format_num(tgt), actual=format_num(r["value"]),
                delta=delta, err_pct=(delta / tgt) * 100.0, expr=expr,
            ))
            self.schematic.show_network(f"R_eq = {format_num(r['value'])} kΩ", f"{(delta/tgt)*100:+.3f}%", r["method"], rvals, acc)

    def _set_detail(self, text: str) -> None:
        self.txt_detail.configure(state="normal")
        self.txt_detail.delete("1.0", "end")
        self.txt_detail.insert("1.0", text)
        self.txt_detail.configure(state="disabled")

    # -------------------------------------------------------------------------
    # Actions
    # -------------------------------------------------------------------------

    def copy_selected(self) -> None:
        text = self.txt_detail.get("1.0", "end").strip()
        if not text:
            self.var_status.set(tr(self.lang, "msg_nothing_copy"))
            return
        self.clipboard_clear()
        self.clipboard_append(text)
        self.var_status.set(tr(self.lang, "msg_copied"))

    def copy_all(self) -> None:
        if not self.last_results:
            self.var_status.set(tr(self.lang, "msg_nothing_copy"))
            return
        report = format_export(self.current_mode, self.lang, self.last_results, self.last_meta, self.last_params)
        self.clipboard_clear()
        self.clipboard_append(report)
        self.var_status.set(tr(self.lang, "msg_copied"))

    def export_results(self) -> None:
        if not self.last_results:
            messagebox.showinfo(tr(self.lang, "info_title"), tr(self.lang, "msg_export_empty"))
            return
        path = filedialog.asksaveasfilename(
            title=tr(self.lang, "btn_export"), defaultextension=".txt",
            initialfile=f"hw_calc_{self.current_mode}.txt",
            filetypes=[("Text Files", "*.txt"), ("All Files", "*.*")],
        )
        if not path:
            return
        report = format_export(self.current_mode, self.lang, self.last_results, self.last_meta, self.last_params)
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(report)
        self.var_status.set(tr(self.lang, "msg_exported", path=path))

    def clear_results(self) -> None:
        self.last_results = []
        self.last_meta = {}
        self._config_columns(self.current_mode)
        for rid in self.tree.get_children():
            self.tree.delete(rid)
        self.var_kpi_total.set("—")
        self.var_kpi_err.set("—")
        self.var_kpi_pick.set("—")
        self.schematic.show_idle("sch_idle_dcdc" if self.current_mode == "dcdc" else "sch_idle_generic")
        self._set_detail(tr(self.lang, f"note_{self.current_mode}"))
        self.var_status.set(tr(self.lang, "msg_ready"))

    def show_about(self) -> None:
        messagebox.showinfo(tr(self.lang, "about_title"), tr(self.lang, "about_body"))


# Backward-compatible aliases
Win = DCDCResistorApp = DCDCDesignerApp
AppController = DCDCDesignerApp


def main() -> None:
    app = DCDCDesignerApp(initial_lang="zh")
    app.mainloop()


if __name__ == "__main__":
    main()