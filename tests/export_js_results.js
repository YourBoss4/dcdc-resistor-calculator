/**
 * 导出小程序 calc.js 在测试矩阵上的结果 (JSON)，供与 Python core 对拍。
 * 矩阵需与 export_py_results.py 完全一致。
 * 用法: node tests/export_js_results.js
 */
const fs = require('fs');
const path = require('path');

const MINI = path.join(__dirname, '..', 'miniprogram', 'utils');
const SRC = '/Users/tt/Documents/03-硬件与雷达/设计工具/DCDC设计/dcdc-miniprogram/utils';
const dir = fs.existsSync(path.join(MINI, 'calc.js')) ? MINI : SRC;
const calc = require(path.join(dir, 'calc.js'));

const DCDC_CASES = [
  [3.3, 0.6, 3, null], [3.3, 0.8, 3, null], [5.0, 0.8, 3, null],
  [1.2, 0.6, 3, null], [1.8, 0.6, 3, null], [12.0, 0.6, 3, null],
  [0.9, 0.6, 3, null], [1.0, 1.0 - 1e-9, 3, null],
  [3.3, 0.8, 0, null], [3.3, 0.8, 0.1, null], [3.3, 0.8, 50, null],
  [3.3, 0.8, 3, [33, 47, 68]], [5.0, 0.8, 3, [10, 47, 100, 220]],
  [3.3, 0.8, 3, [-5, 0, 68]],
];

const DIS_CASES = [
  [1, 0.01, {e6:true}], [10, 0.01, {e6:true}],
  [12.5, 0.05, {e6:true,e12:true,e24:true}], [33, 0.01, {e6:true}],
  [0.5, 0.01, {e6:true}], [1000, 0.01, {e6:true,e24:true}],
  [12.5, 0.01, {custom:[-1,0,12.5,13]}], [50, 0.02, {}],
];

function dcdcPayload(vout, vfb, tol, custom) {
  const r = calc.calculateDCDCResistors(vout, vfb, tol, custom);
  const round = x => Math.round(x * 1e6) / 1e6;
  return { count: r.length, top: r.slice(0,5).map(x => ({
    rt: round(x.rt), rb: x.rb, err: round(x.errorPercent)})) };
}
function disPayload(target, prec, opts) {
  const r = calc.disassembleResistorCalc(target, prec, opts);
  const round = x => Math.round(x * 1e6) / 1e6;
  return { count: r.length, top: r.slice(0,5).map(x => ({
    total: round(x.total), method: x.method, resistors: x.resistors})) };
}

const out = {
  dcdc: DCDC_CASES.map(c => dcdcPayload(...c)),
  disassemble: DIS_CASES.map(c => disPayload(...c)),
};
fs.writeFileSync(path.join(__dirname, 'js_results.json'), JSON.stringify(out, null, 2), 'utf8');
console.log('已导出 js_results.json:', out.dcdc.length, '个 DCDC +', out.disassemble.length, '个拆解用例');
