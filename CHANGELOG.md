# 变更记录

## 2026-12-24 · 0.1.0-dev

桌面第一次真正装进手机：**`QuiddreMobile-0.1.0.apk`**（52.8 KB，已签名）。

- 新增 `launcher/app/`：不依赖 gradle 的 APK 工程，走 aapt2 → javac → d8 → zipalign → apksigner 手工链，`build.ps1` 一条命令出包
- `MainActivity` 只做宿主：全屏沉浸、加载 `assets/index.html`、把返回键和 TTS 桥给页面，原生侧不画一个像素
- 清单同时声明 `LAUNCHER` 与 `HOME`，装上就是桌面，也能被选成默认桌面
- 页面接 `QNative.speak()`，语音改走系统 TTS（WebView 的 `speechSynthesis` 在安卓上经常不出声）
- 新增 `make_icons.ps1`：图标用 System.Drawing 程序化生成五档 PNG，仓库不存二进制
- 修掉三个只在真机上才暴露的问题：
  - `inset:0` 简写在 Android 7 的 WebView 上不生效，导致锁屏和背景层挤在左上角 —— 全部展开成四边
  - 掌心环节点被算了两次位移，半径翻倍，六个应用里有两个直接飞出屏幕 —— 改为以核心为原点只做一次 `translate`
  - `useWideViewPort(false)` 让 viewport meta 失效，整页按 980 宽排版 —— 改为 `true`
- 新增真机适配：390×844 逻辑画布按 `min(vw/390, vh/844)` 等比缩放，像素坐标全部保持有效；手机上去掉版权条与说明文字
- 六个应用之间原来会重叠，轨道半径 126 → 140

## 2026-12-12 · 0.1.0-dev

系统正式更名为 **Quiddre Mobile OS**（原 Quiddre OS）。

- 品牌显示名、全大写标识、界面标题、锁屏标识、启动页标题全部切换为新名
- AOSP 产品模型名与市场名改为 `Quiddre Mobile OS`
- 技术标识符保持不动：产品目标 `quiddre_x86_64`、包名前缀 `com.quiddre`、目录 `aosp/device/quiddre`、仓库名 QuiddreOS
- 品牌规范升到 v0.2，新增命名使用规则

## 2026-12-04 · 0.1.0-dev

工程底座落地。

- 新增 AOSP 产品配置：`AndroidProducts.mk`、`quiddre_x86_64.mk`、`BoardConfig.mk`
- 新增框架资源覆盖 `QuiddreFrameworksOverlay`，platform 签名
- 新增品牌资源：开机动画 45 帧、默认壁纸 webp，附生成脚本
- 新增编译脚本与模拟器启动脚本
- 新增掌心环桌面原型 `launcher/prototype/mobile.html`
