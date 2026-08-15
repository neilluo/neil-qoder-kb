# 自定义模型

> 在 Qoder CLI 中通过 BYOK 向导接入受支持的第三方模型

Qoder CLI 支持 BYOK（Bring Your Own Key）：使用你在模型供应商处申请的 API Key，调用对应订阅计划中的模型。自定义模型通过 `/model` 中的 **Custom** 页签添加和管理。

<Note>
  **适用版本**：个人版

  **支持的供应商**：以 Custom 向导实时展示的可用目录为准。
</Note>

## 添加自定义模型

1. 在 Qoder CLI 中输入 `/model`。
2. 切换到 **Custom** 页签。
3. 选择 `Add custom model...` 并按 `Enter`。
4. 按向导依次选择 Provider → 模型类型 → 具体模型。
5. 填写 API Key 等向导要求的信息。
6. 验证通过后，配置会自动保存，可立即切换到该模型。

<Warning>
  请通过 `/model` 的 Custom 向导配置 BYOK。不要在 `settings.json` 中手工配置 BYOK；Provider、模型和凭证字段由当前账号可用的 BYOK 目录决定。
</Warning>

## 选择自定义模型

1. 输入 `/model` 打开模型选择器。
2. 切换到 **Custom** 页签。
3. 选中已添加的模型并按 `Enter`。

模型切换成功后即可在当前会话中使用。有关内置模型与推理强度的说明，请参阅 [模型](/zh/cli/model)。

## 删除自定义模型

在 `/model` 的 **Custom** 页签中选中目标模型，然后按 `d` 删除。

## 常见问题

- **没有看到 Custom 页签或添加入口**：确认当前账号和版本已开通 BYOK。
- **找不到某个 Provider 或模型**：可选内容以 Custom 向导实时展示的目录为准。
- **API Key 验证失败**：检查 Key 是否有效，以及对应的订阅计划和模型访问权限。
