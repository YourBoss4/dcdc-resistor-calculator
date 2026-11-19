/**
 * 本地存储: 用户偏好 (通用工具)
 * - 复用 wx.storage 同步 API (数据量小, 同步更快更简单)
 * - 历史记录功能已按需求移除, 此处仅保留偏好读写
 */
const KEY_PREFS   = 'dcdc.prefs.v1';

function getPrefs() {
  try {
    return wx.getStorageSync(KEY_PREFS) || {};
  } catch (e) {
    return {};
  }
}

function setPref(k, v) {
  const p = getPrefs();
  p[k] = v;
  wx.setStorageSync(KEY_PREFS, p);
}

module.exports = {
  getPrefs, setPref
};