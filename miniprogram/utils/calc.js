/**
 * 计算核心: DCDC 分压 + 元器件拆解
 * 移植自 V4 mobile HTML, 已剥离 DOM 依赖, 全部为纯函数.
 */

const {
  E6_BASE, E6_BASE_FULL, E12_BASE, E24_BASE, E96_BASE,
  RB_VALUES, COMMON_RESISTORS, MULTIPLIERS
} = require('./resistor');

/* ====== 工具: 生成电阻数组 ====== */
function generateResArray(baseValues, maxK = 1000) {
  const out = new Set();
  baseValues.forEach(v => {
    MULTIPLIERS.forEach(m => {
      const r = v * m;
      if (r >= 1 && r <= maxK) out.add(Math.round(r * 100) / 100);
    });
  });
  return [...out].sort((a, b) => a - b);
}

function generateE6Resistors() {
  return generateResArray(E6_BASE);
}

/* ====== 串联 / 并联 ====== */
function seriesResistance(r1, r2) {
  return r1 + r2;
}

function parallelResistance(r1, r2, maxRatio = 200) {
  if (!r1 || !r2) return null;
  const ratio = Math.max(r1, r2) / Math.min(r1, r2);
  if (ratio > maxRatio) return null;
  return (r1 * r2) / (r1 + r2);
}

/* ====== DCDC 分压: 生成 RT 候选 ====== */
function generateRTCandidates(customE6, inventory) {
  // 修复漏洞: 原实现是二选一 (customE6 有值就完全替换 E6), 导致用户填了
  // 自定义电阻后 E6 系列被丢弃。改为合并: E6 始终参与, 自定义电阻作为补充。
  // inventory 模式: 库存库也并入候选池 (单颗候选, 仅收 >0 且 <=1000 的有限值)。
  const list = [
    ...generateE6Resistors(),
    ...(customE6 || []),
    ...(inventory || []).filter(v => v > 0 && v <= 1000 && isFinite(v))
  ];
  const candidates = [];
  // 单颗
  list.forEach(r => {
    if (r >= 1 && r <= 1000) candidates.push({ rt: r, method: '单颗', resistors: [r] });
  });
  // 两颗组合 (串联 + 并联)
  for (let i = 0; i < list.length; i++) {
    for (let j = i; j < list.length; j++) {
      const r1 = list[i], r2 = list[j];
      if (r1 > 0 && r2 > 0) {   // 防御: 单颗电阻必须为正, 杜绝 0/负 泄漏进组合
        const sv = seriesResistance(r1, r2);
        if (sv >= 1 && sv <= 1000) candidates.push({ rt: sv, method: '串联', resistors: [r1, r2] });
        const pv = parallelResistance(r1, r2);
        if (pv !== null && pv >= 1 && pv <= 1000) candidates.push({ rt: pv, method: '并联', resistors: [r1, r2] });
      }
    }
  }
  // 去重
  const seen = new Set();
  return candidates.filter(c => {
    const key = `${c.rt.toFixed(3)}-${c.method}-${c.resistors.slice().sort((a, b) => a - b).join(',')}`;
    if (seen.has(key)) return false;
    seen.add(key);
    return true;
  });
}

/* 对齐 Python get_rt_candidates 的公开入口 */
function getRtCandidates(customE6, inventory) {
  return generateRTCandidates(customE6, inventory);
}

/* ====== DCDC 分压: 生成 RB 取值 ====== */
function getRbValues(rbMode, inventory) {
  if (rbMode === 'inventory') {
    // inventory 模式: 从库存库取 RB, 仅收 >0 且 <=1000 的有限值, 排序去重
    const vals = new Set((inventory || []).filter(v => v > 0 && v <= 1000 && isFinite(v)));
    return [...vals].sort((a, b) => a - b);
  }
  if (rbMode === 'extended') {
    // extended: E6 完整系列 (含 1.5) 中落在 [4, 100] 的值
    const vals = new Set(generateResArray(E6_BASE_FULL).filter(v => v >= 4 && v <= 100));
    return [...vals].sort((a, b) => a - b);
  }
  // common (默认): 固定 5 值
  return RB_VALUES;
}

