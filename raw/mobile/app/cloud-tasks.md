# 云端任务

除了远程控制电脑，移动端 APP 还可以直接在云端环境运行任务——适合手边没有电脑、或希望在路上直接交付的场景，无需唤醒桌面。

<Steps>
  <Step title="选择运行环境">
    在 **New Task** 页面选择环境（默认 **Default**）。可以选择 **Cloud** 在云端运行，或选择 **Connect to your computer** 接管本地电脑。

    <img src="/images/mobile-app-choose-environment.png" alt="移动端 APP 的 Choose Environment 弹窗" style={{ width: "320px", maxWidth: "100%", margin: "0 auto", display: "block" }} />
  </Step>

  <Step title="选择 GitHub 仓库与分支">
    选定云端环境后，关联 GitHub 账号，再选择任务对应的仓库和分支。点击输入区上方的 **Repository** 和 **Branch** 下拉进行选择。

    <img src="/images/mobile-app-choose-repository.png" alt="移动端 APP 的 Choose Repository 弹窗" style={{ width: "320px", maxWidth: "100%", margin: "0 auto", display: "block" }} />

    <Tip>列表中找不到目标仓库时，点击 **Install Qoder on GitHub**，在该仓库中安装 Qoder AI App 即可获得访问权限。</Tip>
  </Step>

  <Step title="描述任务并发送">
    在输入框写好需求（例如 *"generate ui from screenshot"*），点击发送。任务在云端环境中执行，不占用本地机器。

    <img src="/images/mobile-app-new-task.png" alt="移动端 APP 的 New Task 页面，已选环境、仓库、分支" style={{ width: "320px", maxWidth: "100%", margin: "0 auto", display: "block" }} />
  </Step>

  <Step title="在会话列表中查看云端任务">
    云端任务会与本地任务并列出现在会话列表中，方便你统一查看进度、状态和待处理项。

    <img src="/images/mobile-app-task-list.png" alt="会话列表中并列展示云端任务与本地任务" style={{ width: "320px", maxWidth: "100%", margin: "0 auto", display: "block" }} />
  </Step>
</Steps>
