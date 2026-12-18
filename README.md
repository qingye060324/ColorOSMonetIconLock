# ColorOS 莫奈图标锁色 (`ColorOSMonetIconLock`)

极简 LSPosed 模块，用于解决 **ColorOS 17** 下开启莫奈图标后配色自动重置/变色的问题。

## 解决的问题

在 ColorOS 17 上使用莫奈图标并搭配动态壁纸（例如灵感主题条纹玻璃壁纸 `PatternGlassWallpaperService`）时，即使在系统设置里手动选好了非壁纸主色的莫奈配色，`UXDesign` 后台仍会在壁纸颜色回调时使用壁纸第 1 主色强行覆盖当前莫奈图标配色。

## 实现原理

模块在 `com.oplus.uxdesign` 进程中 Hook `com.oplus.uxicon.helper.IconConfig.isMonoFollowWallpaper()`：
- 仅当调用栈来自 `com.oplus.uxdesign.icon.UxMachineHelperProvider`（后台壁纸自动同步通道）时，返回 `false` 阻断自动覆盖；
- 在「设置 → 壁纸与个性化 → 图标」页面手动挑选并保存莫奈配色时不受影响。

## 使用步骤

1. 从 [Releases](https://github.com/qingye060324/ColorOSMonetIconLock/releases) 下载 `ColorOSMonetIconLock.apk` 并安装。
2. 打开 **LSPosed 管理器** → 启用 **ColorOS 莫奈图标锁色** → 确认作用域已勾选 **个性化定制 (`com.oplus.uxdesign`)**。
3. 强行停止一次 `com.oplus.uxdesign`（或执行 `adb shell am force-stop com.oplus.uxdesign`）。
4. 去「设置 → 壁纸与个性化 → 图标」重新开启莫奈图标并选择任意喜欢的配色即可稳定保持。

## 本地编译

需要安装 JDK（8+）与 Android SDK（`platforms;android-34` 与 `build-tools;34.0.0`），在仓库根目录运行：

```powershell
.\build.ps1
```

编译产物输出至 `build\ColorOSMonetIconLock.apk`。
