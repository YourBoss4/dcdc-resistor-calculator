/**
 * V2.3 统一黄金套件 JS 导出器
 * 用法: node tests/export_v2_js.js
 * 输出: tests/js_results_v2.json（与 compare_v2.py 的 py_results_v2.json 对拍）
 */
const fs = require('fs');
const path = require('path');
const calc = require('../miniprogram/utils/calc.js');
const kratio = require('../miniprogram/utils/k_ratio.js');
const reverse = require('../miniprogram/utils/reverse.js');
const inv = require('../miniprogram/utils/inventory.js');

const SUITE = path.join(__dirname, 'golden_suite_v2.json');
const OUT = path.join(__dirname, 'js_results_v2.json');

function fmt(v) {
  if (Math.abs(v) < 1e-6) v = 0;
  let s = (Math.round(v * 1e6) / 1e6).toFixed(6);
  s = s.replace(/0+$/, '').replace(/\.$/, '');
  if (s === '-0') return '0';
  return s;
}

function out(caseId, module, status, items, total, displayed, truncated) {
  return { case_id: caseId, module, status,
    total_count: total !== undefined ? total : items.length,
    displayed_count: displayed !== undefined ? displayed : items.length,
    truncated: !!truncated, items };
}

function runCase(case_) {
  const cid = case_.case_id, mod = case_.module, inp = case_.inputs || {};
  try {
    if (mod === 'MOD-001') {
      const vout = inp.vout, vfb = inp.vfb, tol = inp.tolerance_pct ?? 3;
      if (vout <= vfb) return out(cid, mod, 'NO_SOLUTION', [], 0, 0, false);
      let rbMode = {common_5: 'common', extended: 'extended', inventory: 'inventory'}[inp.rb_mode || 'common_5'];
      let inventory = null;
      if (inp.inventory_override) inventory = inp.inventory_override;
      else if (rbMode === 'inventory') inventory = inv.INVENTORIES[inp.inventory || 'R50W_E24_plus'];
      const r = calc.calculateDCDCResistors(vout, vfb, tol, inp.custom_resistors || null, rbMode, inventory);
      const items = r.slice(0, 300).map((x, i) => ({
        rank: i + 1, topology_signature: `RT:${x.method}|RB:single`,
        rt_topo: x.method, rt_parts: [...x.resistors].sort((a,b)=>a-b),
        rb_topo: 'single', rb_parts: [x.rb],
        actual_value: x.actualVout, error_pct: x.errorPercent, error_unit: 'percentage_point',
        series_tags: rbMode === 'inventory' ? ['Inventory'] : [],
        display_text: `RT:${x.resistors.map(fmt).join(x.method === '并联' ? '||' : '+')}/${x.method} RB:${fmt(x.rb)} (${fmt(x.actualVout)}V, ${fmt(x.errorPercent)}%)`
      }));
      return out(cid, mod, 'OK', items);
    }
    if (mod === 'MOD-002') {
      const target = inp.target_kohm, prec = inp.precision;
      const series = inp.selected_series || ['E6'];
      const options = { e6: series.includes('E6'), e12: series.includes('E12'),
        e24: series.includes('E24'), e96: series.includes('E96'),
        custom: inp.custom_resistors || null };
      const r = calc.disassembleResistorCalc(target, prec, options);
      const items = r.slice(0, 300).map((x, i) => ({
        rank: i + 1, topology_signature: `DIS:${x.method}`,
        rt_topo: x.method, rt_parts: [...x.resistors].sort((a,b)=>a-b),
        rb_topo: '', rb_parts: [],
        actual_value: x.total, error_pct: x.error * 100, error_unit: 'percentage_point',
        series_tags: [],
        display_text: `${x.resistors.map(fmt).join(x.method === '并联' ? '||' : '+')} ${x.method} = ${fmt(x.total)}kΩ (${fmt(x.error*100)}%)`
      }));
      return out(cid, mod, 'OK', items);
    }
    if (mod === 'MOD-003') {
      const k = inp.k;
      if (inp.mode === 'basic') {
        const r = kratio.findKRatioResistors(k, inp.precision ?? 0.001, {});
        const items = r.slice(0,300).map((x,i)=>({rank:i+1, actual_value:x.kActual, error_pct:x.error*100, r1:x.r1, r2:x.r2, display_text:`R1=${fmt(x.r1)} R2=${fmt(x.r2)} k=${fmt(x.kActual)}`}));
        return out(cid, mod, 'OK', items);
      } else {
        const r = kratio.solveKRatioAdvanced(k, { tolerance: inp.tolerance ?? 0.01,
          userValues: inp.user_values, maxParts: inp.max_parts || 2,
          useE24: inp.use_e24 !== undefined ? inp.use_e24 : true,
          useE96: inp.use_e96 !== undefined ? inp.use_e96 : false,
          r1Bounds: inp.r1_bounds, r2Bounds: inp.r2_bounds });
        const items = r.slice(0,300).map((x,i)=>({rank:i+1, actual_value:x.kActual, error_pct:x.error*100, r1:x.r1, r2:x.r2, display_text:`R1=${fmt(x.r1)} R2=${fmt(x.r2)} k=${fmt(x.kActual)}`}));
        return out(cid, mod, 'OK', items);
      }
    }
    if (mod === 'MOD-004') {
      const target = inp.target_kohm, prec = inp.precision;
      const series = (inp.selected_series || ['E6']).join(',');
      const r = reverse.reverseResistor(target, prec, series);
      const items = (r.results || []).slice(0,300).map((x,i)=>({
        rank: i+1, topology_signature: `REV:${x.method}`,
        rt_topo: x.method, rt_parts: x.resistors.map(e=>e[0]).sort((a,b)=>a-b),
        rb_topo: '', rb_parts: [],
        actual_value: x.value, error_pct: (x.value-target)/target*100, error_unit: 'percentage_point',
        series_tags: x.series_tags,
        display_text: `${x.resistors.map(e=>`${fmt(e[0])}[${e[1]}]`).join(x.method === '并联' ? '||' : '+')} ${x.method} = ${fmt(x.value)}kΩ`
      }));
      return out(cid, mod, 'OK', items);
    }
    return out(cid, mod, 'OK', []);
  } catch (e) {
    return out(cid, mod, 'ERROR', [], 0, 0, false);
  }
}

const suite = JSON.parse(fs.readFileSync(SUITE, 'utf8'));
const results = { suite_version: suite.suite_version, cases: suite.cases.map(c => {
  const start = Date.now();
  const r = runCase(c);
  r.execution_ms = Math.round((Date.now() - start) * 100) / 100;
  return r;
})};
fs.writeFileSync(OUT, JSON.stringify(results, null, 2), 'utf8');
console.log(`已导出 ${OUT}（${results.cases.length} 用例）`);
