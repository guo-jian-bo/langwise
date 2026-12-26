# Unit 卡片操作按钮变更说明

## 目标与验收口径
- 在全课程详情页的模块展开面板中，为每个 Unit 卡片在封面下方新增一排操作按钮。
- 按钮包含：`编辑`、`上架 / 下架`、`删除`。
- `编辑` 复用现有单元编辑弹窗。
- `上架 / 下架` 按当前 Unit 状态动态展示文案，并直接切换状态。
- `删除` 的语义为“从当前模块移除该 Unit”，不是永久删除 Unit 数据。

## 改动范围
- `views/manage_all_courses_detils_view.dart`
  - Unit 网格卡片改为上下结构：上方封面区、下方按钮区。
  - 为适配按钮区，Unit 网格补充 `childAspectRatio`。
- `controllers/manage_all_courses_detils_controller.dart`
  - 新增 Unit 详情拉取、编辑、上下架、从模块移除的处理逻辑。
  - 为简单 Unit 实体补充 `access` 字段解析，供按钮文案展示使用。

## 关键设计 / 关键决策
- 当前页面展开态使用的是简版 Unit 数据，不能直接驱动编辑弹窗，因此先通过 `UnitUtil.fetchPages` 按 `uid` 拉完整 `NewUnitResponseEntity`。
- `编辑` 与 `上下架` 都复用现有 `UnitUtil.edit` / `ManageEditUnitDialog` 链路，不新增接口。
- `删除` 复用模块编辑语义，通过提交新的 `unitIds` 列表把当前 Unit 从模块中移除。
- 封面点击跳详情，按钮区点击走各自操作，避免互相串事件。

## 权限口径
- `编辑`、`上架 / 下架`：`ManageAuthCode.courseUnitEdit`
- `删除（移出当前模块）`：`ManageAuthCode.courseModuleEdit`

## 非目标
- 不改其他页面的 Unit 卡片样式和交互。
- 不改 Unit 详情页、模块详情页原有能力。
- 不做永久删除 Unit 数据能力。

## 注意事项
- 若 `unit/simple/list` 未返回 `access`，按钮初始文案可能依赖简版数据不完整；当前实际切换动作仍以拉到的完整 Unit 详情为准。
- 当模块下只剩一个 Unit 时，不允许移除，保持与现有模块详情页一致。
