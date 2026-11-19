/**
 * 电阻逆推降本（QUIRK-015 已实施）：手动勾选系列，不自动升级。
 * 对照 core/dcdc_core.py reverse_resistor。
 * 纯函数，无 DOM 依赖。
 */

const { E6_BASE_FULL, E12_BASE, E24_BASE, MULTIPLIERS } = require('./resistor');

/* ====== 工具 ====== */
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

function round3(value) {
  return Math.round(value * 1000) / 1000;
}

function parallelResistance(r1, r2, maxRatio = 2000) {
  if (!r1 || !r2) return null;
  const ratio = Math.max(r1, r2) / Math.min(r1, r2);
  if (ratio > maxRatio) return null;
  return (r1 * r2) / (r1 + r2);
}

/* 系列等级（规格 7.3）：全 E6 > 含 E12 > 含 E24 */
const SERIES_RANK = { E6: 0, E12: 1, E24: 2 };
/* 拓扑排序：单个电阻 > 并联 > 串联 */
const TOPO_RANK = { '单个电阻': 0, '并联': 1, '串联': 2 };

/**
 * 电阻逆推：target 目标阻值 (kΩ)，precision 相对精度，series 逗号分隔多选字符串。
 * 只用勾选系列，不自动升级；空系列抛错「请至少勾选一个系列」。
 * E6 用含 1.5 的完整基值；并联比值上限 2000。
 * 返回 { series, results }，每颗电阻带 series 标签。
 */
function reverseResistor(target, precision = 0.01, series = 'E6') {
  if (!(target > 0) || !isFinite(target)) {
    throw new Error('target 必须为正有限数');
  }
  if (!(precision >= 0) || !isFinite(precision)) {
    throw new Error('precision 必须为非负有限数');
  }

  const seriesBases = { E6: E6_BASE_FULL, E12: E12_BASE, E24: E24_BASE };
  const requested = String(series).split(',').map(s => s.trim().toUpperCase()).filter(Boolean);
  if (requested.length === 0) {
    throw new Error('请至少勾选一个系列（E6/E12/E24）');
  }
  const unknown = requested.filter(s => !seriesBases[s]);
  if (unknown.length) {
    throw new Error(`未知系列: ${unknown.join(',')}`);
  }

  // 合并勾选系列生成候选池（每颗带来源标签；同值保留首个系列）。
  // 用宽倍率（含 0.1，对齐原始 Resistor_calculator3.html 的 multipliers 含 0.1）
  // 以覆盖 0.1kΩ~1000kΩ 的降本场景（RV-02）；单颗上限仍 1000kΩ（QUIRK-010）。
  const WIDE_MULTIPLIERS = [0.1, 1, 10, 100, 1000];
  const pool = [];
  const seen = new Set();
  for (const label of requested) {
    for (const base of seriesBases[label]) {
      for (const m of WIDE_MULTIPLIERS) {
        const value = Math.round(base * m * 1000) / 1000;
        if (!(value >= 0.1 && value <= 1000)) continue;
        if (!seen.has(value)) {
          seen.add(value);
          pool.push([value, label]);
        }
      }
    }
  }

  const found = [];
  // 单颗
  for (const [value, seriesLabel] of pool) {
    const rounded = round3(value);
    if (Math.abs(rounded - target) / target <= precision) {
      found.push({
        resistors: [[rounded, seriesLabel]],
        value: rounded,
        method: '单个电阻',
        series_tags: [seriesLabel]
      });
    }
  }
  // 两颗组合（同值允许；并联比值 2000）
  for (let i = 0; i < pool.length; i++) {
    const [r1, s1] = pool[i];
    for (let j = i; j < pool.length; j++) {
      const [r2, s2] = pool[j];
      const first = round3(r1), second = round3(r2);
      const seriesValue = round3(first + second);
      if (Math.abs(seriesValue - target) / target <= precision) {
        found.push({
          resistors: [[first, s1], [second, s2]],
          value: seriesValue,
          method: '串联',
          series_tags: [s1, s2]
        });
      }
      const parallelValue = parallelResistance(first, second, 2000);
      if (parallelValue !== null &&
          Math.abs(round3(parallelValue) - target) / target <= precision) {
        found.push({
          resistors: [[first, s1], [second, s2]],
          value: round3(parallelValue),
          method: '并联',
          series_tags: [s1, s2]
        });
      }
    }
  }

  if (found.length === 0) {
    return { series: null, results: [] };
  }

  // 去重（按归一化阻值 + 方法）
  const seenKeys = new Set();
  const uniqueFound = [];
  for (const item of found) {
    const key = `${item.resistors.map(r => r[0]).sort((a, b) => a - b).join(',')}|${item.method}`;
    if (!seenKeys.has(key)) {
      seenKeys.add(key);
      uniqueFound.push(item);
    }
  }

  // 排序（规格 7.3）：系列等级 > 颗数 > 误差 > 拓扑字典序 > 阻值
  uniqueFound.sort((a, b) => {
    const maxRankA = Math.max(...a.series_tags.map(s => SERIES_RANK[s]));
    const maxRankB = Math.max(...b.series_tags.map(s => SERIES_RANK[s]));
    if (maxRankA !== maxRankB) return maxRankA - maxRankB;
    if (a.resistors.length !== b.resistors.length) return a.resistors.length - b.resistors.length;
    const errA = Math.abs(a.value - target), errB = Math.abs(b.value - target);
    if (errA !== errB) return errA - errB;
    const topoA = TOPO_RANK[a.method], topoB = TOPO_RANK[b.method];
    if (topoA !== topoB) return topoA - topoB;
    const ra = a.resistors.map(r => r[0]).sort((x, y) => x - y);
    const rb = b.resistors.map(r => r[0]).sort((x, y) => x - y);
    for (let i = 0; i < Math.min(ra.length, rb.length); i++) {
      if (ra[i] !== rb[i]) return ra[i] - rb[i];
    }
    return ra.length - rb.length;
  });

  return { series: requested, results: uniqueFound };
}

module.exports = { reverseResistor };
