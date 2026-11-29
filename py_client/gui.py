#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
DCDC 电阻设计器 · 统一桌面客户端
=================================

一个窗口、多个功能选项卡：
  1. DCDC 分压计算   —— BUCK 反馈电阻 RT/RB，带电路示意图
  2. 元器件拆解       —— 目标阻值的串并联组合
  3. K 比例分压设计   —— 给定 k=R1/R2 反推电阻对
  4. 电阻逆推降本     —— 目标阻值 E6→E12→E24 逐级回退
  5. 使用说明         ——  formulae / 参数 / 刻意设计说明

所有计算调用 core/dcdc_core.py（唯一算法真源）。
"""

import os
import sys
import tkinter as tk
from tkinter import ttk, messagebox
from tkinter.scrolledtext import ScrolledText

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "core"))
import dcdc_core as core
import inventory as inv

# 配色（与移动端 V4 一致的深蓝 + 青色）
BG = "#0f1b2d"
PANEL = "#16263d"
ACCENT = "#00cfe8"
TEXT = "#e8f1fa"
SUB = "#8aa2bb"
ERR_ZERO = "#2ecc71"
ERR_POS = "#f1c40f"
ERR_NEG = "#e74c3c"


class CircuitCanvas(tk.Canvas):
    """BUCK 分压反馈网络示意图：Vout ─ RT ─┬─ VFB ─ RB ─ GND"""

    def __init__(self, master, **kw):
        super().__init__(master, bg=PANEL, highlightthickness=0, **kw)
        self.bind("<Configure>", lambda e: self.redraw())

    def redraw(self, rt="—", rb="—", vout="—", vfb="—"):
        self.delete("all")
        w = self.winfo_width() or 420
        h = self.winfo_height() or 180
        cx = w * 0.38
        top, fb_y, gnd_y = 28, h * 0.55, h - 22
        right = w - 20

        def line(x1, y1, x2, y2, color=ACCENT, width=2):
            self.create_line(x1, y1, x2, y2, fill=color, width=width)

        # 输出轨
        line(20, top, right, top)
        self.create_text(24, top - 12, text=f"Vout = {vout} V", fill=TEXT,
                         anchor="w", font=("Consolas", 10))
        # RT 竖直支路（电阻框 竖向 30x58）
        line(cx, top, cx, fb_y - 29)
        self.create_rectangle(cx - 15, fb_y - 29, cx + 15, fb_y + 29,
                              outline=ACCENT, width=2)
        self.create_text(cx, fb_y, text="RT", fill=TEXT, font=("Consolas", 9))
        self.create_text(cx + 46, fb_y - 14, text=f"{rt} kΩ", fill=ACCENT,
                         anchor="w", font=("Consolas", 9))
        # VFB 节点 + 虚线
        line(cx, fb_y, cx, gnd_y)
        self.create_oval(cx - 4, fb_y - 4, cx + 4, fb_y + 4, fill=ACCENT)
        self.create_text(cx + 12, fb_y - 16, text=f"VFB = {vfb} V", fill=TEXT,
                         anchor="w", font=("Consolas", 9))
        # RB 电阻框
        self.create_rectangle(cx - 15, fb_y + 44, cx + 15, fb_y + 96,
                              outline=ACCENT, width=2)
        self.create_text(cx, fb_y + 70, text="RB", fill=TEXT, font=("Consolas", 9))
        self.create_text(cx + 46, fb_y + 70, text=f"{rb} kΩ", fill=ACCENT,
                         anchor="w", font=("Consolas", 9))
        # 接地符号
        line(cx, fb_y + 96, cx, gnd_y)
        line(cx - 12, gnd_y, cx + 12, gnd_y)
        line(cx - 8, gnd_y + 5, cx + 8, gnd_y + 5)
        line(cx - 4, gnd_y + 10, cx + 4, gnd_y + 10)


class KRatioCanvas(tk.Canvas):
    """K 比例分压示意图：R1 上臂 / R2 下臂，标注 k=R1/R2 与实现方式。"""

    def __init__(self, master, **kw):
        super().__init__(master, bg=PANEL, highlightthickness=0, **kw)
        self.bind("<Configure>", lambda e: self.redraw())

    def redraw(self, k="—", r1="—", r2="—", r1_way="", r2_way="", actual_k=""):
        self.delete("all")
        w = self.winfo_width() or 420
        h = self.winfo_height() or 170
        cx = w * 0.40
        top, mid_y, gnd_y = 20, h * 0.52, h - 20

        def resistor_box(y_center, label, value, way):
            self.create_rectangle(cx - 15, y_center - 26, cx + 15, y_center + 26,
                                  outline=ACCENT, width=2)
            self.create_text(cx, y_center, text=label, fill=TEXT,
                             font=("Consolas", 10, "bold"))
            self.create_text(cx + 42, y_center - 8, text=f"{value} kΩ",
                             fill=ACCENT, anchor="w", font=("Consolas", 9))
            if way:
                self.create_text(cx + 42, y_center + 8, text=way,
                                 fill=SUB, anchor="w", font=("Consolas", 8))

        # 输入端
        self.create_line(20, top, w - 20, top, fill=ACCENT, width=2)
        self.create_text(24, top - 10, text=f"k = R1/R2 = {k}",
                         fill=TEXT, anchor="w", font=("Consolas", 10))
        # R1 上臂
        self.create_line(cx, top, cx, mid_y - 70, fill=ACCENT, width=2)
        resistor_box(mid_y - 30, "R1", r1, r1_way)
        # 中点（Vout 输出）
        self.create_line(cx, mid_y, cx, gnd_y, fill=ACCENT, width=2)
        self.create_oval(cx - 4, mid_y - 4, cx + 4, mid_y + 4, fill=ACCENT)
        self.create_text(cx + 12, mid_y - 14, text="Vout (k=R1/R2)",
                         fill=TEXT, anchor="w", font=("Consolas", 9))
        # R2 下臂
        resistor_box(mid_y + 44, "R2", r2, r2_way)
        self.create_line(cx, mid_y + 70, cx, gnd_y, fill=ACCENT, width=2)
        # 接地
        self.create_line(cx - 12, gnd_y, cx + 12, gnd_y, fill=ACCENT, width=2)
        self.create_line(cx - 8, gnd_y + 5, cx + 8, gnd_y + 5, fill=ACCENT, width=2)
        self.create_line(cx - 4, gnd_y + 10, cx + 4, gnd_y + 10, fill=ACCENT, width=2)
        if actual_k:
            self.create_text(w - 20, top - 10, text=f"实际k={actual_k}",
                             fill=ERR_ZERO, anchor="e", font=("Consolas", 10))


class CombineCanvas(tk.Canvas):
    """通用电阻组合示意图：展示单颗 / 串联 / 并联三种实现方式。"""

    def __init__(self, master, **kw):
        super().__init__(master, bg=PANEL, highlightthickness=0, **kw)
        self.bind("<Configure>", lambda e: self.redraw())

    def redraw(self, title="目标阻值", value="—", parts=None, method="单颗"):
        self.delete("all")
        w = self.winfo_width() or 420
        h = self.winfo_height() or 120
        y = h * 0.5
        self.create_text(16, 16, text=f"{title} = {value} kΩ   实现: {method}",
                         fill=TEXT, anchor="w", font=("Consolas", 10))
        parts = parts or [value]
        x0, x1 = 60, w - 60
        if method in ("单个电阻", "单颗") or len(parts) == 1:
            self._resistor((x0 + x1) / 2, y, str(parts[0]))
            self.create_line(x0, y, (x0 + x1) / 2 - 22, y, fill=ACCENT, width=2)
            self.create_line((x0 + x1) / 2 + 22, y, x1, y, fill=ACCENT, width=2)
        elif method in ("串联", "三并"):
            span = (x1 - x0) / len(parts)
            for i, p in enumerate(parts):
                cx = x0 + span * (i + 0.5)
                self._resistor(cx, y, str(p))
                if i < len(parts) - 1:
                    self.create_line(cx + 22, y, x0 + span * (i + 1) - 22, y,
                                     fill=ACCENT, width=2)
            self.create_line(x0, y, x0 + span * 0.5 - 22, y, fill=ACCENT, width=2)
            self.create_line(x1 - span * 0.5 + 22, y, x1, y, fill=ACCENT, width=2)
        else:  # 并联
            span = (x1 - x0) / len(parts)
            for i, p in enumerate(parts):
                cx = x0 + span * (i + 0.5)
                self._resistor(cx, y, str(p))
            self.create_line(x0, y - 30, x1, y - 30, fill=ACCENT, width=2)
            self.create_line(x0, y + 30, x1, y + 30, fill=ACCENT, width=2)
            for i, p in enumerate(parts):
                cx = x0 + span * (i + 0.5)
                self.create_line(cx, y - 30, cx, y - 22, fill=ACCENT, width=2)
                self.create_line(cx, y + 22, cx, y + 30, fill=ACCENT, width=2)

    def _resistor(self, cx, cy, label):
        self.create_rectangle(cx - 20, cy - 12, cx + 20, cy + 12,
                              outline=ACCENT, width=2)
        self.create_text(cx, cy, text=label, fill=TEXT, font=("Consolas", 8))


class App(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title("DCDC 电阻设计器 · 统一客户端")
        self.geometry("1000x720")
        self.configure(bg=BG)
        self._style()
        nb = ttk.Notebook(self)
        nb.pack(fill="both", expand=True, padx=8, pady=8)
        self.nb = nb
        self.tab_dcdc = self._build_dcdc(nb)
        self.tab_dis = self._build_disassemble(nb)
        self.tab_k = self._build_k(nb)
        self.tab_rev = self._build_reverse(nb)
        self.tab_help = self._build_help(nb)
        for t, name in [(self.tab_dcdc, "① DCDC 分压"), (self.tab_dis, "② 元器件拆解"),
                        (self.tab_k, "③ K 比例设计"), (self.tab_rev, "④ 电阻逆推降本"),
                        (self.tab_help, "⑤ 使用说明")]:
            nb.add(t, text=name)

    def _style(self):
        st = ttk.Style(self)
        st.theme_use("clam")
        st.configure("TNotebook", background=BG, borderwidth=0)
        st.configure("TNotebook.Tab", background=PANEL, foreground=SUB, padding=(14, 6))
        st.map("TNotebook.Tab", background=[("selected", ACCENT)],
               foreground=[("selected", BG)])
        st.configure("TFrame", background=BG)
        st.configure("TLabelframe", background=PANEL, foreground=ACCENT)
        st.configure("TLabelframe.Label", background=PANEL, foreground=ACCENT)
        st.configure("TLabel", background=PANEL, foreground=TEXT)
        st.configure("TButton", background=ACCENT, foreground=BG, padding=5)
        st.configure("TEntry", fieldbackground="#0b1626", foreground=TEXT,
                     insertcolor=TEXT)

    def _result_table(self, parent):
        frame = ttk.Frame(parent)
        cols = ("#", "RT", "RB", "实际Vout", "误差mV", "误差%", "方式", "使用电阻")
        tv = ttk.Treeview(frame, columns=cols, show="headings", height=14)
        widths = [34, 60, 50, 78, 74, 70, 56, 150]
        for c, wd in zip(cols, widths):
            tv.heading(c, text=c)
            tv.column(c, width=wd, anchor="center")
        vs = ttk.Scrollbar(frame, orient="vertical", command=tv.yview)
        tv.configure(yscrollcommand=vs.set)
        tv.pack(side="left", fill="both", expand=True)
        vs.pack(side="right", fill="y")
        return frame, tv

    # ---------------- Tab 1: DCDC 分压 ----------------
    def _build_dcdc(self, nb):
        t = ttk.Frame(nb)
        left = ttk.Frame(t)
        left.pack(side="left", fill="y", padx=6, pady=6)
        right = ttk.Frame(t)
        right.pack(side="right", fill="both", expand=True, padx=6, pady=6)

        box = ttk.LabelFrame(left, text="参数输入")
        box.pack(fill="x", pady=4)
        rows = []
        for i, (label, default) in enumerate([("Vout (V)", "3.3"), ("VFB (V)", "0.8"),
                                               ("容差 (%)", "3"), ("自定义E6(逗号分隔)", "")]):
            ttk.Label(box, text=label).grid(row=i, column=0, sticky="w", padx=6, pady=4)
            e = ttk.Entry(box, width=20)
            e.insert(0, default)
            e.grid(row=i, column=1, padx=6, pady=4)
            rows.append(e)
        self.entry_dcdc_vout, self.entry_dcdc_vfb, self.entry_dcdc_tolerance, self.entry_dcdc_custom = rows

        modebox = ttk.LabelFrame(left, text="RB 取值模式（决定结果数量）")
        modebox.pack(fill="x", pady=4)
        self.var_rb_mode = tk.StringVar(value=core.RB_MODE_COMMON)
        ttk.Radiobutton(modebox, text="① 常用5值 (BOM最简)", variable=self.var_rb_mode,
                        value=core.RB_MODE_COMMON).pack(anchor="w")
        ttk.Radiobutton(modebox, text="② 扩展E系列 (结果更多)", variable=self.var_rb_mode,
                        value=core.RB_MODE_EXTENDED).pack(anchor="w")
        ttk.Radiobutton(modebox, text="③ 库存电阻库 (真实物料)", variable=self.var_rb_mode,
                        value=core.RB_MODE_INVENTORY).pack(anchor="w")
        inv_frame = ttk.Frame(modebox)
        inv_frame.pack(fill="x", padx=18, pady=2)
        ttk.Label(inv_frame, text="库存档位:").pack(side="left")
        self.combo_inventory = ttk.Combobox(
            inv_frame, width=16,
            values=["R100W_plus", "R50W_100W", "R50W_plus", "R50W_E24_plus", "E24_values"])
        self.combo_inventory.set("R50W_E24_plus")
        self.combo_inventory.pack(side="left", padx=4)
        ttk.Label(modebox, text="说明：③ 从真实库存库取 RB/RT，\n"
                                "可命中 100||82 / 27+27 等库存方案（结果最多）。",
                  foreground=SUB).pack(anchor="w", pady=4)

        ttk.Button(left, text="开始计算", command=self.calculate_dcdc).pack(fill="x", pady=6)

        self.circuit_canvas = CircuitCanvas(right, height=180)
        self.circuit_canvas.pack(fill="x", pady=4)
        frm, self.table_dcdc = self._result_table(right)
        frm.pack(fill="both", expand=True)
        return t

    def calculate_dcdc(self):
        """[事件] DCDC 分压：读参数 → core.calculate_dcdc_resistors → 刷新结果表+电路图。
        数据流向对应 web/index.html calculateDCDC() / 小程序 dcdc.js onCalculate()。"""
        try:
            vout = float(self.entry_dcdc_vout.get())
            vfb = float(self.entry_dcdc_vfb.get())
            tol = float(self.entry_dcdc_tolerance.get())
            custom = core.parse_custom_resistors(self.entry_dcdc_custom.get())
            inventory_lib = None
            if self.var_rb_mode.get() == core.RB_MODE_INVENTORY:
                inventory_lib = inv.INVENTORIES.get(self.combo_inventory.get())
            r = core.calculate_dcdc_resistors(vout, vfb, tol, custom_e6=custom,
                                              rb_mode=self.var_rb_mode.get(),
                                              inventory=inventory_lib,
                                              prefer_parallel=True)
        except Exception as ex:
            messagebox.showerror("输入错误", str(ex))
            return
        self.table_dcdc.delete(*self.table_dcdc.get_children())
        for i, x in enumerate(r[:300]):
            tag = ("zero" if abs(x["error_mv"]) < 0.001 else
                   "pos" if x["error_mv"] > 0 else "neg")
            rs = "+".join(str(v) for v in x["resistors"])
            self.table_dcdc.insert("", "end", values=(i + 1, x["rt"], x["rb"],
                             f"{x['actual_vout']:.4f}", f"{x['error_mv']:.1f}",
                             f"{x['error_percent']:.3f}", x["method"], rs), tags=(tag,))
        self.table_dcdc.tag_configure("zero", foreground=ERR_ZERO)
        self.table_dcdc.tag_configure("pos", foreground=ERR_POS)
        self.table_dcdc.tag_configure("neg", foreground=ERR_NEG)
        top = r[0] if r else None
        self.circuit_canvas.redraw(rt=top["rt"] if top else "—", rb=top["rb"] if top else "—",
                             vout=vout, vfb=vfb)
        self.status(f"DCDC：{len(r)} 条结果（显示前 {min(len(r),300)}）")

    # ---------------- Tab 2: 元器件拆解 ----------------
    def _build_disassemble(self, nb):
        t = ttk.Frame(nb)
        left = ttk.Frame(t)
        left.pack(side="left", fill="y", padx=6, pady=6)
        right = ttk.Frame(t)
        right.pack(side="right", fill="both", expand=True, padx=6, pady=6)
        box = ttk.LabelFrame(left, text="拆解参数")
        box.pack(fill="x", pady=4)
        ttk.Label(box, text="目标阻值 (kΩ)").grid(row=0, column=0, sticky="w", padx=6, pady=4)
        # 默认 68.75kΩ = 3.3V@0.8V·RB=22k 的 DCDC 目标 RT（100‖220 精确还原）
        self.entry_dis_target = ttk.Entry(box, width=18); self.entry_dis_target.insert(0, "68.75")
        self.entry_dis_target.grid(row=0, column=1, padx=6, pady=4)
        ttk.Label(box, text="精度 (%)").grid(row=1, column=0, sticky="w", padx=6, pady=4)
        self.entry_dis_precision = ttk.Entry(box, width=18); self.entry_dis_precision.insert(0, "1")
        self.entry_dis_precision.grid(row=1, column=1, padx=6, pady=4)
        ttk.Label(box, text="自定义 (逗号分隔)").grid(row=2, column=0, sticky="w", padx=6, pady=4)
        self.entry_dis_custom = ttk.Entry(box, width=18); self.entry_dis_custom.grid(row=2, column=1, padx=6, pady=4)

        sf = ttk.LabelFrame(left, text="启用系列")
        sf.pack(fill="x", pady=4)
        self.series_checks = {}
        # E6 大宗料 + E24 1% 精密料为贴片时代事实标准，默认全开
        for i, s in enumerate(["E6", "E12", "E24", "E96"]):
            v = tk.BooleanVar(value=(s in ("E6", "E24")))
            self.series_checks[s] = v
            ttk.Checkbutton(sf, text=s, variable=v).pack(anchor="w")
        ttk.Button(left, text="开始拆解", command=self.calculate_disassemble).pack(fill="x", pady=6)
        self.dis_canvas = CombineCanvas(right, height=110)
        self.dis_canvas.pack(fill="x", pady=4)
        frm, self.table_dis = self._result_table_dis(right)
        frm.pack(fill="both", expand=True)
        return t

    def _result_table_dis(self, parent):
        frame = ttk.Frame(parent)
        cols = ("#", "使用电阻", "总阻值", "方式", "误差%")
        tv = ttk.Treeview(frame, columns=cols, show="headings", height=16)
        for c, wd in zip(cols, [34, 160, 80, 80, 80]):
            tv.heading(c, text=c); tv.column(c, width=wd, anchor="center")
        vs = ttk.Scrollbar(frame, orient="vertical", command=tv.yview)
        tv.configure(yscrollcommand=vs.set)
        tv.pack(side="left", fill="both", expand=True); vs.pack(side="right", fill="y")
        return frame, tv

    def calculate_disassemble(self):
        try:
            target = float(self.entry_dis_target.get())
            prec = float(self.entry_dis_precision.get()) / 100
            custom = core.parse_custom_resistors(self.entry_dis_custom.get())
            r = core.disassemble_resistor(target, prec,
                                          **{s.lower(): self.series_checks[s].get()
                                             for s in self.series_checks},
                                          custom=custom)
        except Exception as ex:
            messagebox.showerror("输入错误", str(ex)); return
        self.table_dis.delete(*self.table_dis.get_children())
        for i, x in enumerate(r[:300]):
            self.table_dis.insert("", "end", values=(i + 1, "+".join(str(v) for v in x["resistors"]),
                             x["total"], x["method"], f"{x['error']*100:.4f}"))
        if r:
            top = r[0]
            self.dis_canvas.redraw(title="目标", value=target,
                                   parts=top["resistors"], method=top["method"])
        self.status(f"拆解：{len(r)} 条结果")

    # ---------------- Tab 3: K 比例 ----------------
    def _build_k(self, nb):
        """K 比例页：基础模式（原工具多档位）+ 高级模式（R1/R2 可组合、优先级）。"""
        t = ttk.Frame(nb)
        left = ttk.Frame(t); left.pack(side="left", fill="y", padx=6, pady=6)
        right = ttk.Frame(t); right.pack(side="right", fill="both", expand=True, padx=6, pady=6)
        box = ttk.LabelFrame(left, text="K = R1/R2 · 目标与精度")
        box.pack(fill="x", pady=4)
        ttk.Label(box, text="目标 k 值").grid(row=0, column=0, sticky="w", padx=6, pady=4)
        self.entry_k_value = ttk.Entry(box, width=16); self.entry_k_value.insert(0, "4.5")
        self.entry_k_value.grid(row=0, column=1, padx=6, pady=4)
        ttk.Label(box, text="精度 (%)").grid(row=1, column=0, sticky="w", padx=6, pady=4)
        self.entry_k_precision = ttk.Entry(box, width=10); self.entry_k_precision.insert(0, "0.1")
        self.entry_k_precision.grid(row=1, column=1, sticky="w", padx=6, pady=4)
        # 精度快捷下拉（原工具：0 / 0.5 / 1 / 2 / 5 %）
        self.combo_k_precision = ttk.Combobox(box, width=10,
            values=["0 (精确)", "0.5%", "1%", "2%", "5%"])
        self.combo_k_precision.set("1%")
        self.combo_k_precision.grid(row=1, column=2, padx=4, pady=4)
        self.combo_k_precision.bind("<<ComboboxSelected>>", self._on_k_precision_preset)
        self.var_k_strict = tk.BooleanVar(value=False)
        ttk.Checkbutton(box, text="严格匹配目标k（基础模式默认多档位）", variable=self.var_k_strict).grid(
            row=2, column=0, columnspan=3, sticky="w", padx=6, pady=4)
        self.var_k_advanced = tk.BooleanVar(value=False)
        ttk.Checkbutton(box, text="高级模式：R1/R2 可多颗组合 + 优先级", variable=self.var_k_advanced).grid(
            row=3, column=0, columnspan=3, sticky="w", padx=6, pady=4)

        adv = ttk.LabelFrame(left, text="高级模式参数（用户数组优先 > E24 > E96）")
        adv.pack(fill="x", pady=4)
        ttk.Label(adv, text="用户数组(逗号分隔,前者优先)").grid(row=0, column=0, sticky="w", padx=6, pady=3)
        self.entry_k_user = ttk.Entry(adv, width=20); self.entry_k_user.grid(row=0, column=1, padx=6, pady=3)
        ttk.Label(adv, text="禁止元件(逗号分隔)").grid(row=1, column=0, sticky="w", padx=6, pady=3)
        self.entry_k_forbidden = ttk.Entry(adv, width=20); self.entry_k_forbidden.grid(row=1, column=1, padx=6, pady=3)
        ttk.Label(adv, text="R1 范围(下限,上限)").grid(row=2, column=0, sticky="w", padx=6, pady=3)
        self.entry_k_r1 = ttk.Entry(adv, width=20); self.entry_k_r1.insert(0, "5,1000")
        self.entry_k_r1.grid(row=2, column=1, padx=6, pady=3)
        ttk.Label(adv, text="R2 范围(下限,上限)").grid(row=3, column=0, sticky="w", padx=6, pady=3)
        self.entry_k_r2 = ttk.Entry(adv, width=20); self.entry_k_r2.insert(0, "4,100")
        self.entry_k_r2.grid(row=3, column=1, padx=6, pady=3)
        self.var_k_e24 = tk.BooleanVar(value=True)
        self.var_k_e96 = tk.BooleanVar(value=False)
        ttk.Checkbutton(adv, text="启用 E24", variable=self.var_k_e24).grid(row=4, column=0, sticky="w", padx=6)
        ttk.Checkbutton(adv, text="启用 E96", variable=self.var_k_e96).grid(row=4, column=1, sticky="w", padx=6)

        # 元件数量约束（下拉，默认2颗）
        cnt = ttk.Frame(adv); cnt.grid(row=5, column=0, columnspan=2, sticky="w", padx=6, pady=3)
        ttk.Label(cnt, text="元件数量上限:").pack(side="left")
        self.combo_k_maxparts = ttk.Combobox(cnt, width=8, values=["1颗", "2颗", "3颗"])
        self.combo_k_maxparts.set("2颗"); self.combo_k_maxparts.pack(side="left", padx=4)

        # R1 / R2 计算方式（串/并分别勾选，默认都勾）
        ways = ttk.LabelFrame(left, text="计算方式（串联/并联可分别勾选）")
        ways.pack(fill="x", pady=4)
        self.var_r1_series = tk.BooleanVar(value=True)
        self.var_r1_parallel = tk.BooleanVar(value=True)
        self.var_r2_series = tk.BooleanVar(value=True)
        self.var_r2_parallel = tk.BooleanVar(value=True)
        ttk.Label(ways, text="R1:").grid(row=0, column=0, sticky="w", padx=6)
        ttk.Checkbutton(ways, text="串联", variable=self.var_r1_series).grid(row=0, column=1, sticky="w")
        ttk.Checkbutton(ways, text="并联", variable=self.var_r1_parallel).grid(row=0, column=2, sticky="w")
        ttk.Label(ways, text="R2:").grid(row=1, column=0, sticky="w", padx=6)
        ttk.Checkbutton(ways, text="串联", variable=self.var_r2_series).grid(row=1, column=1, sticky="w")
        ttk.Checkbutton(ways, text="并联", variable=self.var_r2_parallel).grid(row=1, column=2, sticky="w")

        ttk.Button(left, text="计算 K 比例", command=self.calculate_k_ratio).pack(fill="x", pady=6)
        # 分压示意图（放在结果区上方）
        self.k_canvas = KRatioCanvas(right, height=170)
        self.k_canvas.pack(fill="x", pady=4)
        frm, self.table_k = self._result_table_k(right)
        frm.pack(fill="both", expand=True)
        return t

    def _on_k_precision_preset(self, event=None):
        """精度快捷下拉 → 写入精度输入框（原工具 0/0.5/1/2/5%）。"""
        preset = {"0 (精确)": "0", "0.5%": "0.5", "1%": "1", "2%": "2", "5%": "5"}
        value = preset.get(self.combo_k_precision.get())
        if value is not None:
            self.entry_k_precision.delete(0, "end")
            self.entry_k_precision.insert(0, value)

    def _result_table_k(self, parent):
        """K 结果表列随模式不同：
        基础：#/R1/R2/实际k/目标档位/误差%/可用
        高级：#/R1(实现)/R2(实现)/实际k/误差%/颗数
        """
        frame = ttk.Frame(parent)
        cols = ("#", "R1", "R2", "实际k", "误差%", "补充")
        tv = ttk.Treeview(frame, columns=cols, show="headings", height=16)
        for c, wd in zip(cols, [34, 180, 180, 80, 80, 80]):
            tv.heading(c, text=c); tv.column(c, width=wd, anchor="center")
        vs = ttk.Scrollbar(frame, orient="vertical", command=tv.yview)
        tv.configure(yscrollcommand=vs.set)
        tv.pack(side="left", fill="both", expand=True); vs.pack(side="right", fill="y")
        return frame, tv

    @staticmethod
    def _format_way(value, way):
        """把一个 R1/R2 实现格式化为 '54 (27+27 串联)' 这种可读文本。"""
        parts = "+".join(str(p) for p in way["parts"])
        return f"{round(value, 3)} ({parts} {way['method']})"

    @staticmethod
    def _way_label(way):
        """示意图用的简短方式标注，如 '27+27 串联'。"""
        parts = "+".join(str(p) for p in way["parts"])
        return f"{parts} {way['method']}"

    def calculate_k_ratio(self):
        try:
            k = float(self.entry_k_value.get())
            precision = float(self.entry_k_precision.get()) / 100
            self.table_k.delete(*self.table_k.get_children())
            if self.var_k_advanced.get():
                # 高级模式：R1/R2 可组合 + 优先级
                user_values = core.parse_custom_resistors(self.entry_k_user.get())
                forbidden = core.parse_custom_resistors(self.entry_k_forbidden.get())
                r1_lo, r1_hi = [float(x) for x in self.entry_k_r1.get().split(",")]
                r2_lo, r2_hi = [float(x) for x in self.entry_k_r2.get().split(",")]
                max_parts = {"1颗": 1, "2颗": 2, "3颗": 3}[self.combo_k_maxparts.get()]
                results = core.solve_k_ratio_advanced(
                    k, tolerance=precision, user_values=user_values,
                    forbidden=forbidden, use_e24=self.var_k_e24.get(),
                    use_e96=self.var_k_e96.get(),
                    r1_bounds=(r1_lo, r1_hi), r2_bounds=(r2_lo, r2_hi),
                    max_parts=max_parts,
                    r1_allow_series=self.var_r1_series.get(),
                    r1_allow_parallel=self.var_r1_parallel.get(),
                    r2_allow_series=self.var_r2_series.get(),
                    r2_allow_parallel=self.var_r2_parallel.get())
                for i, x in enumerate(results[:300]):
                    self.table_k.insert("", "end", values=(
                        i + 1,
                        self._format_way(x["r1"], x["r1_way"]),
                        self._format_way(x["r2"], x["r2_way"]),
                        f"{x['k_actual']:.4f}", f"{x['error']*100:.4f}",
                        f"{x['priority'][0]}颗"))
                # 刷新分压示意图（Top1）
                if results:
                    top = results[0]
                    self.k_canvas.redraw(
                        k=str(k), r1=round(top["r1"], 3), r2=round(top["r2"], 3),
                        r1_way=self._way_label(top["r1_way"]),
                        r2_way=self._way_label(top["r2_way"]),
                        actual_k=f"{top['k_actual']:.4f}")
                self.status(f"K 高级求解：{len(results)} 条（按优先级）")
            else:
                # 基础模式：原工具多档位
                results = core.find_k_ratio_resistors(k, precision,
                                                      strict_k=self.var_k_strict.get())
                for i, x in enumerate(results[:300]):
                    self.table_k.insert("", "end", values=(
                        i + 1, x["r1"], x["r2"], f"{x['k_actual']:.4f}",
                        f"{x['error']*100:.4f}",
                        f"档位{x['k_target']:.3f}" + ("/单颗" if x["direct"] else "")))
                # 基础模式示意图（Top1）
                if results:
                    top = results[0]
                    self.k_canvas.redraw(k=str(k), r1=top["r1"], r2=top["r2"],
                                         r1_way="单颗", r2_way="单颗",
                                         actual_k=f"{top['k_actual']:.4f}")
                self.status(f"K 比例：{len(results)} 条结果")
        except Exception as ex:
            messagebox.showerror("输入错误", str(ex))

    # ---------------- Tab 4: 电阻逆推 ----------------
    def _build_reverse(self, nb):
        t = ttk.Frame(nb)
        left = ttk.Frame(t); left.pack(side="left", fill="y", padx=6, pady=6)
        right = ttk.Frame(t); right.pack(side="right", fill="both", expand=True, padx=6, pady=6)
        box = ttk.LabelFrame(left, text="逆推降本")
        box.pack(fill="x", pady=4)
        ttk.Label(box, text="目标阻值 (kΩ)").grid(row=0, column=0, sticky="w", padx=6, pady=4)
        self.entry_reverse_target = ttk.Entry(box, width=16); self.entry_reverse_target.insert(0, "12.5")
        self.entry_reverse_target.grid(row=0, column=1, padx=6, pady=4)
        ttk.Label(box, text="精度 (%)").grid(row=1, column=0, sticky="w", padx=6, pady=4)
        self.entry_reverse_precision = ttk.Entry(box, width=16); self.entry_reverse_precision.insert(0, "1")
        self.entry_reverse_precision.grid(row=1, column=1, padx=6, pady=4)
        ttk.Label(box, text="起始系列").grid(row=2, column=0, sticky="w", padx=6, pady=4)
        self.combo_reverse_series = ttk.Combobox(box, values=["E6", "E12", "E24"], width=13)
        self.combo_reverse_series.set("E6"); self.combo_reverse_series.grid(row=2, column=1, padx=6, pady=4)
        ttk.Button(left, text="开始逆推", command=self.calculate_reverse).pack(fill="x", pady=6)
        self.reverse_canvas = CombineCanvas(right, height=110)
        self.reverse_canvas.pack(fill="x", pady=4)
        frm, self.table_reverse = self._result_table_rv(right)
        frm.pack(fill="both", expand=True)
        return t

    def _result_table_rv(self, parent):
        frame = ttk.Frame(parent)
        cols = ("#", "使用电阻", "总值 kΩ", "方式")
        tv = ttk.Treeview(frame, columns=cols, show="headings", height=16)
        for c, wd in zip(cols, [34, 160, 90, 80]):
            tv.heading(c, text=c); tv.column(c, width=wd, anchor="center")
        vs = ttk.Scrollbar(frame, orient="vertical", command=tv.yview)
        tv.configure(yscrollcommand=vs.set)
        tv.pack(side="left", fill="both", expand=True); vs.pack(side="right", fill="y")
        return frame, tv

    def calculate_reverse(self):
        try:
            r = core.reverse_resistor(float(self.entry_reverse_target.get()),
                                      float(self.entry_reverse_precision.get()) / 100,
                                      self.combo_reverse_series.get())
        except Exception as ex:
            messagebox.showerror("输入错误", str(ex)); return
        self.table_reverse.delete(*self.table_reverse.get_children())
        for i, x in enumerate(r["results"][:300]):
            self.table_reverse.insert("", "end", values=(i + 1, "+".join(str(v) for v in x["resistors"]),
                             x["value"], x["method"]))
        if r["results"]:
            top = r["results"][0]
            self.reverse_canvas.redraw(title="目标", value=float(self.entry_reverse_target.get()),
                                       parts=top["resistors"], method=top["method"])
        self.status(f"逆推：命中 {r['series'] or '无'} 系列，{len(r['results'])} 条")

    # ---------------- Tab 5: 使用说明 ----------------
    def _build_help(self, nb):
        t = ttk.Frame(nb)
        txt = ScrolledText(t, wrap="word", font=("Consolas", 10))
        txt.pack(fill="both", expand=True, padx=8, pady=8)
        txt.insert("1.0", HELP_TEXT)
        txt.configure(state="disabled")
        return t

    def status(self, msg):
        if not hasattr(self, "_status"):
            self._status = ttk.Label(self, text="", foreground=SUB, anchor="w")
            self._status.pack(side="bottom", fill="x", padx=10, pady=2)
        self._status.configure(text=msg)


HELP_TEXT = """DCDC 电阻设计器 · 使用说明
=====================================

