# 计费

> 了解 Qoder Cloud Agents 的 Credits 消耗项、扣减规则、结算方式和个人模式购买流程。

<Note>
  当前 Qoder Cloud Agents 支持个人模式（Credits 预付费）。企业空间上线后，本文将补充企业购买与 Credits 消耗说明。
</Note>

## Credits 消耗项

使用 Qoder Cloud Agents 时，以下项目会消耗 Credits：

| 计费项       | 计费方式                 | 说明                                     |
| --------- | -------------------- | -------------------------------------- |
| 模型调用      | 按 Token 消耗折算         | 按实际任务执行，不同模型、不同任务复杂度的消耗不同              |
| 沙箱运行（云资源） | 按 Session 活跃运行时长按需计费 | 仅 Session 处于 `running` 状态时计费，暂停或等待时不计费 |

### 模型调用

模型调用按实际任务执行折算 Credits，不同模型、不同任务复杂度的消耗不同。

#### 典型消耗参考

| 场景                | 预估消耗            |
| ----------------- | --------------- |
| 简单问答              | 约 1–3 Credits   |
| 日常文档或文案生成         | 约 10–15 Credits |
| 复杂任务（多轮对话 + 工具调用） | 约 20–50 Credits |

以上数据为典型场景下的估算，仅供参考，不作为计费依据。实际消耗会因模型、任务复杂度、上下文长度和工具调用情况而变化，请以 Credits 消耗明细为准。更多信息，请参阅 [Qoder Credits 消耗参考表](/zh/Credits#task-and-credits-consumption-guide)。

### 沙箱计费（2026 年 8 月 10 日起正式收费）

任务执行过程中使用的云资源沙箱按 Session **活跃运行时长**按需计费，并按秒计量：

- **`running` 状态**：计费
- **`pause` / `idle` / `terminated` 状态**：不计费

在典型场景下，单次 Session 中沙箱运行产生的 Credits 消耗通常约占该 Session 总 Credits 消耗的 5%–10%。该比例仅供参考，不作为计费依据；实际占比会因任务类型、运行时长、模型调用量和工具使用情况而变化，请以 Credits 消耗明细为准。

### 存储说明

当前阶段，以下存储资源**限时免费**，不消耗 Credits：

- 对话历史与任务记录
- 任务生成数据，例如报告、代码、文件等输出成果
- 上传的附件与文件
- 空间私有 Skill 仓库存储
- 持久化个人用户数据存储

存储计费规则后续可能调整，具体以届时正式发布的产品公告和页面说明为准。

## 扣减规则

- 所有费用从 Credits 余额中统一扣减。
- 某次模型调用失败时，不扣减该次模型调用的 Credits；已成功完成的模型调用按实际消耗计费。

## 出账方式

- 沙箱运行时长按秒计量，相关费用按小时结算；模型调用按实际消耗折算 Credits。
- 费用从 Credits 余额中统一扣减。

## 个人模式（Credits 预付费）

<Warning>
  个人模式不建议使用个人 PAT 进行正式生产调度，建议仅用于测试或 POC 验证。
</Warning>

### 计费模式

个人模式采用 **Credits 预付费**。更多信息，请参阅 [Credits](/zh/Credits)。

- **先购后用**：购买 Credits 资源包并完成分配后即可使用。
- **统一扣减**：所有费用从 Credits 余额中统一扣减。
- **按实际计量**：模型调用和沙箱运行费用按实际用量从 Credits 余额中扣减。

### 购买及分配

可通过以下国际渠道购买 Credits 资源包，多个资源包可叠加：

- [阿里云国际官网：资源包购买](https://market.aliyun.com/detail/cmgj00073967.html?spm=5176.730005.result.2.49f82c98o4XmlN\&innerSource=search#sku=yuncode6796700001)
- [阿里云国际云市场：资源包购买](https://marketplace.alibabacloud.com/products/201076001/sgcmgj00036655.html?spm=a3c0i.26795044.0.0.779e2faav7Ddd5\&innerSource=search)

当前个人模式通过 Qoder Teams 共享资源包完成购买和分配。你需要已有 Qoder 账号及一个 Teams 席位；购买后，将资源分配给当前 Qoder Cloud Agents PAT 用户。

购买前，请确认资源包的适用站点、所属组织、有效期和分配对象。具体购买与分配规则以购买页面和 Qoder 后台提示为准。

### 资源包规则

- Credits 资源包购买并完成分配后可使用，具体生效状态以 Qoder 后台显示为准。
- 多个资源包可叠加；Credits 余额、资源包有效期和扣减顺序以 Qoder 后台显示为准。
- Credits 余额不足时，任务可能无法发起或继续执行；Credits 到账后可重新发起任务。

## 企业空间（即将上线，敬请期待）

<Note>
  推荐使用企业空间作为对外正式提供服务的模式。
</Note>

企业空间上线后，Qoder 的**管理员**和**配置管理员**可进入同一企业空间的 Qoder Cloud Agents 控制台，对企业下的数据进行共同配置。

企业空间的购买方式与 Credits 消耗说明，将在上线后于本文补充。

## Qoder 后台快捷入口

- [成员配置](/zh/account/teams/members-and-roles)
- [共享资源包分配](/zh/account/teams/shared-add-on-credits)