/* ====== 自定义电阻解析 (规格 3.4) ====== */
function parseCustomResistors(text) {
  if (!text) return [];
  const SUFFIX = {
    'm': 1e-6, 'mΩ': 1e-6,
    'r': 1e-3, 'R': 1e-3, 'Ω': 1e-3,
    'k': 1.0, 'K': 1.0, 'kΩ': 1.0, 'KΩ': 1.0,
    'M': 1e3, 'MΩ': 1e3,
  };
  const SILK = { 'R': 1e-3, 'K': 1.0, 'M': 1e3 };

  function parseToken(token) {
    token = String(token).trim();
    if (!token) return null;
    // 丝印简写: 数字+单位字母+数字, 如 4R7 / 2K2 / 1M5
    const silk = /^(\d+)([RKM])(\d+)$/.exec(token);
    if (silk) return parseFloat(silk[1] + '.' + silk[3]) * SILK[silk[2]];
    // 纯数字 (无后缀) → kΩ
    const num = /^\d+(\.\d+)?$/.exec(token);
    if (num) return parseFloat(token);
    // 数字 + 单位后缀
    const suf = /^(\d+(?:\.\d+)?)(mΩ|kΩ|MΩ|Ω|m|r|R|k|K|M)$/.exec(token);
    if (suf) return parseFloat(suf[1]) * SUFFIX[suf[2]];
    return null;
  }

  const parsed = [];
  const seen = new Set();
  for (const token of String(text).split(',')) {
    let value = parseToken(token);
    if (value === null) continue;
    if (value <= 0 || !isFinite(value)) continue;
    // round 到 6 位消除浮点噪声, 再去重保留首现顺序
    value = Math.round(value * 1e6) / 1e6;
    if (!seen.has(value)) {
      seen.add(value);
      parsed.push(value);
    }
  }
  return parsed;
}

/* ====== DCDC 分压计算主入口 ====== */
function calculateDCDCResistors(vout, vfb, tolerance = 3, customE6 = null, rbMode = 'common', inventory = null, preferParallel = false) {
  // 规格 3.4 / DC-03: 物理不可达直接返回空结果, 严禁抛异常或生成负阻值/NaN
  if (vout <= 0 || vfb <= 0 || vfb >= vout) return [];
  const rtCandidates = generateRTCandidates(customE6, inventory);
  const rbValues = getRbValues(rbMode, inventory);
  const idealK = (vout / vfb) - 1;
  const results = [];
  rbValues.forEach(rb => {
    rtCandidates.forEach(c => {
      const actualVout = vfb * (1 + c.rt / rb);
      const error = actualVout - vout;
      const errorMV = error * 1000;
      const errorPercent = (error / vout) * 100;
      // 下界: 容差=0 时要求精确相等(下界0); 容差>0 时允许轻微欠压至 -1% (刻意设计: 欠压优于过压)
      // bug#6(2026-11-20 四端同步修复): 容差边界浮点噪声会把精确解拒之门外
      // (如 0.6*(1+10/20)=0.8999...→ep=-1.2e-14 在 tolerance=0 时丢失教科书解)。
      const EP_EPS = 1e-9;
      const lowerBound = ((tolerance === 0) ? 0 : -1) - EP_EPS;
      if (errorPercent >= lowerBound && errorPercent <= tolerance + EP_EPS) {
        const types = new Set(c.resistors).size;
        const commonScore = c.resistors.filter(r => COMMON_RESISTORS.includes(r)).length;
        results.push({
          rt: c.rt,
          rb,
          actualVout,
          errorMV,
          errorPercent,
          method: c.method,
          resistors: c.resistors,
          resistorTypes: types,
          commonScore,
          resistorCount: c.resistors.length
        });
      }
    });
  });
  // 排序（与 Python _dcdc_sort_key 对齐）
  // preferParallel=true：并联组整体排在串联组之前（PCB 预留并联电容位，免改板，见 DESIGN_DECISIONS.md 第七节）
  const methodRank = r => (preferParallel && (r.method === '并联' || r.method === '三并')) ? 0 : 1;
  results.sort((a, b) => {
    if (a.resistorCount !== b.resistorCount) return a.resistorCount - b.resistorCount;
    if (preferParallel) {
      const ma = methodRank(a), mb = methodRank(b);
      if (ma !== mb) return ma - mb;
    }
    const typeOf = e => Math.abs(e) < 0.001 ? 0 : (e > 0 ? 1 : 2);
    const ta = typeOf(a.errorMV), tb = typeOf(b.errorMV);
    if (ta !== tb) return ta - tb;
    if (Math.abs(a.errorPercent) !== Math.abs(b.errorPercent)) return Math.abs(a.errorPercent) - Math.abs(b.errorPercent);
    if (a.resistorTypes !== b.resistorTypes) return a.resistorTypes - b.resistorTypes;
    return b.commonScore - a.commonScore;
  });
  return results;
}

