/**
 * 使用帮助页
 * 内容完整沿用 V4 网页原版的「使用帮助」区块
 */
Page({
  onShow() {
    if (typeof this.getTabBar === 'function' && this.getTabBar()) {
      this.getTabBar().setData({ selected: 2 });
    }
  },

  onShareAppMessage() {
    return {
      title: 'DCDC 电阻计算器 · 工程师随身工具',
      path: '/pages/dcdc/dcdc'
    };
  },

  onShareTimeline() {
    return { title: 'DCDC 分压电阻计算 + 元器件拆解', query: '' };
  }
});