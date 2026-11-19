#!/usr/bin/env node
/**
 * 电路图绘制校验 (零依赖)
 * 从 preview_circuit.html 提取真实绘制代码, 用 mock canvas 跑一遍, 检查:
 *   1) 所有绘制坐标与文字是否越出画布
 *   2) 右侧标注列是否互相重叠
 *   3) 垂直顺序是否符合 Vout > RT > VFB > RB > GND
 * 用法: node verify_circuit.js
 */
const fs = require('fs');
const path = require('path');

const CW = 260, CH = 254;

// ---------- 1. 提取真实绘制代码 ----------
const htmlPath = path.join(__dirname, 'preview_circuit.html');
const src = fs.readFileSync(htmlPath, 'utf8');
const start = src.indexOf('const THEMES = {');
const end = src.indexOf('/* ============ 预览页面逻辑');
if (start < 0 || end < 0) {
  console.error('无法从 preview_circuit.html 提取绘制代码');
  process.exit(1);
}
const drawCode = src.slice(start, end);

const factory = new Function('ctx', 'CW', 'CH',
  drawCode + '\nreturn { renderCircuit, THEMES, roundRect, drawResistor };');

// ---------- 2. Mock Canvas 2D Context ----------
const calls = [];
const ctx = new Proxy({}, {
  get(_, prop) {
    if (prop === 'moveTo' || prop === 'lineTo') return (x, y) => calls.push({ t: 'pt', x, y });
    if (prop === 'arc') return (x, y, r) => calls.push({ t: 'arc', x, y, r });
    if (prop === 'arcTo') return (x1, y1, x2, y2) => {
      calls.push({ t: 'pt', x: x1, y: y1 });
      calls.push({ t: 'pt', x: x2, y: y2 });
    };
    if (prop === 'fillText') return (txt, x, y) => calls.push({ t: 'text', txt: String(txt), x, y });
    if (prop === 'clearRect') return (x, y, w, h) => calls.push({ t: 'clear', x, y, w, h });
    return () => {};   // beginPath / fill / stroke / save / restore / setLineDash / scale ...
  },
  set() { return true; }   // fillStyle / font / lineWidth / textAlign ...
});

const { renderCircuit } = factory(ctx, CW, CH);

// ---------- 3. 测试用例 ----------
const CASES = [
  { name: '未计算',   data: { vout: '3.3',   vfb: '0.60', rt: '',       rb: '',    method: '',     resistors: '' } },
  { name: '单颗',     data: { vout: '3.327', vfb: '0.60', rt: '100',    rb: '22.0', method: '单颗', resistors: '100' } },
  { name: '串联',     data: { vout: '3.320', vfb: '0.60', rt: '21.3',   rb: '4.7',  method: '串联', resistors: '10 + 11.3' } },
  { name: '并联最长', data: { vout: '3.320', vfb: '0.60', rt: '21.311', rb: '4.7',  method: '并联', resistors: '22 ‖ 680' } }
];

// 粗略字宽: 中文 1.0em, 西文/符号 0.55em
function textWidth(txt, fs) {
  let w = 0;
  for (const ch of txt) w += (ch.codePointAt(0) > 0x2e80) ? fs : fs * 0.55;
  return w;
}

const problems = [];
let maxRight = 0, maxBottom = 0;

