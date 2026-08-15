# 组织共享资源包

> 本文介绍如何购买和使用组织共享资源包。

当席位包含的 Credits 额度用尽，管理员可以随时通过增购组织共享资源包的方式补充资源，让组织保持高效创作。

1. 组织共享资源包由整个组织内成员共享，按需获取使用。
2. 为了避免个人过度使用组织资源，支持管理员设置成员的额度限制。
3. 管理员可查看每个用户对共享资源包的用量。

## 组织共享资源包查看和购买

组织管理员前往 **组织设置** > **组织用量** 页面可管理组织共享额度包。

![Share](/images/share.jpg)

<AccordionGroup>
  <Accordion title="云市场购买兑换" defaultOpen icon="sparkles">
    <Note>
      请注意：云市场兑换码仅可在使用兑换码创建的组织内使用。

      若直接在官网购买支付创建的组织，参见下方“官网直接购买”说明。
    </Note>

    在[国内云市场](https://market.aliyun.com/detail/cmgj00073967)或[国际云市场](https://marketplace.alibabacloud.com/products/201076001/sgcmgj00036989.html)购买资源包后兑换使用，云市场渠道购买说明参见[关于兑换码](https://docs.qoder.com/zh/account/teams/about-redeem)。

    若已有兑换码，前往组织用量页面，点击兑换资源包按钮，进入兑换界面：

    ![Share 1](/images/share-1.jpg)

    - 填入云市场的兑换码；
    - 选择兑换码对应的渠道名称，如阿里云云市场；

    <Info>
      兑换后，此兑换码将永久关联至当前组织。 其价值将转换为组织的共享资源包，有效期为自兑换之日起 1 年。 此操作不可逆。共享资源包不可转让，亦不支持退款。
    </Info>

    兑换后，可在**组织用量**界面立即查看当前生效的组织共享资源包额度，也支持查看兑换历史。

    ![Share 2](/images/share-2.jpg)
  </Accordion>

  <Accordion title="官网直接购买" icon="sparkles">
    <Note>
      直接于官网购买支付创建的组织，支持继续在官网上购买组织共享资源包。
    </Note>

    - 组织管理员前往 **Organization Usage > Shared Add-on Credits。**
    - 点击购买按钮，确认订单后支付即可。

    <Info>
      完成购买后，共享资源包不可转让，亦不支持退款。
    </Info>

    ![Shared Add On](/images/shared-add-on.png)
  </Accordion>
</AccordionGroup>

## 资源消耗优先级

当前账号可使用多种 Credits 源时，消耗顺序优先级为：

<Columns cols={2}>
  <Card title="优先消耗" icon="sparkles" color="#27BD51" href="/zh/account/teams/shared-add-on-credits">
    1. 订阅计划包含的资源
    2. 个人资源包

    若有多个：时间先到期的先消耗。
  </Card>

  <Card title="其次消耗" icon="sparkles" color="#27BD51" href="/zh/account/teams/shared-add-on-credits">
    组织共享资源包

    若有多个：时间先到期的先消耗。
  </Card>
</Columns>

<Info>
  所有的资源消耗明细都计入 Organization Usage 详情列表中展示。
</Info>

## 组织共享资源包过期规则

自云市场**兑换码兑换日**或 Qoder **官网直接购买日**起 **1 年有效**，到期清零。

## 成员使用限额设置

组织管理员可以在 **组织设置 > 成员** 页面为每个成员设置共享资源包的使用限额，防止个人过度使用组织资源。

![Share 3](/images/share-3.png)

<Note>
  上图列表中共享资源包用量字段的说明：

  该字段代表当前成员的共享资源包用量与其可用额度的百分比。

  例如 10.00/2000，代表当前用户在本周期内已使用共享资源包的 10 Credits，同时，其当前周期中最多可使用 2000 Credits 共享资源。

  可用额度是指该成员在当前计费周期内可使用的共享资源包额度值。默认值为“-”代表无额度上限，这意味着在组织可用的共享资源包额度范围内成员的使用量不受限制。0 代表不允许使用共享资源包。
</Note>

管理员可以通过列表最右侧的 **··· > 设置共享资源包可用额度**  对成员用量进行限制。

该限额代表每个周期内该成员可用共享资源包限额，设置后刷新周期该值不重置。

若关闭可用额度开关，则代表不设置可用额度上限，在组织可用的共享资源包额度范围内该成员的使用量不受限制。

![Share 4](/images/share-4.jpg)

## 成员查看用量和限额

组织的成员，可以访问 **个人设置 >** [**用量**](https://qoder.com/account/usage) 页面查看当前周期中共享资源包的消耗情况，以及管理员为自己设置的可用额度上限。

![Share 5](/images/share-5.jpg)

共享资源包不可用有以下可能：

- 共享资源包额度不足：在当前页面将提供对应提示，可联系管理员增购更多资源。
- 用量已达当前周期管理员设置的额度上限：此时当前周期用量等于你的可用额度值，如需继续使用，可联系管理员扩大额度上限设置。
