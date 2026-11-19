/**
 * 电路原理示意图组件 (Canvas 2D 绘制)
 * 绘制 DCDC 分压反馈网络: Vout → RT → VFB(节点→FB) → RB → GND
 * 支持随系统深浅色主题自动重绘, 计算完成后回填实测 RT/RB 值.
 */

const CW = 260;   // 逻辑画布宽
const CH = 254;   // 逻辑画布高

const THEMES = {
  light: {
    rail:  '#1c1f2b',
    line:  '#4a4f60',
    text:  '#1c1f2b',
    muted: '#8b90a0',
    accent:'#6366f1',
    boxBg: '#ffffff',
    boxBd: '#4a4f60',
    shadow:'rgba(31,35,64,0.13)',
    glow:  'rgba(99,102,241,0.20)'
  },
  dark: {
    rail:  '#e6e8f0',
    line:  '#9aa0b4',
    text:  '#e6e8f0',
    muted: '#7a8095',
    accent:'#818cf8',
    boxBg: '#232636',
    boxBd: '#9aa0b4',
    shadow:'rgba(0,0,0,0.45)',
    glow:  'rgba(129,140,248,0.28)'
  }
};

function roundRect(ctx, x, y, w, h, r) {
  ctx.beginPath();
  ctx.moveTo(x + r, y);
  ctx.lineTo(x + w - r, y);
  ctx.arcTo(x + w, y, x + w, y + r, r);
  ctx.lineTo(x + w, y + h - r);
  ctx.arcTo(x + w, y + h, x + w - r, y + h, r);
  ctx.lineTo(x + r, y + h);
  ctx.arcTo(x, y + h, x, y + h - r, r);
  ctx.lineTo(x, y + r);
  ctx.arcTo(x, y, x + r, y, r);
  ctx.closePath();
}

