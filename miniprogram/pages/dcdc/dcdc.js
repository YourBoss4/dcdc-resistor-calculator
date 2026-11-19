/**
 * DCDC 分压计算页
 * 移植自 V4 mobile HTML, 适配小程序生命周期与 setData 性能约束.
 */
const { calculateDCDCResistors } = require('../../utils/calc');
const { fmtVout, fmtRT, fmtMV, fmtPct, fmtR } = require('../../utils/format');

const PAGE_SIZE = 60;        // 每页展示数量, 控制 setData 体积
const RESULT_MAX = 300;      // 最多展示的结果数 (排序后截断, 防止 setData 卡顿)

Page({
  data: {
    vout: '3.3',
    vfb: '0.6',
    tolerance: '3',
    customE6: '',

    voutPreset: '3.3',
    vfbPreset: '0.6',
    tolerancePreset: '3',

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

    // 顶部电路示意图 (Canvas) 绑定的数据
    diagramVout: '3.3',
    diagramVfb: '0.6',
    diagramRt: '',
    diagramRb: '',
    diagramMethod: '',
    diagramResistors: '',

    // DCDC 电阻系列 (沿用原网页, 默认 E6 开启; 切换不影响计算, 仅作指示)
    dcdcSeriesE6: true
  },

  onLoad() {},

  onShow() {
    if (typeof this.getTabBar === 'function' && this.getTabBar()) {
      this.getTabBar().setData({ selected: 0 });
    }
  },

  /* ====== 表单输入 ====== */
  onInputVout(e)        { this.setData({ vout: e.detail.value, voutPreset: '', diagramVout: e.detail.value }); },
  onInputVfb(e)         { this.setData({ vfb: e.detail.value, vfbPreset: '', diagramVfb: e.detail.value }); },
  onInputTolerance(e)   { this.setData({ tolerance: e.detail.value, tolerancePreset: '' }); },
  onInputCustom(e)      { this.setData({ customE6: e.detail.value }); },

  pickVout(e) {
    const v = e.currentTarget.dataset.val;
    this.setData({ vout: String(v), voutPreset: String(v), diagramVout: String(v) });
  },
  pickVfb(e) {
    const v = e.currentTarget.dataset.val;
    this.setData({ vfb: String(v), vfbPreset: String(v), diagramVfb: String(v) });
  },
  pickTolerance(e) {
    const v = e.currentTarget.dataset.val;
    this.setData({ tolerance: String(v), tolerancePreset: String(v) });
  },

  /* DCDC 电阻系列切换 (沿用原网页 UI, 仅作指示) */
  toggleDcdcSeries(e) {
    const k = e.currentTarget.dataset.key;
    const map = { e6: 'dcdcSeriesE6' };
    const key = map[k];
    if (key) this.setData({ [key]: !this.data[key] });
  },

  /* ====== 计算 ====== */
  onCalculate() {
    const vout = parseFloat(this.data.vout);
    const vfb = parseFloat(this.data.vfb);
    const tolRaw = parseFloat(this.data.tolerance);
    if (isNaN(tolRaw)) {
      return this.toast('请输入有效的误差范围');
    }
    const tolerance = tolRaw;

    if (!vout || !vfb || vout <= 0 || vfb <= 0) {
      return this.toast('请输入有效的 Vout 与 VFB');
    }
    if (vfb >= vout) {
      return this.toast('VFB 必须小于 Vout');
    }
    if (tolerance < 0 || tolerance > 50) {
      return this.toast('误差范围应在 0~50% 之间（0% 表示必须精确相等）');
    }

    let customE6 = null;
    if (this.data.customE6.trim()) {
      // 仅逗号区隔; 仅收正数(>0) 且为合法数字; 识别并丢弃 0/负数/非法字符
      // (如 "1a0" 不再被 parseFloat 误读为 1)
      customE6 = this.data.customE6.split(',')
        .map(s => s.trim())
        .filter(s => /^\d+(\.\d+)?$/.test(s))
        .map(Number)
        .filter(n => n > 0 && isFinite(n));
    }

    this.setData({ computing: true });

    // 下一帧执行, 避免阻塞 UI
    setTimeout(() => {
      try {
        const allRaw = calculateDCDCResistors(vout, vfb, tolerance, customE6);
        const totalCount = allRaw.length;
        const results = allRaw.slice(0, RESULT_MAX);
        const truncated = totalCount > RESULT_MAX;
        const decorated = results.map((r, i) => Object.assign({}, r, {
          uid: 'd_' + i,
          rtStr: fmtRT(r.rt),
          rbStr: fmtR(r.rb),
          voutStr: fmtVout(r.actualVout),
          errMVStr: fmtMV(r.errorMV),
          errPctStr: fmtPct(r.errorPercent),
          resistorsStr: r.resistors.map(x => fmtR(x)).join(', '),
          errType: Math.abs(r.errorMV) < 0.001 ? 'zero' : (r.errorMV > 0 ? 'pos' : 'neg'),
          methodClass: r.method === '单颗' ? 'method-single' : (r.method === '串联' ? 'method-series' : 'method-parallel')
        }));

        const shown = decorated.slice(0, PAGE_SIZE);
        const best = decorated[0] || null;
        this.setData({
          hasResults: true,
          allResults: decorated,
          shownResults: shown,
          page: 1,
          hasMore: decorated.length > PAGE_SIZE,
          computing: false,
          truncated,
          totalCount,
          // 回填顶部电路示意图: 最优解 (Top1)
          diagramVout: String(vout),
          diagramVfb: String(vfb),
          diagramRt: best ? best.rtStr : '',
          diagramRb: best ? best.rbStr : '',
          diagramMethod: best ? best.method : '',
          diagramResistors: best ? best.resistorsStr : ''
        }, () => {
          // 滚动到结果区
          this.scrollToResults();
        });
      } catch (err) {
        this.setData({ computing: false });
        this.toast('计算出错: ' + (err.message || '未知错误'));
      }
    }, 16);
  },

  scrollToResults() {
    const query = wx.createSelectorQuery().in(this);
    query.select('.results').boundingClientRect();
    query.exec(res => {
      if (res && res[0] && res[0].top > 0) {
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

  /* ====== 操作 ====== */
  onClear() {
    this.setData({
      hasResults: false,
      allResults: [],
      shownResults: [],
      page: 1,
      hasMore: false
    });
    wx.showToast({ title: '已清空', icon: 'none', duration: 1000 });
  },

  onCopyOne(e) {
    const it = e.detail.item;
    if (!it) return;
    const txt = `Vout=${it.voutStr}V  误差=${it.errMVStr}mV(${it.errPctStr}%)  RT=${it.rtStr}kΩ(${it.method}, ${it.resistorsStr})  RB=${it.rbStr}kΩ`;
    wx.setClipboardData({
      data: txt,
      success: () => this.toast('已复制到剪贴板')
    });
  },

  onShareOne() { /* 子组件内已有 */ },

  /* 点击结果卡片: 把该方案标注到顶部电路图 */
  onSelectOne(e) {
    const it = e.detail.item;
    if (!it) return;
    this.setData({
      diagramVout: it.voutStr,
      diagramRt: it.rtStr,
      diagramRb: it.rbStr,
      diagramMethod: it.method,
      diagramResistors: it.resistorsStr
    });
    this.toast('已标到电路图');
    wx.pageScrollTo({ scrollTop: 0, duration: 260 });
  },

  onCopyAll() {
    const list = this.data.allResults;
    if (!list.length) return;
    const lines = ['DCDC 分压电阻计算结果', '===================='];
    list.forEach((r, i) => {
      lines.push(`${String(i + 1).padStart(3, ' ')} | Vout=${r.voutStr}V  Δ=${r.errMVStr}mV(${r.errPctStr}%)  RT=${r.rtStr}kΩ  RB=${r.rbStr}kΩ  ${r.method}  使用: ${r.resistorsStr}`);
    });
    wx.setClipboardData({
      data: lines.join('\n'),
      success: () => wx.showModal({
        title: '结果已复制',
        content: '小程序无法直接保存文件, 内容已复制到剪贴板, 粘贴到文本编辑器另存为 .txt 即可.',
        showCancel: false,
        confirmText: '我知道了'
      })
    });
  },

  toast(text) {
    this.setData({ toastText: text });
    setTimeout(() => this.setData({ toastText: '' }), 1600);
  },

  /* ====== 分享 ====== */
  onShareAppMessage() {
    return {
      title: 'DCDC 分压电阻一键计算, 工程师随身工具',
      path: '/pages/dcdc/dcdc',
      imageUrl: ''
    };
  },
  onShareTimeline() {
    return {
      title: 'DCDC 分压电阻计算器, 纯前端秒出结果',
      query: ''
    };
  }
});