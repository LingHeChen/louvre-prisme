# Prisme · Louvre UI

为 [Louvre UI](https://github.com/LingHeChen/louvre-ui) 设计的纯 Luau 组件库。60 个组件、48 个矢量图标、9 种文字层级，群青、石榴红和孔雀绿各有明暗两套主题。应用只安装组件代码、类型和许可，图录的图片和示例依赖留在项目里。

[交互图录](https://linghechen.github.io/louvre-prisme/) · [移动导览](https://linghechen.github.io/louvre-prisme/#mobile) · [组件 API](packages/prisme/README.md) · [60 份完整脚本](docs/COMPONENTS.md) · [AI 入口](llms.txt) · [单文件图录](https://linghechen.github.io/louvre-prisme/Prisme.html) · [组件包](https://github.com/LingHeChen/louvre-prisme/releases/tag/v0.2.1)

[![Prisme 原生展厅，群青主题与可操作的按钮、开关和步进器](docs/prisme/gallery.png)](https://linghechen.github.io/louvre-prisme/#collection)

打开[选择与表单](https://linghechen.github.io/louvre-prisme/#collection/forms)，按 `/` 搜索组件名、分类或属性。试试输入 `Search clearable`，回车可查看[搜索框示例](https://linghechen.github.io/louvre-prisme/#component/Search)并复制完整脚本。详情页可以分享链接，链接只包含组件名。

## 从 GitHub 安装

使用 [Louvre CLI 0.6.0](https://github.com/LingHeChen/louvre-ui/releases/tag/v0.6.0)。已有项目直接运行最后一行，纯 Luau 包无需安装 Rust。

```sh
louvre new prisme-demo
cd prisme-demo
louvre add prisme --github LingHeChen/louvre-prisme@v0.2.1 --source
```

把下面的脚本保存为 `src/main.luau`。`P.theme` 在此应用内启用主题，`model` 保存用户改动。

```luau
--!strict
local ui = require("ui")
local P = require("prisme")
P.theme{scheme="outremer", mode="light"}

local people = ui.state(2, "visit.people")
return ui.app{title="Prisme", width=440, height=240,
    root=ui.Column{gap=16, style={grow=true, background="$surface",
        align_items="center", justify_content="center"},
        P.Text{role="title", text="参观人数"},
        P.Stepper{id="people", model=people, min=1, max=8},
    },
}
```

```sh
louvre check .
louvre dev .
# 关闭预览后，在当前桌面平台打包
louvre build .
```

试试先把人数调到 1，在 `louvre dev .` 运行时把 `mode="light"` 改成 `mode="dark"` 并保存。这次热重载会保留人数，因为 `visit.people` 是唯一的状态键。控件的 `id` 用于事件和焦点，不能代替状态键。重启应用后仍从初始值开始。

只下载组件包时，把 `--source` 换成 `--prebuilt`。完全离线时，把 [prisme-0.2.1.lvpk](https://github.com/LingHeChen/louvre-prisme/releases/download/v0.2.1/prisme-0.2.1.lvpk) 放入项目根目录，用 `louvre add prisme --path ./prisme-0.2.1.lvpk` 安装。三种方式任选一种。

**团队复现**时提交 `louvre.toml` 和 `louvre.lock`。GitHub 依赖首次使用或移除项目的 `.louvre` 缓存后，需联网执行 `louvre sync --locked`。缓存完整时可以加 `--offline`。使用本地路径的项目还需保留对应的包文件。

## 在浏览器运行整座展厅

从当前仓库根目录执行。安装 [Louvre CLI 0.6.0](https://github.com/LingHeChen/louvre-ui/releases/tag/v0.6.0) 即可，构建本身不依赖 Python、Node.js、Rust 或其他仓库。

```sh
louvre sync examples/prisme --locked --offline
louvre check examples/prisme --web
louvre dev examples/prisme --web
```

打开终端打印的地址。按 Ctrl+C 停止后，可以构建静态站点和离线版。

```sh
louvre build examples/prisme --web -o dist/web
louvre build examples/prisme --web --single-file -o dist/Prisme.html
```

发布 `dist/web` 的全部文件，或双击 `dist/Prisme.html` 离线使用。再次构建时可加 `--force`。站点的[页面入口](examples/prisme/src/web/main.luau)、[搜索与导航](examples/prisme/src/web/model.luau)、[组件卡片和源码抽屉](examples/prisme/src/web/collection.luau)都用 Luau 编写，桌面版与网页版共用组件、主题和示例。参见 [Louvre UI Web 手册](https://github.com/LingHeChen/louvre-ui/blob/v0.6.0/docs/WEB.md)。

进入 `examples/prisme` 目录后，也可以直接执行 `louvre run preview` 预览、`louvre run web` 导出站点，或 `louvre run book` 导出单文件。这些自定义命令在 [louvre.toml](examples/prisme/louvre.toml) 的 `[scripts]` 中定义。两个导出命令会更新示例目录内的 `dist/web/` 和 `dist/web.html`。

## 运行三个示例

以下命令从本仓库根目录执行。直接使用 [源码套件](https://github.com/LingHeChen/louvre-prisme/releases/download/v0.2.1/Prisme-0.2.1.zip) 时，还可在 `starter` 目录运行 `louvre sync --offline` 和 `louvre dev .`，逐个尝试 `recipes` 中的脚本。

| 示例 | 准备 | 启动 |
| --- | --- | --- |
| [Prisme 展厅](docs/PRISME.md) | `louvre sync examples/prisme --locked --offline` | `louvre run examples/prisme` |
| [Pocket 移动导览](examples/pocket) | `louvre sync examples/pocket --locked --offline` | `louvre run examples/pocket` |
| [Studio 展签工作台](examples/studio) | `louvre sync examples/studio --locked` | `louvre run examples/studio` |

[**Pocket**](https://linghechen.github.io/louvre-prisme/Pocket.html) 让目录、收藏和预约时间在单页与双栏之间共享状态。试试改变窗口大小，或在[在线图录](https://linghechen.github.io/louvre-prisme/#mobile)中切换视图。布局按可用空间计算，安全区由宿主传入。当前 Louvre CLI 支持桌面与 Web 打包。iPhone 和 iPad 的验证针对模拟器中的 WebKit 预览，尚无原生 GPUI iOS 应用或 IPA。

<p>
  <img src="docs/prisme/pocket.png" width="28%" alt="窄屏的展厅列表和底部导航">
  <img src="docs/prisme/pocket-wide.png" width="66%" alt="宽屏的侧栏、展品目录和详情">
</p>

[**Studio**](https://linghechen.github.io/louvre-prisme/Studio.html) 用 [louvre-packages](https://github.com/LingHeChen/louvre-packages) 的 9 个基础包接通目录树、表格、表单校验、历史记录、查询和图表。首次同步需要网络。示例数据保存在内存中，Prisme 本身不依赖这些包。两个示例都可以在桌面命令末尾加 `--web` 直接预览，或用下面的命令导出独立网页。

```sh
louvre build examples/pocket --web --single-file -o dist/Pocket.html
louvre build examples/studio --web --single-file -o dist/Studio.html
```

[![Studio 中的目录树、数据表和展签编辑表单](docs/prisme/studio.png)](examples/studio)

## 继续阅读

- [组件参数和状态约定](packages/prisme/README.md) 与 [Luau 类型声明](packages/prisme/types.luau)
- [构建图录、运行测试和打包](docs/PRISME.md) 与 [完整示例源文件](examples/prisme/src/samples.luau)
- [MITNC-1.0 许可](LICENSE)
