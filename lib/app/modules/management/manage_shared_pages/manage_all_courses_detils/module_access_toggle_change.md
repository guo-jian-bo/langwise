# 模块上下架按钮变更说明

## 目标与验收口径
- 在全课程详情页的模块卡片操作区新增一个“上架 / 下架”按钮。
- 按钮文案需根据当前模块 `access` 状态动态切换。
- 点击按钮后直接调用现有模块编辑接口切换上下架状态。
- 切换成功后，仅刷新当前模块卡片对应的数据状态。

## 改动点列表
- `views/manage_all_courses_detils_view.dart`
  - 在模块卡片 footer 操作区中新增动态“上架 / 下架”按钮。
  - 按钮沿用 `ManageAuthCode.courseModuleEdit` 权限控制。
  - 模块卡片 footer 调整为两行结构：上方展示 `knowledgeCounts` 指标与单元数，下方展示操作按钮。
  - 在下方操作按钮右侧补充书籍信息区，显示 `出版社` 与 `ISBN` 两行信息。
  - footer 中的“展开Unit / 收起Unit”按钮仅保留展示，不再单独消费点击事件，点击交由外层整卡处理。
  - 当 `showExpandAction` 为 `false` 时，展开按钮区域仍保留占位，仅做隐藏处理，避免首行布局抖动。
  - 编辑、上架、下架、删除按钮分别对齐新的背景色、边框色和文字色规范。
  - “展开Unit / 收起Unit”按钮样式改为信息态：背景 `AppTheme.cFeedbackInfoBackground`、边框 `AppTheme.cFeedbackInfoBorder`、文字 `AppTheme.cFeedbackInfoText`。
  - 模块主内容区标签改为直接渲染后端 `tierMappings`，不再使用原先的难度标签。
- `lib/common/entities/module.dart`
  - 为 `ModuleResponseEntity` 补充 `publisher`、`tierMappings`、`knowledgeCounts` 字段解析，直接对齐后端 `moduleDTOList`。
- `controllers/manage_all_courses_detils_controller.dart`
  - 新增模块上下架切换方法。
  - 复用 `ModuleUtil.edit`，仅提交 `access` 字段。

## 关键设计 / 关键决策
- 不新增接口；模块上下架继续复用现有 `ModuleResponseEntity.access` 与 `ModuleUtil.edit`。
- `出版社` 与 `ISBN` 直接读取后端返回的 `moduleDTOList.publisher` / `moduleDTOList.isbn`，不做二次映射。
- 模块标签直接复用 `tierMappings.style` 中的当前主题样式；模块指标标题固定取 `knowledgeCounts.name` 中 `lang == "zh"` 的文案。
- 上下架操作直接执行，不增加额外确认弹窗，减少一次点击。
- 成功后使用接口返回的新模块数据覆盖列表中当前项，避免手动拼装本地状态。

## 兼容性影响与注意事项
- 当前未发现独立“模块上下架”权限码，本次先沿用 `courseModuleEdit`。
- 本次不调整删除、编辑、展开单元等其他按钮逻辑，仅调整它们在 footer 中的位置。
- 本次不改模块列表筛选、排序和拖拽逻辑。

## TODO / 待确认
- 若后续后端或权限中心补充了独立的模块上下架权限码，可再将该按钮切换为单独权限控制。
