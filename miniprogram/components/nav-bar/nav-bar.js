Component({
  properties: {
    title: {
      type: String,
      value: '',
    },
  },

  data: {
    statusBarHeight: 20,
    navBarHeight: 44,
    capsuleWidth: 87,
    bgColor: '#6366f1',
  },

  lifetimes: {
    attached() {
      this.updateLayout();
      this.themeChangeHandler = (res) => {
        this.setTheme(res.theme);
      };
      wx.onThemeChange(this.themeChangeHandler);
    },

    detached() {
      if (this.themeChangeHandler) {
        wx.offThemeChange(this.themeChangeHandler);
      }
    },
  },

  methods: {
    updateLayout() {
      const sys = wx.getSystemInfoSync();
      const menu = wx.getMenuButtonBoundingClientRect();
      const statusBarHeight = sys.statusBarHeight || 20;
      const navBarHeight = menu.height
        ? (menu.top - statusBarHeight) * 2 + menu.height
        : 44;
      const capsuleWidth = menu.width || 87;
      this.setData({
        statusBarHeight,
        navBarHeight,
        capsuleWidth,
      });
      this.setTheme(sys.theme);
    },

    setTheme(theme) {
      const bgColor = theme === 'dark' ? '#1a1d26' : '#6366f1';
      this.setData({ bgColor });
    },
  },
});
