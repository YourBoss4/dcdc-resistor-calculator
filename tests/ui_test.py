#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
GUI 层自动化测试（真实打开窗口 + after 驱动 mainloop）。

运行: /opt/homebrew/bin/python3.12 tests/ui_test.py
窗口会实际弹出，脚本自动逐 Tab 填入参数、点击计算、读取结果，最后关闭。
非法输入场景会临时替换 messagebox.showerror，避免弹窗阻塞自动化测试。
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "desktop"))
import gui

app = gui.App()
report = []
errors = []

# 临时替换错误弹窗，避免阻塞；记录错误文本用于断言
_orig_showerror = gui.messagebox.showerror
def _fake_showerror(title, msg):
    errors.append(msg)
gui.messagebox.showerror = _fake_showerror


def set_entry(entry, value):
    entry.delete(0, "end")
    entry.insert(0, value)


def check(name, condition, detail=""):
    ok = bool(condition)
    report.append((name, ok, detail))
    print(("  [PASS] " if ok else "  [FAIL] ") + name + ("  " + detail if detail else ""))


# ---------- 各步骤依次执行 ----------
def step_dcdc():
    app.nb.select(0)
    set_entry(app.entry_dcdc_vout, "3.3")
    set_entry(app.entry_dcdc_vfb, "0.6")
    set_entry(app.entry_dcdc_tolerance, "1")
    app.var_rb_mode.set(gui.core.RB_MODE_INVENTORY)
    app.combo_inventory.set("R50W_E24_plus")
    app.calculate_dcdc()
    n = len(app.table_dcdc.get_children())
    check("DCDC-库存模式计算", n > 0, f"结果行={n}")
    check("DCDC-结果数充足(含库存方案)", n > 100, f"库存结果{n}条")
    app.after(250, step_dis)


def step_dis():
    app.nb.select(1)
    set_entry(app.entry_dis_target, "33")
    set_entry(app.entry_dis_precision, "1")
    app.calculate_disassemble()
    n = len(app.table_dis.get_children())
    check("拆解-默认33kΩ", n == 1, f"结果行={n}")
    check("拆解-无错误弹窗", len(errors) == 0, f"errors={errors}")
    app.after(250, step_k_advanced)


def step_k_advanced():
    app.nb.select(2)
    app.var_k_advanced.set(True)
    set_entry(app.entry_k_value, "4.5")
    set_entry(app.entry_k_precision, "1")
    app.combo_k_maxparts.set("2颗")
    app.calculate_k_ratio()
    n = len(app.table_k.get_children())
    check("K-高级模式", n > 0, f"结果行={n}")
    # 颗数约束=1：关键回归（此前大写 E6 bug 已修）
    app.combo_k_maxparts.set("1颗")
    app.calculate_k_ratio()
    n1 = len(app.table_k.get_children())
    check("K-单颗约束(≤2条合理)", n1 < n, f"2颗={n} 1颗={n1}")
    # 精度快捷
    app.combo_k_precision.set("0.5%")
    app._on_k_precision_preset()
    check("K-精度快捷下拉", app.entry_k_precision.get() == "0.5")
    app.after(250, step_k_invalid)


def step_k_invalid():
    set_entry(app.entry_k_value, "-1")   # 非法 k
    app.calculate_k_ratio()
    check("K-非法输入被拦截", len(errors) > 0, f"错误记录={len(errors)}")
    errors.clear()
    set_entry(app.entry_k_value, "4.5")
    set_entry(app.entry_k_precision, "1")
    app.combo_k_maxparts.set("2颗")
    app.after(250, step_reverse)


def step_reverse():
    app.nb.select(3)
    set_entry(app.entry_reverse_target, "12.5")
    set_entry(app.entry_reverse_precision, "1")
    app.calculate_reverse()
    n = len(app.table_reverse.get_children())
    check("逆推-12.5kΩ", n > 0, f"结果行={n}")
    app.after(250, step_canvas)


def step_canvas():
    check("4个示意图组件存在", all(hasattr(app, k) for k in
          ("circuit_canvas", "k_canvas", "dis_canvas", "reverse_canvas")))
    # 检查示意图确实画了内容（Canvas find_all 非空）
    counts = {k: len(getattr(app, k).find_all())
              for k in ("circuit_canvas", "k_canvas", "dis_canvas", "reverse_canvas")}
    check("示意图均有绘制内容", all(v > 0 for v in counts.values()), str(counts))
    app.after(250, step_help)


def step_help():
    app.nb.select(4)
    help_tab = app.nb.nametowidget(app.nb.tabs()[4])
    # 递归找到 ScrolledText(Text) 组件
    def find_text(widget):
        if isinstance(widget, gui.tk.Text):
            return widget
        for ch in widget.winfo_children():
            got = find_text(ch)
            if got is not None:
                return got
        return None
    text_widget = find_text(help_tab)
    help_text = text_widget.get("1.0", "end") if text_widget else ""
    check("使用说明完整性", all(k in help_text for k in
          ("DCDC 分压", "元器件拆解", "K 比例", "逆推", "IR drop", "并联", "库存")),
          f"长度={len(help_text)}")
    app.after(300, finish)


def finish():
    gui.messagebox.showerror = _orig_showerror
    total = len(report)
    passed = sum(1 for _, ok, _ in report if ok)
    print("\n" + "=" * 50)
    print(f"UI 测试结果: {passed}/{total} 通过")
    for name, ok, detail in report:
        if not ok:
            print(f"  失败: {name} {detail}")
    print("结论:", "✅ 全部通过" if passed == total else "❌ 存在失败")
    app.destroy()


print("=== GUI 自动化测试（窗口已打开）===")
app.after(600, step_dcdc)
app.mainloop()
