/**
 * 数字格式化: 保留有效小数, 避免 "3.3000000000000003"
 */
function fmt(num, decimals) {
  decimals = decimals === undefined ? 3 : decimals;
  if (typeof num !== 'number' || isNaN(num)) return '—';
  return parseFloat(num.toFixed(decimals)).toString();
}

function fmtVout(v) {
  return fmt(v, 3);
}

function fmtRT(r) {
  return fmt(r, 3);
}

function fmtMV(v) {
  return (v > 0 ? '+' : '') + fmt(v, 1);
}

function fmtPct(p) {
  return (p > 0 ? '+' : '') + fmt(p, 2);
}

function fmtR(r) {
  return fmt(r, 1);
}

module.exports = { fmt, fmtVout, fmtRT, fmtMV, fmtPct, fmtR };