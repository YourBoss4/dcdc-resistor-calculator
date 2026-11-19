Component({
  data: {
    selected: 0,
    color: '#5c6477',
    selectedColor: '#6366f1',
    list: [
      {
        pagePath: '/pages/dcdc/dcdc',
        text: 'DCDC',
        icon: '/images/tab_dcdc.png',
        selectedIcon: '/images/tab_dcdc_on.png'
      },
      {
        pagePath: '/pages/disassemble/disassemble',
        text: '拆解',
        icon: '/images/tab_dis.png',
        selectedIcon: '/images/tab_dis_on.png'
      },
      {
        pagePath: '/pages/help/help',
        text: '帮助',
        icon: '/images/tab_help.png',
        selectedIcon: '/images/tab_help_on.png'
      }
    ]
  },

  methods: {
    switchTab(e) {
      const { path, index } = e.currentTarget.dataset;
      wx.switchTab({ url: path });
      this.setData({ selected: index });
    }
  }
});