/* ====== 元器件拆解 ====== */
function disassembleResistorCalc(target, precision, options) {
  options = options || {};
  const input = new Set();
  if (options.e6)  generateResArray(E6_BASE_FULL).forEach(r => input.add(r));
  if (options.e12) generateResArray(E12_BASE).forEach(r => input.add(r));
  if (options.e24) generateResArray(E24_BASE).forEach(r => input.add(r));
  if (options.e96) generateResArray(E96_BASE).forEach(r => input.add(r));
  if (options.custom && options.custom.length) {
    options.custom.forEach(r => { if (r > 0 && isFinite(r)) input.add(r); });  // 仅收正数, 排除 0/负/NaN
  }
  if (input.size === 0) generateResArray(E6_BASE_FULL).forEach(r => input.add(r));
  const unique = [...input].sort((a, b) => a - b);
  const results = [];
  const seen = new Set();

  unique.forEach(r => {
    const rounded = Math.round(r * 1000) / 1000;
    if (rounded > 0) {
      const err = Math.abs(rounded - target) / target;
      if (err <= precision) {
        const key = `${rounded}|单`;
        if (!seen.has(key)) {
          seen.add(key);
          results.push({ resistors: [rounded], total: rounded, method: '单个电阻', error: err });
        }
      }
    }
  });

  for (let i = 0; i < unique.length; i++) {
    for (let j = i; j < unique.length; j++) {
      const r1 = Math.round(unique[i] * 1000) / 1000;
      const r2 = Math.round(unique[j] * 1000) / 1000;
      const sv = Math.round((r1 + r2) * 1000) / 1000;
      const err = Math.abs(sv - target) / target;
      if (err <= precision) {
        const lo = Math.min(r1, r2), hi = Math.max(r1, r2);
        const key = `${lo},${hi}|串`;
        if (!seen.has(key)) {
          seen.add(key);
          results.push({ resistors: [r1, r2], total: sv, method: '串联', error: err });
        }
      }
    }
  }

  const small = unique.filter(r => r <= 1000);
  for (let i = 0; i < small.length; i++) {
    for (let j = i; j < small.length; j++) {
      const r1 = small[i], r2 = small[j];
      if (!r1 || !r2) continue;
      const pv = parallelResistance(r1, r2);
      if (pv !== null) {
        const rounded = Math.round(pv * 1000) / 1000;
        const err = Math.abs(rounded - target) / target;
        if (err <= precision) {
          const lo = Math.min(r1, r2), hi = Math.max(r1, r2);
          const key = `${lo},${hi}|并`;
          if (!seen.has(key)) {
            seen.add(key);
            results.push({ resistors: [r1, r2], total: rounded, method: '并联', error: err });
          }
        }
      }
    }
  }

  // 排序 (规格 5.3 / QUIRK-012 + 同分决胜): 主序按误差升序;
  // 同分时按 颗数 > 拓扑(单个电阻<并联<串联) > 归一化阻值 决胜
  const topoRank = { '单个电阻': 0, '并联': 1, '串联': 2 };
  results.sort((a, b) => {
    if (a.error !== b.error) return a.error - b.error;
    if (a.resistors.length !== b.resistors.length) return a.resistors.length - b.resistors.length;
    const ta = topoRank[a.method], tb = topoRank[b.method];
    if (ta !== tb) return ta - tb;
    const ra = a.resistors.slice().sort((x, y) => x - y);
    const rb = b.resistors.slice().sort((x, y) => x - y);
    for (let i = 0; i < Math.min(ra.length, rb.length); i++) {
      if (ra[i] !== rb[i]) return ra[i] - rb[i];
    }
    return ra.length - rb.length;
  });
  return results;
}

module.exports = {
  generateResArray,
  generateE6Resistors,
  seriesResistance,
  parallelResistance,
  generateRTCandidates,
  getRtCandidates,
  getRbValues,
  calculateDCDCResistors,
  parseCustomResistors,
  disassembleResistorCalc
};