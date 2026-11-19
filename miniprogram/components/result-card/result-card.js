/**
 * 结果卡片组件
 * props:
 *   - item: 计算结果对象 (含 uid / 各 Str / errType / methodClass 等)
 *   - kind: 'dcdc' | 'dis'
 *   - index: 序号 (从 1 开始)
 */
Component({
  options: {
    multipleSlots: false,
    styleIsolation: 'apply-shared'
  },
  properties: {
    item: { type: Object, value: {} },
    kind: { type: String, value: 'dcdc' },
    index: { type: Number, value: 0 }
  },
  data: {
    mainStr: '',
    errStr: '',
    indexStr: ''
  },
  observers: {
    'item, index, kind': function(item, index, kind) {
      if (!item || !item.uid) return;
      const isDcdc = kind === 'dcdc';
      // 容错: 缺失字段显示占位 '—', 避免出现 "undefinedV"
      this.setData({
        mainStr: isDcdc
          ? ((item.voutStr || '—') + 'V')
          : ((item.totalStr || '—') + 'kΩ'),
        errStr: isDcdc ? (item.errMVStr || '—') : (item.errPctStr || '—'),
        indexStr: '#' + String(index || 0).padStart(2, '0')
      });
    }
  },
  methods: {
    onCopy() {
      this.triggerEvent('copy', { item: this.properties.item });
    },
    onShare() {
      this.triggerEvent('share', { item: this.properties.item });
    },
    onSelect() {
      this.triggerEvent('select', { item: this.properties.item });
    }
  }
});