# Prisme Pocket · 移动导览

可以从[图录里的预览](https://linghechen.github.io/louvre-prisme/#mobile)或[独立 Web 应用](https://linghechen.github.io/louvre-prisme/Pocket.html)打开导览。示例只依赖 `prisme`，从仓库根目录运行以下命令。

```sh
louvre sync examples/pocket --locked --offline
louvre run examples/pocket
```

在终端执行 `louvre dev examples/pocket --web` 可启动 Web 预览，执行 `louvre build examples/pocket --web --single-file -o Pocket.html` 可导出离线应用。Web 和桌面使用同一个入口，浏览器的窗口事件还会提供四边安全区。

先在展厅选择「石与风」，加入收藏，返回并打开收藏页。将窗口拖到 600 点以上，左侧会显示目录和导航，右侧显示作品。选择「行程」，调整时间后再缩窄窗口，底栏、当前页、收藏和时间应保持同步。所有内容保存在当前会话内。

<p>
  <img src="../../docs/prisme/pocket.png" width="28%" alt="单页导览，底部常驻标签栏">
  <img src="../../docs/prisme/pocket-wide.png" width="66%" alt="双栏导览，左侧为导航，右侧为详情">
</p>

## 在应用中复用

[入口](src/main.luau)中的 `pocket(width, height, insets)` 接收两个数值状态和可选的 `P.Insets`。把它放到窗口根部，传入**当前容器**的逻辑宽高，宿主只在尺寸或安全区变化时更新状态。

1. `P.SafeArea` 根据左、右、上、下四边的留白计算内容区域，顶栏和底栏固定，中间区域滚动。已经处于安全区的宿主传零即可。
2. `box.width < 600` 时用 `NavigationBar`、`TabBar` 和单页列表。更宽时用 `SideNav` 和 `SplitView`。窄屏详情可以返回当前分类。
3. 页面、作品、收藏和预约状态在布局函数外创建。滚动容器按所在页面和详情状态分配 ID，横竖布局转换时不会重新初始化业务数据。
4. 交互目标按至少 44 × 44 个逻辑单位设计。数字、时间和按键可以在短窗口中滚动访问。示例建议至少预留 248 点可用宽度。示例桌面窗口将内容宽度限制在 940 点。

网页使用同一段 Luau 视图，用容器的实际尺寸更新它。WebKit 的安全区作用于网页外层，避免再给导览重复添加。桌面端使用 `window.on("resize")`，不写死具体设备的刘海或底边高度。

## 验证范围

- 桌面端可用 `louvre build examples/pocket` 打包。支持 `inspect --replay` 的 CLI 可回放 [tour.json](tests/tour.json)。
- [模拟器脚本](../../scripts/check_prisme_ios.py)在 iPhone 17 做竖屏、横屏、恢复竖屏，在 iPad mini 做宽栏、390 点窄栏和恢复宽栏。iPad 的窄栏由测试宿主调整 WebView 宽度得到。
- 脚本检查状态、页面溢出、触控尺寸、主题和导航，不代表已在真机上使用手指或 VoiceOver 测试。Louvre UI 0.6.0 没有提供原生 GPUI iOS 打包。系统动态字体、返回手势、原生弹层和真机辅助功能仍需在目标宿主上验证。