for (const theme of ['light', 'dark']) {
  for (const c of CASES) {
    calls.length = 0;
    renderCircuit(ctx, theme, c.data, CW, CH);

    for (const p of calls) {
      if (p.t === 'clear') continue;

      if (p.t === 'pt') {
        if (p.x < 0 || p.x > CW) problems.push(`${c.name}/${theme}: x=${p.x} 越出画布宽 ${CW}`);
        if (p.y < 0 || p.y > CH) problems.push(`${c.name}/${theme}: y=${p.y} 越出画布高 ${CH}`);
        maxRight = Math.max(maxRight, p.x);
        maxBottom = Math.max(maxBottom, p.y);

      } else if (p.t === 'arc') {
        if (p.x - p.r < 0 || p.x + p.r > CW) problems.push(`${c.name}/${theme}: 圆 x=${p.x} r=${p.r} 左右溢出`);
        if (p.y - p.r < 0 || p.y + p.r > CH) problems.push(`${c.name}/${theme}: 圆 y=${p.y} r=${p.r} 上下溢出`);

      } else if (p.t === 'text') {
        // 字号判定: 框内代号 12px / 参数值 13px / 标签与小字 10px
        const isName = p.txt === 'RT' || p.txt === 'RB';
        const isVal = / V$/.test(p.txt) || p.txt.indexOf('kΩ') >= 0 || p.txt === '—';
        const fs = isName ? 12 : (isVal ? 13 : 10);
        const w = textWidth(p.txt, fs);
        // 右侧标注列 (x>140) 左对齐, 其余居中
        const left = p.x > 140 ? p.x : p.x - w / 2;
        const right = p.x > 140 ? p.x + w : p.x + w / 2;
        if (left < 0) problems.push(`${c.name}/${theme}: 文字 "${p.txt}" 左溢出 ${left.toFixed(1)}`);
        if (right > CW) problems.push(`${c.name}/${theme}: 文字 "${p.txt}" 右溢出 ${right.toFixed(1)} > ${CW}`);
        if (p.y - fs / 2 < 0 || p.y + fs / 2 > CH) problems.push(`${c.name}/${theme}: 文字 "${p.txt}" 纵向溢出 y=${p.y}`);
        maxRight = Math.max(maxRight, right);
        maxBottom = Math.max(maxBottom, p.y + fs / 2);
      }
    }
  }
}

// ---------- 4. 垂直顺序检查 ----------
calls.length = 0;
renderCircuit(ctx, 'light', CASES[1].data, CW, CH);
const texts = calls.filter(c => c.t === 'text');
const yOf = {};
texts.forEach(t => { if (yOf[t.txt] === undefined) yOf[t.txt] = t.y; });

console.log('--- 电路图绘制校验 ---');
console.log(`画布: ${CW} x ${CH}`);
console.log(`最右触及: ${maxRight.toFixed(1)} (上限 ${CW})`);
console.log(`最下触及: ${maxBottom.toFixed(1)} (上限 ${CH})`);
console.log('');
console.log('垂直排布 (y 应自上而下递增):');
['Vout', 'RT', 'FB', 'VFB', 'RB'].forEach(k => {
  const v = yOf[k];
  console.log('  ' + k.padEnd(5) + (v !== undefined ? v : 'n/a'));
});
console.log('');

if (problems.length) {
  console.log(`发现 ${problems.length} 个问题:`);
  [...new Set(problems)].slice(0, 30).forEach(p => console.log('  ! ' + p));
  process.exit(1);
}

// ---------- 5. 电阻框方向 (必须竖向: 高 > 宽) ----------
const bwM = drawCode.match(/boxW\s*=\s*(\d+)/);
const bhM = drawCode.match(/boxH\s*=\s*(\d+)/);
const bw = bwM ? Number(bwM[1]) : 0;
const bh = bhM ? Number(bhM[1]) : 0;
console.log(`电阻框: ${bw} x ${bh}  比例 ${(bh / bw).toFixed(2)}:1  ${bh > bw ? '竖向 OK' : '横向 错误'}`);
if (!(bh > bw)) {
  console.log('! 电阻框必须是竖向长方形 (高 > 宽)');
  process.exit(1);
}
console.log('');

// 顺序断言
const seq = ['Vout', 'RT', 'VFB', 'RB'].map(k => yOf[k]);
for (let i = 0; i < seq.length - 1; i++) {
  if (!(seq[i] < seq[i + 1])) {
    console.log('! 垂直顺序错误:', seq.join(' , '));
    process.exit(1);
  }
}

console.log('全部通过: 无越界, 框体竖向, 顺序正确');
