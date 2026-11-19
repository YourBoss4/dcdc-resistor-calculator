/**
 * 元器件拆解页
 * 完整沿用 V4 网页原版功能, 写法最简化以降低白屏概率
 */
const { disassembleResistorCalc } = require('../../utils/calc');
const { fmt } = require('../../utils/format');

const PAGE_SIZE = 60;
const RESULT_MAX = 300;

Page({
  data: {
    target: '14.7',
    tolerance: '1',
    custom: '',
    series: { e6: true, e12: false, e24: false, e96: false, custom: true },

    hasResults: false,
    allResults: [],
    shownResults: [],
    page: 1,
    hasMore: false,
    computing: false,
    toastText: '',

    // QUIRK-G 截断提示: totalCount=真实符合数(截断前), truncated=是否超过 RESULT_MAX
    truncated: false,
    totalCount: 0,
  },

  onLoad() {},

  onShow() {
    if (typeof this.getTabBar === 'function' && this.getTabBar()) {
      this.getTabBar().setData({ selected: 1 });
    }
  },

  onInputTarget(e)    { this.setData({ target: e.detail.value }); },
  onInputTolerance(e) { this.setData({ tolerance: e.detail.value }); },
  onInputCustom(e)    { this.setData({ custom: e.detail.value }); },

  pickTolerance(e) {
    this.setData({ tolerance: String(e.currentTarget.dataset.val) });
  },

  toggleSeries(e) {
    const k = e.currentTarget.dataset.key;
    const cur = this.data.series;
    cur[k] = !cur[k];
    this.setData({ series: cur });
  },

  onCalculate() {
    const target = parseFloat(this.data.target);
    const tolRaw = parseFloat(this.data.tolerance);
    if (isNaN(tolRaw)) {
      return this.toast('请输入有效的误差范围');
    }
    const precision = tolRaw / 100;

    if (!target || target <= 0) {
      return this.toast('请输入有效的目标电阻值');
    }
    if (precision < 0 || precision > 0.1) {
      return this.toast('误差范围应在 0~10% 之间（0% 表示必须精确相等）');
    }

    let custom = null;
    if (this.data.custom.trim()) {
      // 仅逗号区隔; 仅收正数(>0) 且为合法数字; 识别并丢弃 0/负数/非法字符
      custom = this.data.custom.split(',')
        .map(s => s.trim())
        .filter(s => /^\d+(\.\d+)?$/.test(s))
        .map(Number)
        .filter(n => n > 0 && isFinite(n));
    }

    const s = this.data.series;
    const opts = {
      e6:    s.e6,
      e12:   s.e12,
      e24:   s.e24,
      e96:   s.e96,
      custom: (s.custom && custom && custom.length) ? custom : null
    };

    this.setData({ computing: true });

    setTimeout(() => {
      try {
        const allRaw = disassembleResistorCalc(target, precision, opts);
        const totalCount = allRaw.length;
        const results = allRaw.slice(0, RESULT_MAX);
        const truncated = totalCount > RESULT_MAX;
        const decorated = results.map((r, i) => {
          const resistorsStr = r.resistors.map(x => fmt(x, 1)).join(' 和 ');
          const totalStr = fmt(r.total, 3);
          const errPct = r.error * 100;
          return {
            uid: 'r_' + i,
            totalStr,
            errPctStr: fmt(errPct, 2) + '%',
            resistorsStr,
            method: r.method,
            methodClass: r.method === '单个电阻' ? 'method-single'
              : (r.method === '串联' ? 'method-series' : 'method-parallel'),
            errType: errPct === 0 ? 'zero' : (errPct > 0 ? 'pos' : 'neg')
          };
        });

        const shown = decorated.slice(0, PAGE_SIZE);
        this.setData({
          hasResults: true,
          allResults: decorated,
          shownResults: shown,
          page: 1,
          hasMore: decorated.length > PAGE_SIZE,
          computing: false,
          truncated,
          totalCount
        }, () => {
          this.scrollToResults();
        });
      } catch (err) {
        this.setData({ computing: false });
        this.toast('计算出错: ' + (err && err.message || '未知'));
      }
    }, 16);
  },

  scrollToResults() {
    const q = wx.createSelectorQuery().in(this);
    q.select('.results').boundingClientRect();
    q.exec(res => {
      if (res && res[0] && res[0].top) {
        wx.pageScrollTo({ scrollTop: res[0].top - 20, duration: 200 });
      }
    });
  },

  onLoadMore() {
    const next = this.data.page + 1;
    const shown = this.data.allResults.slice(0, next * PAGE_SIZE);
    this.setData({
      shownResults: shown,
      page: next,
      hasMore: this.data.allResults.length > shown.length
    });
  },

  onClear() {
    this.setData({ hasResults: false, allResults: [], shownResults: [], page: 1, hasMore: false });
    wx.showToast({ title: '已清空', icon: 'none', duration: 1000 });
  },

  onCopyOne(e) {
    const it = e.detail.item;
    if (!it) return;
    const txt = it.method + ': ' + it.resistorsStr + ' = ' + it.totalStr + 'kΩ (误差 ' + it.errPctStr + ')';
    wx.setClipboardData({
      data: txt,
      success: () => this.toast('已复制到剪贴板')
    });
  },

  onShareOne() {},

  onCopyAll() {
    const list = this.data.allResults;
    if (!list.length) return;
    const lines = ['元器件拆解结果', '===================='];
    list.forEach((r, i) => {
      lines.push(
        (String(i + 1).padStart(3, ' ')) + ' | ' +
        r.method + ' ' + r.resistorsStr + ' = ' + r.totalStr + 'kΩ (' + r.errPctStr + ')'
      );
    });
    wx.setClipboardData({
      data: lines.join('\n'),
      success: () => this.toast('已复制 ' + list.length + ' 组方案到剪贴板')
    });
  },

  toast(text) {
    this.setData({ toastText: text });
    setTimeout(() => this.setData({ toastText: '' }), 1600);
  },

  onShareAppMessage() {
    return {
      title: '电阻拆解: 把目标值拆成标准电阻组合',
      path: '/pages/disassemble/disassemble'
    };
  },
  onShareTimeline() {
    return {
      title: '元器件拆解计算器, 一键找到标准电阻组合',
      query: ''
    };
  }
});