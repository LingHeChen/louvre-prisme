# Prisme 0.2.1 · 开发与验证

[交互图录](https://linghechen.github.io/louvre-prisme/) · [组件 API](../packages/prisme/README.md) · [类型声明](../packages/prisme/types.luau) · [60 个入口脚本](COMPONENTS.md) · [许可](../LICENSE)

## 安装到自己的项目

在项目目录中用 [Louvre CLI 0.6.0](https://github.com/LingHeChen/louvre-ui/releases/tag/v0.6.0) 从 GitHub 按标签安装。

```sh
louvre add prisme --github LingHeChen/louvre-prisme@v0.2.1 --source
```

也可用 `--prebuilt` 取代 `--source`，从同一版 GitHub Release 下载可移植的 `.lvpk`。拿到离线文件后，放在项目根目录并执行 `louvre add prisme --path ./prisme-0.2.1.lvpk`。只需选择一种来源。保存 `louvre.toml` 和 `louvre.lock`，用 `louvre sync --locked` 复现。

如果习惯把 GitHub 仓库路径作为包名，下面这条也是源码安装命令。显式写上 `packages/prisme` 可以让 CLI 推断出正确的导入名 `prisme`。

```sh
louvre add github.com/LingHeChen/louvre-prisme/packages/prisme@v0.2.1 --source
```

GitHub 源码模式会固定版本标签、提交、源码树摘要和包摘要。发行包模式记录具体资产。GitHub 依赖依靠项目内的 `.louvre` 目录做离线同步。新检出或移除缓存后需要先联网执行 `louvre sync --locked`，或提前保留离线包并使用本地路径。

从[示例手册](COMPONENTS.md)复制一个完整脚本到 `src/main.luau`。运行 `louvre check .` 和 `louvre dev .`，结束预览后用 `louvre build .` 在当前桌面平台打包。使用 Prisme 无需 Rust 工具链。

### 开发时保留输入

切换布局、重新载入脚本和关闭后重启是三件事。布局切换时把 `ui.state` 留在布局函数外，就能继续使用原状态。执行 `louvre dev .` 时，如果希望改代码以后也保留数字或文本，在初始化时给状态加唯一的第二个参数。例如把图录起始脚本的 `ui.state(2)` 改为 `ui.state(2, "visit.people")`。不要给多个组件实例分配相同键。跨应用重启保存数据需要应用自己的存储。

## 浏览展厅

在本仓库的根目录执行以下命令。展厅的依赖指向仓库内的包，首次运行也可离线。

```sh
louvre sync examples/prisme --locked --offline
louvre run examples/prisme
```

![展厅中的群青主题](prisme/gallery.png)

- **展厅**有三幅为图录制作的生成图像。切换作品也会改变主题，保留已输入的内容和选项。大幅图片仅供示例应用使用。
- **组件库**支持按中英文名、类别或示例列出的属性筛选。用空格分隔多个关键词，例如 `search clearable`。回车打开第一项，复制的完整脚本包含导入、当前主题和窗口入口。示例源码和导出代码都来自 [samples.luau](../examples/prisme/src/samples.luau)。
- **设计规范**列出主题色值、48 个矢量图标及 9 种文字角色。`P.Facet` 通过画布指令绘制。
- **预约示例**把选择、输入、计数与提交反馈组合成一次参观预约。
- **使用指南**提供从 GitHub 安装、复制起始脚本、开发和打包的命令。

原生展厅用 macOS 的 ⌘ 或 Windows、Linux 的 Ctrl 搭配数字键 1–5 切页，7–9 选主色，D 切换明暗。该应用声明了剪贴板权限，用于复制代码、色值和名称。Prisme 包本身没有权限声明、原生扩展和网络依赖。

[移动导览](../examples/pocket) 演示单页和双栏自适应。[展签工作台](../examples/studio) 展示九个外部包的集成，首次运行需联网同步。两个示例都保留了桌面入口，实际布局按容器的逻辑尺寸切换。

## 修改与回归

以下脚本使用 Python 3.9 或更新版本。准备好 `louvre` 命令，也可以传 `--cli PATH`。修改组件后依次在三个示例目录执行 `louvre update prisme --offline`，然后更新完整脚本和手册。

```sh
(cd examples/prisme && louvre update prisme --offline)
(cd examples/pocket && louvre update prisme --offline)
(cd examples/studio && louvre update prisme --offline)
python3 scripts/check_prisme.py --write
python3 scripts/check_prisme.py
```

检查会新建临时项目，验证所有导出均有示例、展示目录与示例顺序一致、离线包与锁文件摘要一致，并分别运行组件测试和每个完整入口。`--types` 需要 `luau-analyze` 可执行文件，可以用 `LUAU_ANALYZE` 指定路径。`--ecosystem` 会额外同步并验证 Studio 的九个 GitHub 依赖。

发布后可在主分支运行 `python3 scripts/check_prisme.py --github --types`。脚本使用图录里的两条 GitHub 安装命令分别创建临时项目，先核对包摘要，再做缓存内离线同步、移除缓存后的联网恢复、重复离线同步、类型检查和桌面、Web 站点、离线 HTML 三种构建。

Louvre CLI 0.6.0 带有 `inspect --replay`。严格验证会额外检查 Web 入口并导出两种站点格式。

```sh
python3 scripts/check_prisme.py --types --ecosystem --require-replay
```

事件覆盖布局断点、越界、重复选项、闰年、跨午夜、标签去重、编辑保存与取消、键盘退格、预约、展厅切页、工作台撤销重做和查询。0.6.0 在工作台中验证原生表格事件。单独的桌面截图只用于视觉核对。

## 在网页图录里试用组件

[选择与表单](https://linghechen.github.io/louvre-prisme/#collection/forms) 可以直接打开这组示例。点击卡片标题或代码图标即可查看脚本。抽屉和卡片复用同一个预览，关闭抽屉后仍能继续编辑。点击“复制链接”可分享单个组件，例如 [Search](https://linghechen.github.io/louvre-prisme/#component/Search)。从离线版复制的链接也指向公开图录，不含本地路径、关键词或预览里的输入。

| 位置 | 键盘操作 |
|---|---|
| 图录 | `/` 定位到搜索栏，回车打开首条结果。分类按钮用左右方向键切换，可按 Home 或 End 跳到两端。 |
| 搜索框 | Esc 清空内容，焦点留在搜索框内。输入法合成结束时再把文字交给 Luau。 |
| 下拉选择 | 上下方向键展开并移动焦点，回车选定，Esc 收起。方向键跳过禁用项。 |
| 代码抽屉 | 在抽屉工具栏按左右方向键切换组件。Esc 关闭，浏览器的后退和前进也可返回图录与详情。 |

网页给整个搜索框绘制焦点边框。Louvre 0.6.0 的 GPUI 输入控件独立处理焦点，原生搜索框保持一条外边框，用主题色光标和选区指示输入状态。

## 构建离线网页和发行文件

展厅的三张作品使用原始分辨率的 WebP，网页只请求当前配色的作品，离线 HTML 嵌入全部配色。桌面和浏览器共用这些文件，安装 Prisme 组件包不会带入图片。主仓库保留 PNG 原件。需要替换作品时，用 `cwebp -m 6 -sharp_yuv -q 95 outremer.png -o outremer.webp` 等命令生成发行资源，常规打包无需安装图片工具。

[Web 入口](../examples/prisme/src/web/main.luau) 组合展厅、图录、移动导览、设计规范、使用指南、通知与详情抽屉。组件定义在 [samples.luau](../examples/prisme/src/samples.luau)。浏览器和桌面端共用组件与状态，Web 目标在 Worker 中执行 Luau，DOM 和 SVG 负责显示和输入。[项目配置](../examples/prisme/louvre.toml) 中的 `[web]` 声明页面入口、元数据、图片和下载文件。

```sh
louvre sync examples/prisme --locked --offline
louvre check examples/prisme --web
louvre dev examples/prisme --web
```

开发预览用 Ctrl+C 退出。下面的两条导出命令可以分别执行，静态站点适合部署到任意子目录，离线文件可以直接双击。

```sh
louvre build examples/prisme --web -o target/prisme-site
louvre build examples/prisme --web --single-file -o target/Prisme.html
```

在 `examples/prisme` 目录中，`louvre run preview` 启动开发服务器，`louvre run web` 和 `louvre run book` 分别更新项目自己的 `dist/web/` 和 `dist/web.html`。`public/` 内的下载文件和展示图片在 `louvre.toml` 中逐项声明。

本站还提供三个可离线运行的页面，包括[单文件图录](https://linghechen.github.io/louvre-prisme/Prisme.html)、[Pocket 参观导览](https://linghechen.github.io/louvre-prisme/Pocket.html)和 [Studio 展签工作台](https://linghechen.github.io/louvre-prisme/Studio.html)。后两个项目直接复用各自的桌面入口。Studio 首次同步会从 GitHub 读取锁定的九个依赖，图录本身仍可独立离线构建。

```sh
louvre sync examples/pocket --locked --offline
louvre sync examples/studio --locked
louvre build examples/pocket --web --single-file -o target/Pocket.html
louvre build examples/studio --web --single-file -o target/Studio.html
```

更新站点时，将这三个 HTML 和 `target/prisme-site/` 内的全部文件复制到托管目录。将自定义文件放在构建输出目录之外，便于下次使用 `--force`。

维护者可用一条命令调用相同的 CLI，生成包含完整图录和三个独立 HTML 的发布目录。指定一个新目录，构建失败时不会替换正在使用的站点。Studio 已同步过时可加 `--offline`。

```sh
python3 -B scripts/build_prisme_reference.py --bundle target/prisme-release
python3 -m http.server 8000 --bind 127.0.0.1 --directory target/prisme-release
```

打开 [本地图录](http://127.0.0.1:8000/)，也可以直接打开目录里的 `Pocket.html` 和 `Studio.html`。图录中的外部示例链接始终指向官方站点。部署时保留历史版本的 `.lvpk` 下载文件。

预编译 CLI 自带 Web 渲染器，构建无需下载外部运行时。源码包中已包含需要的示例文本和图片。维护者修改组件示例、Pocket、介绍或文档后，执行 `python3 scripts/check_prisme.py --write` 同步源码片段和可下载资料，提交生成结果。`scripts/build_prisme_reference.py` 是原命令的兼容入口，直接调用上述 CLI。

`python3 scripts/package_prisme.py --book` 会把桌面应用、组件包、源码套件、`Prisme.html` 和 `Prisme.md` 放入 `dist/prisme`。已有同名文件时用 `-o` 指向新目录。macOS 本地应用使用临时签名，没有 Developer ID 或公证。

如需在本地检查网页，先在独立 Python 环境中安装 Playwright 及对应的浏览器。

```sh
python3 -m pip install playwright
python3 -m playwright install chromium webkit firefox
python3 scripts/check_prisme_reference.py target/Prisme.html --browser chromium --browser webkit --browser firefox --verify-exports louvre
```

加上 `--verify-demos` 还会打开与 `Prisme.html` 同目录的 `Pocket.html` 和 `Studio.html`，复用原生用例的 22 和 36 步操作与断言，并检查五个不同的视口宽度。

单文件测试阻断外部网络请求。使用 `--site-url http://127.0.0.1:8000/` 也能检查托管版本，此时只允许加载站点目录内的资源，并检查未选中的主题图片是否延迟下载。两种测试都覆盖 320 至 1512 像素的 16 种宽度、搜索框焦点与清空、键盘导航、组件直达链接、主题保持、三种安装命令、60 个源码面板和 5 项下载。浏览器还会复用桌面端 `controls.json` 和 `extended.json` 的组件测试。将展厅的「打开示例」操作映射为定位卡片，复查 225 步交互与断言，覆盖日期边界、表单校验、命令选择和主题切换。Chromium 另外通过浏览器的 IME 接口验证组合输入与提交。复制测试通过模拟剪贴板核对文本。组件源代码、主题和离线包会再与仓库文件逐项比对。加上 `--verify-exports louvre` 会在临时项目中安装实际下载的离线包，把下载手册中的 60 段脚本和 Pocket 分别构建成 HTML，再用选定的浏览器逐个打开。

## iOS 验证边界

macOS 上安装 Xcode 和相应的 iOS Simulator 运行时后，可用以下脚本验证 WebKit 图录与独立导览。脚本仅为本次测试创建临时设备，结束后删除。通过重复 `--model` 可以指定本地可用的模拟器机型。

```sh
python3 scripts/check_prisme_ios.py dist/prisme/Prisme.html
python3 scripts/check_prisme_ios.py target/Pocket.html --pocket --output target/ios-pocket
# 额外比较小屏与大屏 iPhone
python3 scripts/check_prisme_ios.py dist/prisme/Prisme.html --model iPhone-SE-3rd-generation --model iPhone-17-Pro-Max
```

iPhone 17 覆盖竖屏、横屏和恢复，iPad mini 覆盖宽栏、390 点窄栏和恢复。测试在 WKWebView 中触发页面交互，检查搜索框聚焦与清除，以及布局切换前后的收藏、时间和主题，记录安全区、按钮目标和截图。iPad 的窄栏由宿主缩小网页容器模拟。图录截图输出至 `target/ios-prisme`。`--pocket` 直接打开独立导览，复查切换布局时的收藏和预约时间，检查顶部导航、底部标签和分栏与系统安全区的距离。

当前范围包含安全区处理、最低 44 点的移动导览按钮、短屏滚动和明暗主题。Louvre UI 0.6.0 尚无原生 iOS 宿主或 IPA 构建目标。系统动态字体、VoiceOver、手势返回、系统弹层和真机触控仍待验证。