【① DCDC 分压】
  公式：Vout = VFB × (1 + RT/RB)
  输入目标输出电压 Vout 与芯片反馈电压 VFB，工具穷举 RT 候选（E6 单颗/串/并联）
  与 RB 取值，找出误差在容差内的全部组合，按工程优先级排序。
  · 容差(%)：允许的正偏差上限；0 表示必须精确相等。
  · RB 模式（决定结果数量，这是"结果少"问题的正解）：
      - ① 常用5值 [4.7,10,22,47,100]：BOM 种类最少（与网页/小程序/App 一致）。
      - ② 扩展E系列：RB 从 E6 全系列 4~100 取值，结果更多。
      - ③ 库存电阻库：RB 与 RT 都从真实库存库取值（见下方"库存库"说明），
        能命中 100‖82 / 27+27 等实际可做的方案——这就是用户反馈"结果少"的根因。
  · 结果表颜色：绿色=零误差，黄色=正偏差(过压)，红色=负偏差(欠压)。
  · 顶部电路图实时标注最优解的 RT / RB / Vout / VFB。

【刻意设计（勿误解为 bug）】
  · 误差偏好：完全准确 > 轻微过压 > 较高过压 > 欠压（欠压排最后）。
  · 为什么过压优于欠压？输出电压经过 PCB 走线会有压降(IR drop)：需要 5V
    时设计成 5.05V，压降后到负载端恰好 5V；若设计欠压，压降后更不足。
    所以正误差允许到 +容差(预留裕量)，负误差只允许 -1%(严格限制)。
  · 为什么"一颗RT+一颗RB"排最前？物理上用料最少，原理图/电路图都不用改，
    BOM 与元器件管理最方便。三条偏好(颗数少/并联/过压)主线都是：
    减少实际工程改动成本。
  · E6 分压候选不含 1.5（拆解才含）——三端一致的历史口径。
  · 排序：颗数少 → 零误差 → 正误差 → 负误差 → 误差小 → 常用值；
    GUI/CLI 另启用"并联强优先"(RT 预留并联电容位，不改板即可优化)。
  详见 docs/DESIGN_DECISIONS.md。

