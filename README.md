# Quiddre Mobile OS

基于 AOSP 的独立安卓系统。目标平台为 x86_64 虚拟设备，不绑定任何具体机型，编出来直接跑在模拟器或虚拟机里。

系统正式名称 **Quiddre Mobile OS**，2026-12-12 由原「Quiddre OS」更名。品牌简称 Quiddre Mobile，代码与标识符沿用 `quiddre`。

## 定位

Quiddre Mobile OS 是 AOSP 的定制发行版，不是从零写内核。它由四层构成：

- 品牌层：开机动画、默认壁纸、系统字体、预装应用、`关于手机` 信息
- 框架层：SystemUI、Settings、framework-res 的配色与控件风格
- 桌面层：Quiddre Launcher，作为默认桌面
- 交付层：release 签名、OTA 配置、编译脚本

设备层不在本期范围内，因此没有机型适配的坑，也不受硬件限制。

## 下载

桌面外壳已经能装到安卓设备上，不必等整个系统编出来：

**[Quiddre Mobile 0.1.0 APK](https://github.com/lzm-Python/quiddre-os/releases/download/mobile-0.1.0/QuiddreMobile-0.1.0.apk)** · 54,118 字节 · SHA-256 `45d0d058...025c24`

包名 `com.quiddre.launcher`，minSdk 21，不申请任何权限，双 intent-filter（普通应用 + 默认桌面）。装法与已验环境见 [mobile-0.1.0 发布说明](https://github.com/lzm-Python/quiddre-os/releases/tag/mobile-0.1.0)。

## 目录

```
aosp/device/quiddre/quiddre_x86_64/   产品配置（product makefile、BoardConfig、overlay）
aosp/vendor/quiddre/branding/         品牌资源（开机动画、壁纸、字体）
launcher/app/                         Android 桌面外壳工程（手工打包链，产出可安装 APK）
launcher/prototype/                   掌心环桌面原型（单文件 HTML，可直接打开）
launcher/prototype/_pack/             界面本体的 gzip+base64 分片与还原脚本
scripts/                              编译脚本、模拟器启动脚本
docs/                                 路线图、品牌规范、设计说明
assets/                               设计源图与资源生成脚本
```

`launcher/app` 是能独立出包的部分，不依赖 AOSP 编译。要重新打一个 APK，在 `launcher/app` 目录下设好签名口令环境变量，跑 `build.ps1` 即可；它只用 Android SDK 的 aapt2 / d8 / zipalign / apksigner，不需要 gradle。

## 命名约定

对外显示一律用 Quiddre Mobile OS 全称。技术标识符不跟着改，避免牵动构建路径与历史包：

| 用途 | 值 |
| --- | --- |
| 系统显示名 | Quiddre Mobile OS |
| 全大写标识 | QUIDDRE MOBILE OS |
| 品牌简称 | Quiddre Mobile |
| AOSP 产品目标 | quiddre_x86_64 |
| 厂商名 | Quiddre |
| 包名前缀 | com.quiddre |

## 版本

0.1.0-dev，代码名 `origin`。

## 构建

编译需要一台 Linux 机器：

- 磁盘 400G 以上（含 ccache 建议 600G）
- 内存 32G 起，16G 需配 32G swap
- Ubuntu 22.04 或更新，JDK 17

```bash
./scripts/build.sh init     # 拉源码，约 100G
./scripts/build.sh build    # 编译，16 核约 2 小时
```

产物在 `out/target/product/quiddre_x86_64/`。

## 运行

```bash
./scripts/run-emulator.sh
```

无需真机，直接以虚拟设备启动完整系统。

## 许可

本项目自有部分（品牌层、桌面原型、编译与启动脚本）采用 MIT 许可，全文见 [LICENSE](LICENSE)。可自由使用、修改、商用与闭源分发，只需保留版权与许可声明；作者不对使用后果承担责任。

上游代码不在 MIT 范围内：AOSP 及其各组件遵循 Apache-2.0 等各自许可，内核、Gradle、Ninja 等构建工具同样按原始条款执行；分发 ROM 时需保留 AOSP 的 NOTICE 与许可文本。
