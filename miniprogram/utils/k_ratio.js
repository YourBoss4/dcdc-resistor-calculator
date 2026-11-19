/**
 * K 比例基础 + 高级求解
 * 对照 core/dcdc_core.py 第五节 find_k_ratio_resistors、第六节 solve_k_ratio_advanced。
 * 全部为纯函数，无 DOM 依赖。
 */

const { ARRAY24, ARRAY96 } = require('./inventory');

/* ====== 工具: 四舍五入 ====== */
function round3(value) {
  return Math.round(value * 1000) / 1000;
}

function round6(value) {
  return Math.round(value * 1000000) / 1000000;
}

/* ====== 两电阻并联（主程序口径，比值上限 200） ====== */
function parallelResistance(r1, r2, maxRatio = 200) {
  if (!r1 || !r2) return null;
  const ratio = Math.max(r1, r2) / Math.min(r1, r2);
  if (ratio > maxRatio) return null;
  return (r1 * r2) / (r1 + r2);
}

/* ====== 二分查找（自实现 bisect_left / bisect_right） ====== */
function bisectLeft(arr, x) {
  let lo = 0, hi = arr.length;
  while (lo < hi) {
    const mid = (lo + hi) >> 1;
    if (arr[mid] < x) lo = mid + 1;
    else hi = mid;
  }
  return lo;
}

function bisectRight(arr, x) {
  let lo = 0, hi = arr.length;
  while (lo < hi) {
    const mid = (lo + hi) >> 1;
    if (arr[mid] <= x) lo = mid + 1;
    else hi = mid;
  }
  return lo;
}

/* ====== 五、K 比例设计（基础） ====== */
/**
 * 给定 k = R1/R2，反推满足比例的电阻对。
 * R2 严格取自 ARRAY24 且落在 [4,100]；R1 = round(R2 * k_step, 3) 且落在 [5,1500]。
 * 档位 [k-0.01, k, k+0.01, k+0.02, k+0.03]（k_step<=0 跳过）。
 * 误差分母是档位 k_step；strictK=true 时才用原始 k。
 * 返回每项：{ r1, r2, k_actual, k_target, error, direct }。
 */
function findKRatioResistors(k, precision = 0.001, options = {}) {
  const strictK = !!(options && options.strictK);
  if (!(k > 0) || !isFinite(k)) {
    throw new Error('k 必须为正有限数');
  }

  const fullE24 = Array.from(ARRAY24);
  const r2Candidates = ARRAY24.filter(r => r >= 4 && r <= 100);
  // 原工具的不对称多档位（负向 1 档，正向 3 档）
  const kTargets = [round6(k - 0.01), k, round6(k + 0.01), round6(k + 0.02), round6(k + 0.03)];

  const results = [];
  const seenKeys = new Set();
  for (const targetK of kTargets) {
    if (targetK <= 0) continue;
    for (const r2 of r2Candidates) {
      const r1 = round3(r2 * targetK);
      if (!(r1 >= 5 && r1 <= 1500)) continue;
      const actualK = r1 / r2;
      const denominator = strictK ? k : targetK;
      const error = Math.abs(actualK - denominator) / denominator;
      if (error <= precision) {
        const key = `${r1}|${r2}|${round6(targetK)}`;
        if (seenKeys.has(key)) continue;
        seenKeys.add(key);
        results.push({
          r1,
          r2,
          k_actual: actualK,
          k_target: targetK,
          error,
          direct: fullE24.indexOf(r1) !== -1
        });
      }
    }
  }
  results.sort((a, b) => {
    if (a.error !== b.error) return a.error - b.error;
    return a.r1 - b.r1;
  });
  return results;
}

/* ====== 六、K 比例高级求解（组合表生成） ====== */
function buildResistorCombinations(availableValues, forbidden, allowSingle, allowSeries, allowParallel2, allowParallel3) {
  const forbiddenSet = new Set(forbidden || []);
  const values = [];
  const seen = new Set();
  for (const v of availableValues) {
    if (v > 0 && isFinite(v) && !forbiddenSet.has(v) && !seen.has(v)) {
      seen.add(v);
      values.push(v);
    }
  }
  const table = {};

  function add(resistanceKohm, method, parts) {
    const rounded = round3(resistanceKohm);
    if (rounded <= 0) return;
    if (!table[rounded]) table[rounded] = [];
    table[rounded].push({ method, parts: parts.slice(), count: parts.length });
  }

  if (allowSingle) {
    for (const value of values) add(value, '单颗', [value]);
  }

  if (allowSeries) {
    for (let i = 0; i < values.length; i++) {
      const first = values[i];
      for (let j = i; j < values.length; j++) {
        const second = values[j];
        add(first + second, '串联', [first, second]);
      }
    }
  }

  if (allowParallel2) {
    for (let i = 0; i < values.length; i++) {
      const first = values[i];
      for (let j = i; j < values.length; j++) {
        const second = values[j];
        const pv = parallelResistance(first, second);
        if (pv !== null) add(pv, '并联', [first, second]);
      }
    }
  }

  if (allowParallel3) {
    for (let i = 0; i < values.length; i++) {
      const first = values[i];
      for (let j = i; j < values.length; j++) {
        const second = values[j];
        for (let k = j; k < values.length; k++) {
          const third = values[k];
          if (first && second && third) {
            const pv = 1.0 / (1.0 / first + 1.0 / second + 1.0 / third);
            add(pv, '三并', [first, second, third]);
          }
        }
      }
    }
  }

  return table;
}

/**
 * K 比例高级求解。
 * k = R1/R2，R1、R2 各自可由 单颗 / 两串 / 两并 / 三并 实现。
 * 优先级（分越小越优先）：颗数 > R1 最小优先级 > R2 最小优先级 > 误差。
 * 元件优先级函数：(0, 用户 index) / (1, E24 index) / (2, E96 index)。
 */
