# 自定义模型

Qoder IDE 支持通过 API 密钥接入第三方供应商的模型资源。

<Note>
  **适用版本**：个人版

  **支持的供应商**：阿里云百炼、DeepSeek、智谱、Kimi、MiniMax、小米 MIMO
</Note>

<Warning>
  **特别说明**：

  Repo Wiki 使用固定模型，采用独立计费方式。生成时会有提示通知您额外的 Credits 消耗。
</Warning>

## 添加自定义模型

<Steps>
  <Step title="打开 Qoder IDE 设置">
    进入 **Qoder IDE 设置**。
  </Step>

  <Step title="进入模型面板">
    在左侧导航栏中选择「模型」。
  </Step>

  <Step title="添加模型">
    点击「+ 添加」，选择服务商，按需选择所需的模型，并填写您的 API 密钥。

    <Tip>
      点击「获取 API 密钥」可跳转至对应服务商的密钥管理页面。
    </Tip>
  </Step>

  <Step title="验证连接">
    点击「添加」，系统将自动验证连接状态。
  </Step>

  <Step title="使用模型">
    配置完成后，您可以在对话框中选择配置的模型开始使用。
  </Step>
</Steps>

## 管理自定义模型

在「模型」面板中，可对自定义模型执行以下操作：

| **操作** | **说明**         |
| ------ | -------------- |
| 编辑     | 修改模型名称别名       |
| 删除     | 移除模型，删除后不可继续使用 |
| 启用/禁用  | 控制模型是否显示在选择列表中 |

## 常见问题

### 1. 使用自定义模型是否消耗 Credits？

自定义模型的费用由服务商 API 账户直接结算，不占用 Qoder Credits。但 Repo Wiki 使用固定模型，使用时会消耗 Qoder Credits，生成时会有提示。

### 2. 如何获取 API 密钥？

各服务商密钥获取地址：

- **DeepSeek**: [platform.deepseek.com](http://platform.deepseek.com)
- **GLM**：[open.bigmodel.cn](https://open.bigmodel.cn/)
- **Kimi**：[platform.moonshot.cn](https://platform.moonshot.cn/)
- **MiniMax**：[platform.minimaxi.com](https://platform.minimaxi.com/)
- **Xiaomi MIMO**：[platform.xiaomimimo.com](https://platform.xiaomimimo.com/)
- **Bailian**：[bailian.console.aliyun.com](https://bailian.console.aliyun.com/)

### 3. 添加模型失败如何处理？

请检查以下事项：

1. API 密钥是否正确，无多余空格
2. API 密钥是否已过期或被禁用
3. 服务商账户余额是否充足
4. 网络连接是否正常

### 4. 是否支持添加同一服务商的多个模型？

支持。可为同一服务商添加不同版本的模型，或使用不同的 API 密钥。
