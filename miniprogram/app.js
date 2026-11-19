/**
 * 全局入口 & 全局数据
 * - 极简设计: 计算全在前端, 无需后端
 * - 全局数据只保存主题偏好与版本号
 */
App({
  globalData: {
    version: '1.0.0',
    appName: 'DCDC电阻计算器',
    motto: '分压计算 · 元件拆解 · 纯前端'
  },

  onLaunch() {
    // 读偏好, 可用于后续根据用户选择恢复默认参数
    try {
      const prefs = wx.getStorageSync('dcdc.prefs.v1');
      this.globalData.prefs = prefs || {};
    } catch (e) {
      this.globalData.prefs = {};
    }
  },

  onShow() { /* 进入前台 */ },
  onHide() { /* 进入后台 */ }
});