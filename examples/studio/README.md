# Prisme Studio · 展签工作台

在这个示例里，展厅树、表格、编辑和访客统计读取同一份选中状态。应用从 [louvre-packages](https://github.com/LingHeChen/louvre-packages/tree/4cc837a5257cad17c3cfd3c53895798401415b6a) 引入九个纯 Luau 包，Prisme 只负责主题和交互组件。

![展签工作台原生窗口](../../docs/prisme/studio.png)

[直接试用 Web 版](https://linghechen.github.io/louvre-prisme/Studio.html) · [回到组件图录](https://linghechen.github.io/louvre-prisme/#guide)

## 运行

从仓库根目录启动，使用 [Louvre CLI 0.6.0](https://github.com/LingHeChen/louvre-ui/releases/tag/v0.6.0)。首次同步从 GitHub 获取固定提交，之后可离线使用。两个平台共用 `src/main.luau`、模型、生命周期与 `ui.rows` 数据页。桌面使用 GPUI 表格，Web 渲染当前可视行。

```sh
louvre sync examples/studio --locked
louvre check examples/studio
louvre run examples/studio
```

用 `louvre dev examples/studio --web` 在浏览器中预览。运行 `louvre build examples/studio --web --single-file -o Studio.html` 生成离线应用。窗口宽度变化时会调整列宽，并保留当前行。

关闭窗口后可使用 `louvre sync examples/studio --locked --offline` 检查本地缓存，或运行 `louvre build examples/studio` 打包桌面应用。运行时无需联网、原生扩展和文件权限。

## 试一次完整编辑

1. 选择「折光练习」，观察右侧统计切换到 327 人。清空展签再点击「应用」，空值校验会阻止保存。
2. 填入「午后光谱」，应用后试试撤销和重做。搜索新名称，或在目录树中选择「东翼」。
3. 清空过滤，翻到第二页，再切换夜间主题。缩窄窗口后作品清单、编辑器和目录会变成上下排列。

示例使用 8 条内存数据来展示应用逻辑。关闭窗口后不持久化，切换作品时会放弃未应用的草稿。

## 按需接入

[界面](src/main.luau)和[数据模型](src/model.luau)各自演示包的使用位置。复用单个包时只安装需要的依赖，例如在已有项目里添加 `statekit`。

```sh
louvre add github.com/LingHeChen/louvre-packages/packages/statekit --source --rev 4cc837a5257cad17c3cfd3c53895798401415b6a
```

| 包 | 示例中的职责 |
| --- | --- |
| `statekit` | 为工作台创建作用域，管理主题和检索词 |
| `forms` | 每件作品持有独立草稿，校验空值和 12 字上限 |
| `history` | 以不可变快照保存已应用的展签，执行撤销和重做 |
| `treeview` | 按需展开目录，选中展厅后更新检索词 |
| `datagrid` | 按稳定键选中作品，处理分页、筛选和过期请求 |
| `query` | 依据作品编号缓存模拟访客数据，直接把 `result` 传给 `P.QueryState` |
| `charts` | 绘制近七日参观人数 |
| `icons` | 给统计和撤销、重做按钮提供矢量图标 |
| `kit` | 复用分区、设置行和操作按钮，与 Prisme 共用主题 |

导览树和数据表在组件挂载后取数。搜索可能中断前一个刷新请求，数据表自行处理取消。卸载时停止请求、销毁树、查询、历史栈与作用域。`tests/flow.json` 包含原生表格的行选择，需要支持 `ui.rows` 和 `inspect --replay` 的 CLI。