【② 元器件拆解】
  把任意目标阻值拆成单颗/串联/并联组合。勾选参与的电阻系列（E6/E12/E24/E96），
  或填自定义值（仅正数）。结果按误差升序排列。

【③ K 比例设计】
  给定 k = R1/R2，反推电阻对。R2 从 E24 全系列 4~100 取值（候选远多于 5 值）。
  · 默认复刻原工具的多档位设计：[k-0.01, k, k+0.01, k+0.02, k+0.03]，
    给出多个接近目标的档位供选，并显示每组实际达到的 k。
  · 勾选"严格匹配目标k"则只对用户输入 k 判误差（非默认）。

【④ 电阻逆推降本】
  给定目标阻值与精度，按 E6→E12→E24 逐级回退，找单颗/串并联替代方案，
  用于库存物料替代与降本。已补齐"同值两颗"组合（如 10‖10=5）。

【库存电阻库（core/inventory.py）】
  R100W_plus : 100W以上功率档库存 42 个阻值
  R50W_100W  : 50W~100W 功率档库存 24 个
  R50W_plus  : 两者合并去重
  R50W_E24_plus : 合并标准 E24 全序列（含 10/12/20/24/27/30/82/180 等）
  用户验证方案 3.3V/0.6VFB：
    100‖82/10=3.303V、27+27/12=3.300V、180‖180/20=3.300V、
    27+82/24=3.325V、22+100/27=3.311V、68+68/30=3.320V
  只有"③ 库存库"模式（R50W_E24_plus）能全部命中这 6 组——
  因为 R2 取值 12/20/24/27/30 都不在固定5值里。
  库存数据可在 core/inventory.py 维护，改后需同步四端并跑 tests/。

【③ K 比例设计（完整需求见 docs/K_RATIO_REQUIREMENTS.md）】
  基础模式：给定 k，R2 从 E24 的 4~100 取值反推 R1（原工具行为）。
  优先级：用户数组 > E24 > E96；禁止元件全程排除；
  R1/R2 可由 单颗 / 两串 / 两并 / 三并 实现，颗数少者优先。
  渐进求解：先用简单组合（单颗+串并联），无解才展开三并，保证秒出。

【⑤ 数据来源与一致性】
  算法真源：miniprogram/utils/calc.js；网页 V4(65KB)、Flutter、本客户端 core
  四端算法一致，并通过 tests/compare.py 自动对拍（22 项 0 差异）。
  单位：所有电阻 kΩ，电压 V。

键盘/操作：所有页签 "开始计算" 后结果即时显示；双击表项可选中复制。
"""


if __name__ == "__main__":
    App().mainloop()