Component({
  options: { styleIsolation: 'apply-shared' },

  properties: {
    vout:      { type: String, value: '' },
    vfb:       { type: String, value: '' },
    rt:        { type: String, value: '' },
    rb:        { type: String, value: '' },
    method:    { type: String, value: '' },
    resistors: { type: String, value: '' }
  },

  data: { cw: CW, ch: CH },

  lifetimes: {
    attached() {
      let theme = 'light';
      try { theme = wx.getSystemInfoSync().theme || 'light'; } catch (e) {}
      this._theme = theme === 'dark' ? 'dark' : 'light';
      this._ready = false;
      this._onTheme = (res) => {
        this._theme = (res && res.theme === 'dark') ? 'dark' : 'light';
        this._render();
      };
      if (wx.onThemeChange) wx.onThemeChange(this._onTheme);
    },
    ready() {
      this._initCanvas();
    },
    detached() {
      if (wx.offThemeChange && this._onTheme) wx.offThemeChange(this._onTheme);
      this._ctx = null;
      this._canvas = null;
    }
  },

  observers: {
    'vout, vfb, rt, rb, method, resistors': function () {
      if (this._ready) this._render();
    }
  },

  methods: {
    _initCanvas() {
      wx.createSelectorQuery().in(this)
        .select('#circuitCanvas')
        .fields({ node: true, size: true })
        .exec((res) => {
          if (!res || !res[0] || !res[0].node) return;
          const canvas = res[0].node;
          const ctx = canvas.getContext('2d');
          if (!ctx) return;
          let dpr = 2;
          try { dpr = wx.getSystemInfoSync().pixelRatio || 2; } catch (e) {}
          const w = res[0].width || CW;
          const h = res[0].height || CH;
          canvas.width = Math.round(w * dpr);
          canvas.height = Math.round(h * dpr);
          ctx.scale(dpr, dpr);
          this._canvas = canvas;
          this._ctx = ctx;
          this._w = w;
          this._h = h;
          this._ready = true;
          this._render();
        });
    },

    /* ---------- 绘制主流程 ---------- */
    _render() {
      const ctx = this._ctx;
      if (!ctx || !this._ready) return;

      const C = THEMES[this._theme];
      const cx = 100;

      ctx.clearRect(0, 0, this._w, this._h);
      ctx.lineCap = 'round';
      ctx.lineJoin = 'round';
      ctx.textBaseline = 'middle';

      // --- 纵向主干坐标 (电阻为竖向长方形: 高 58 > 宽 30) ---
      const railY  = 30;                // Vout 输出轨横线
      const rtTop  = 48,  rtBot = 106;  // RT 竖向框
      const fbY    = 126;               // VFB 节点
      const rbTop  = 146, rbBot = 204;  // RB 竖向框
      const gndY   = 226;               // GND
      const boxW   = 30;                // 电阻框宽 (竖向长方形的短边)
      const boxH   = 58;                // 电阻框高 (竖向长方形的长边, 比例约 1.93:1)

      // ===== 1. Vout 输出轨: 横线两端各缩 20, 不加端子圆点 =====
      // 竖线只从横线中点【向下】引出, 与横线构成 T 字形 (非十字交叉)
      ctx.strokeStyle = C.rail;
      ctx.lineWidth = 2.5;
      ctx.beginPath();
      ctx.moveTo(cx - 24, railY);
      ctx.lineTo(cx + 24, railY);
      ctx.stroke();

      // ===== 2. 主干竖线 (引脚: 自电阻框上下两端中点引出, 水平居中对称) =====
      ctx.strokeStyle = C.line;
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.moveTo(cx, railY);   ctx.lineTo(cx, rtTop);   // 轨 → RT 上引脚
      ctx.moveTo(cx, rtBot);   ctx.lineTo(cx, fbY - 4); // RT 下引脚 → VFB
      ctx.moveTo(cx, fbY + 4); ctx.lineTo(cx, rbTop);   // VFB → RB 上引脚
      ctx.moveTo(cx, rbBot);   ctx.lineTo(cx, gndY);    // RB 下引脚 → GND
      ctx.stroke();

      // ===== 3. 电阻 RT / RB (竖向长方形本体) =====
      this._resistor(ctx, cx - boxW / 2, rtTop, boxW, boxH, 'RT', C);
      this._resistor(ctx, cx - boxW / 2, rbTop, boxW, boxH, 'RB', C);

      // ===== 4. VFB 节点 =====
      ctx.fillStyle = C.glow;
      ctx.beginPath();
      ctx.arc(cx, fbY, 9, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = C.accent;
      ctx.beginPath();
      ctx.arc(cx, fbY, 4.2, 0, Math.PI * 2);
      ctx.fill();

      // ===== 5. FB 反馈引出线 (虚线 + 箭头) =====
      const fbEndX = 40;
      ctx.save();
      ctx.setLineDash([4, 3]);
      ctx.strokeStyle = C.line;
      ctx.lineWidth = 1.6;
      ctx.beginPath();
      ctx.moveTo(cx - 5, fbY);
      ctx.lineTo(fbEndX, fbY);
      ctx.stroke();
      ctx.restore();

      // 箭头 (指向左, 即指向芯片)
      ctx.strokeStyle = C.line;
      ctx.lineWidth = 1.6;
      ctx.beginPath();
      ctx.moveTo(fbEndX, fbY);
      ctx.lineTo(fbEndX + 7, fbY - 4);
      ctx.moveTo(fbEndX, fbY);
      ctx.lineTo(fbEndX + 7, fbY + 4);
      ctx.stroke();

      // FB 标签
      ctx.fillStyle = C.muted;
      ctx.font = '500 10px -apple-system, "PingFang SC", sans-serif';
      ctx.textAlign = 'center';
      ctx.fillText('FB', (fbEndX + cx) / 2, fbY - 10);

      // ===== 6. GND 接地符号 =====
      ctx.strokeStyle = C.line;
      ctx.lineWidth = 2;
      const gndWidths = [40, 26, 13];
      gndWidths.forEach((gw, i) => {
        const y = gndY + i * 6;
        ctx.beginPath();
        ctx.moveTo(cx - gw / 2, y);
        ctx.lineTo(cx + gw / 2, y);
        ctx.stroke();
      });
      ctx.fillStyle = C.muted;
      ctx.font = '500 10px -apple-system, "PingFang SC", sans-serif';
      ctx.textAlign = 'center';
      ctx.fillText('GND', cx + 52, gndY + 5);

      // ===== 7. 右侧参数标注 =====
      const lx = 152;
      ctx.textAlign = 'left';

      const label = (t, y) => {
        ctx.fillStyle = C.muted;
        ctx.font = '500 10px -apple-system, "PingFang SC", sans-serif';
        ctx.fillText(t, lx, y);
      };
      const value = (t, y, color) => {
        ctx.fillStyle = color || C.text;
        ctx.font = '600 13px -apple-system, "PingFang SC", sans-serif';
        ctx.fillText(t, lx, y);
      };

      const d = this.properties;

      // Vout (输出轨右侧, 垂直居中于横线)
      label('Vout', 20);
      value(d.vout ? d.vout + ' V' : '—', 36, C.accent);

      // RT (竖向框右侧: 说明 + 值 + 组合方式)
      label('上偏置电阻', 64);
      value(d.rt ? d.rt + ' kΩ' : '—', 80);
      ctx.fillStyle = C.muted;
      ctx.font = '400 10px -apple-system, "PingFang SC", sans-serif';
      if (d.method) {
        const sub = d.resistors ? d.method + ' ' + d.resistors : d.method;
        ctx.fillText(sub, lx, 94);
      } else {
        ctx.fillText('待计算', lx, 94);
      }

      // VFB (节点右侧, 垂直居中于节点)
      label('VFB', 118);
      value(d.vfb ? d.vfb + ' V' : '—', 134);

      // RB (竖向框右侧: 说明 + 值)
      label('下偏置电阻', 167);
      value(d.rb ? d.rb + ' kΩ' : '—', 183);
    },

    /* ---------- 电阻符号 ---------- */
    _resistor(ctx, x, y, w, h, name, C) {
      // 阴影
      ctx.save();
      ctx.shadowColor = C.shadow;
      ctx.shadowBlur = 8;
      ctx.shadowOffsetY = 2;
      ctx.fillStyle = C.boxBg;
      roundRect(ctx, x, y, w, h, 6);
      ctx.fill();
      ctx.restore();

      // 边框
      ctx.strokeStyle = C.boxBd;
      ctx.lineWidth = 2;
      roundRect(ctx, x, y, w, h, 6);
      ctx.stroke();

      // 代号 (竖向框内居中, 字号随框宽收窄)
      ctx.fillStyle = C.text;
      ctx.font = '600 12px -apple-system, "PingFang SC", sans-serif';
      ctx.textAlign = 'center';
      ctx.fillText(name, x + w / 2, y + h / 2);
    }
  }
});