function solveKRatioAdvanced(targetK, options = {}) {
  const {
    tolerance = 0.0,
    userValues = null,
    forbidden = null,
    useE24 = true,
    useE96 = false,
    r1Bounds = [5.0, 1500.0],
    r2Bounds = [4.0, 100.0],
    maxParts = 2,
    r1AllowSeries = true,
    r1AllowParallel = true,
    r2AllowSeries = true,
    r2AllowParallel = true,
    maxResults = 200
  } = options;

  if (!(targetK > 0) || !isFinite(targetK)) {
    throw new Error('target_k 必须为正有限数');
  }
  if (!(tolerance >= 0) || !isFinite(tolerance)) {
    throw new Error('tolerance 必须为非负有限数');
  }
  if (![1, 2, 3].includes(maxParts)) {
    throw new Error('maxParts 只能是 1/2/3');
  }

  const forbiddenSet = new Set(forbidden || []);
  const user = (userValues || []).filter(v => v > 0 && isFinite(v) && !forbiddenSet.has(v));
  const pool = [];
  const seenPool = new Set();
  const poolSources = user.concat(useE24 ? ARRAY24 : []).concat(useE96 ? ARRAY96 : []);
  for (const v of poolSources) {
    if (!seenPool.has(v)) {
      seenPool.add(v);
      pool.push(v);
    }
  }

  function priority(value) {
    const ui = user.indexOf(value);
    if (ui !== -1) return [0, ui];
    const ai = ARRAY24.indexOf(value);
    if (ai !== -1) return [1, ai];
    const bi = ARRAY96.indexOf(value);
    return [2, bi !== -1 ? bi : 999];
  }

  /* 元组字典序比较，返回 a < b 是否成立（等价 Python tuple 比较） */
  function tupleLess(a, b) {
    const len = Math.min(a.length, b.length);
    for (let i = 0; i < len; i++) {
      if (a[i] !== b[i]) return a[i] < b[i];
    }
    return a.length < b.length;
  }

  /* 取一组 priority 元组中的最小元组 */
  function minPriority(parts) {
    let best = priority(parts[0]);
    for (let i = 1; i < parts.length; i++) {
      const p = priority(parts[i]);
      if (tupleLess(p, best)) best = p;
    }
    return best;
  }

  const allowSeries = maxParts >= 2;
  const allowParallel2 = maxParts >= 2;

  /* 延迟三并 / 渐进求解：先构建"单颗 + 两串 + 两并"组合表求解；
     仅当该层级无解且 maxParts >= 3 时才展开三并重算，避免 O(N^3) 组合爆炸。 */
  function buildTables(withParallel3) {
    const r1Table = buildResistorCombinations(
      pool, forbiddenSet, true,
      allowSeries && r1AllowSeries,
      allowParallel2 && r1AllowParallel,
      withParallel3 && r1AllowParallel);
    const r2Table = buildResistorCombinations(
      pool, forbiddenSet, true,
      allowSeries && r2AllowSeries,
      allowParallel2 && r2AllowParallel,
      withParallel3 && r2AllowParallel);
    return { r1Table, r2Table };
  }

  function solve(r1Table, r2Table) {
    const r1Values = Object.keys(r1Table).map(Number).sort((a, b) => a - b);
    const r2Keys = Object.keys(r2Table).map(Number);

    const results = [];
    for (const r2Value of r2Keys) {
      if (!(r2Value >= r2Bounds[0] && r2Value <= r2Bounds[1])) continue;
      const targetR1 = targetK * r2Value;
      const lo = targetR1 * (1 - tolerance);
      const hi = targetR1 * (1 + tolerance);
      const start = bisectLeft(r1Values, Math.max(lo, r1Bounds[0]));
      const end = bisectRight(r1Values, Math.min(hi, r1Bounds[1]));
      for (let idx = start; idx < end; idx++) {
        const r1Value = r1Values[idx];
        const actualK = r1Value / r2Value;
        const error = Math.abs(actualK - targetK) / targetK;
        if (error > tolerance) continue;
        const r1Ways = r1Table[r1Value];
        const r2Ways = r2Table[r2Value];
        for (const r1Way of r1Ways) {
          for (const r2Way of r2Ways) {
            const count = r1Way.count + r2Way.count;
            const prio = [
              count,
              minPriority(r1Way.parts),
              minPriority(r2Way.parts),
              error
            ];
            results.push({
              r1: r1Value,
              r1_way: r1Way,
              r2: r2Value,
              r2_way: r2Way,
              k_actual: actualK,
              error,
              priority: prio
            });
          }
        }
      }
    }
    return results;
  }

  // 第一层：不含三并（覆盖绝大多数场景，性能快）
  let { r1Table, r2Table } = buildTables(false);
  let results = solve(r1Table, r2Table);
  // 渐进：仅当无解且允许三并时，才展开三并重算（延迟三并）
  if (results.length === 0 && maxParts >= 3) {
    ({ r1Table, r2Table } = buildTables(true));
    results = solve(r1Table, r2Table);
  }

  results.sort((a, b) => {
    const pa = a.priority, pb = b.priority;
    for (let i = 0; i < 4; i++) {
      const x = pa[i], y = pb[i];
      if (Array.isArray(x)) {
        if (tupleLess(x, y)) return -1;
        if (tupleLess(y, x)) return 1;
      } else {
        if (x !== y) return x - y;
      }
    }
    return 0;
  });
  return results.slice(0, maxResults);
}

module.exports = {
  findKRatioResistors,
  solveKRatioAdvanced,
  buildResistorCombinations,
  bisectLeft,
  bisectRight
};
