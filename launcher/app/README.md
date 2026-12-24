# Quiddre Mobile · 桌面 APK

把 `launcher/prototype/system.html` 这张自绘的表面层装进一个 APK，让它能躺在一台真实手机的桌面上跑。

包名 `com.quiddre.launcher`，显示名 `Quiddre Mobile`，版本 `0.1.0`（versionCode 1）。

## 这是什么，不是什么

**是**：一个 WebView 外壳的 Launcher。原生侧只有一个 Activity，负责全屏、加载本地 HTML、把返回键和 TTS 桥给页面。系统的样子 100% 在 `assets/index.html` 里，改界面不用动 Java。

**不是**：Android 的替代品，也不是系统镜像。内核、驱动、HAL 全是这台手机自己的 Android。这一层只接管“桌面长什么样”和“应用怎么被叫起来”。

所以它能办到：装上一台普通安卓机，按 Home 就进“掌心环”，再也不会看到图标网格。
它办不到：换内核、改驱动、绕开厂商的闭源 GPU。

## 为什么没有 gradle

本机没有 Android Studio 也没有 gradle 缓存，但 `sdk/build-tools/34.0.0` 和 `platforms/android-34` 都在。所以整条链是手搓的：

```
make_icons.ps1 → aapt2 compile → aapt2 link（含 assets）
              → javac --release 8 → d8 → 塞 classes.dex 进 apk
              → zipalign -p 4 → apksigner sign
```

一条命令出包：

```powershell
$env:QUIDDRE_KS_PASS = '<签名口令>'
pwsh -File build.ps1
```

产物 `QuiddreMobile-0.1.0.apk`，约 53 KB。签名用 `~/.quiddre/quiddre.jks`（alias `quiddre`），与其他 Quiddre 安卓包同一把密钥，保证覆盖升级。**keystore 与口令不进仓库**，口令走环境变量 `QUIDDRE_KS_PASS`，路径可用 `QUIDDRE_KS` 覆盖。

## 踩过的坑（改之前先看这里）

| 现象 | 原因 | 处理 |
| --- | --- | --- |
| d8 报 `NullPointerException: String.length() ... null` | build-tools 34 的 d8 8.2.2-dev 在遇到“内部类 + 隐式外部引用”和 `ValueCallback` 实现类时会在写 dex 阶段崩 | 所有回调拆成同包顶层类（`QBridge`/`QTts`），返回键改成让页面反向调用 `QNative.exitIfHome()`，彻底不用 `ValueCallback` |
| `JAVA_HOME is set to an invalid directory` | 环境里 `JAVA_HOME` 指向一个已删除的 jdk-17 | `build.ps1` 自动探测，探测不到就退回 `javac` 所在目录 |
| 锁屏、背景层挤在左上角 | `inset:0` 简写 Android 7 的 WebView 不认 | 全站展开成 `top/right/bottom/left` |
| 六个应用只出来四个，两端被裁 | `.oi` 的 `left/top` 已经定位，`setOrbit` 又 `translate` 一次，半径翻倍 | 节点以核心为原点，`left/top` 归零，只做一次 `translate` |
| 整页按 980 宽排版 | `setUseWideViewPort(false)` 让 viewport meta 失效 | 改 `true` |

## 真机适配

页面按 390×844 的逻辑画布写死像素坐标。真机上不重排，而是整体等比缩放：

```css
.phone{transform:scale(var(--fit,1));}
/* --fit = min(innerWidth/390, innerHeight/844) */
```

这样 `CY=520`、权限弧的 `r=99/92/85` 这些绝对数值全部继续有效，不同屏高不会把核心压到 dock 上。手机上去掉版权条和操作提示文字。

## 兼容性

- minSdk 21，targetSdk 34，compileSdk 34
- 页面用了 Pointer Events（`pointerdown`/`pointermove`），需要 Chromium 55+ 的 WebView，实际等价于 Android 7 以上且 WebView 更新过
- 无网络依赖：字体外链在打包时被剥掉，走系统字体；不申请任何权限（连 `INTERNET` 都没有）

## 已验证

在一台 Android 7.1.2 的 RK3128 盒子上实测通过：安装、启动、开机自检、锁屏、解锁、点核心展开六个应用、按返回键收层不退出、沉浸式全屏生效。

没在真手机上跑过 —— 手势的左右边缘内划会跟全面屏手势抢，这个需要真机调。

## 文件

```
AndroidManifest.xml            清单：LAUNCHER + HOME 双入口，竖屏锁定
build.ps1                      一键打包
make_icons.ps1                 五档图标生成（程序化画 Q 环）
src/com/quiddre/launcher/
    MainActivity.java          宿主：全屏、WebView、返回键、TTS
    QBridge.java               页面可调的系统能力（speak/toast/exitIfHome）
    QTts.java                  TTS 初始化回调
res/values/strings.xml
res/values/styles.xml          全屏无标题主题
assets/index.html              由 prototype/system.html 打包时同步生成
```
