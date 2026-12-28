# migraine

## 当前实现

仓库现在包含可直接用 Xcode 打开的 `Weilan.xcodeproj`。第一版是离线 iPhone App，使用 SwiftUI 和 SwiftData 保存偏头痛记录：

- 今日页：开始记录、显示持续时间、更新疼痛/症状/药物/诱因、完成发作
- 补记：选择过去的开始和结束时间，并检查时间是否合法或与已有记录重叠
- 历史页：按日期点进详情、更新记录、修正时间、删除记录
- 历史页可以主动导出 JSON 文件，便于备份；导出文件包含健康信息
- 统计页：近 30 天/近 3 个月的次数、平均时长、平均峰值疼痛、每日柱状图和标签统计
- 数据只保存在设备本地，天气卡暂时是后续功能的占位
- 天气：已接入 WeatherKit 当前天气，读取定位后显示气压、湿度、气温，并把每次成功读取的气压快照保存在本机用于 12 小时趋势
- Apple Watch/HealthKit：开发计划已加入，当前 HTML 只展示原型卡片，App 尚未读取真实健康数据

### 运行工程

1. 在 macOS 安装完整 Xcode（当前机器的 Command Line Tools 不包含 iOS SDK）。
2. 双击 `Weilan.xcodeproj`，将 Deployment Target 保持为 iOS 26 或更高。项目面向 iPhone 14 及更新设备，使用系统原生 Liquid Glass。
3. 在 Signing & Capabilities 中选择你的 Apple Developer Team，先运行 iPhone Simulator。
4. 确认开始记录、强制退出后恢复计时、完成、补记和删除流程。

项目源码按 Models、Services、Components 和 Features 组织。统计逻辑位于 Weilan/Services/Statistics.swift，固定数据测试位于 WeilanTests/StatisticsTests.swift。

天气功能需要在 Xcode 的 Signing & Capabilities 中启用 WeatherKit，并允许定位。WeatherKit 是 Apple 系统服务，但需要 Apple Developer Program 账号、有效的 WeatherKit entitlement 和服务额度；拒绝定位或天气请求失败时不影响发作记录。

如果页面显示 “WeatherKit 未授权”：

1. 登录 Apple Developer 网站的 Certificates, Identifiers & Profiles。
2. 找到 App ID com.example.weilan，打开 Capabilities，启用 WeatherKit 并保存。
3. 在 Xcode 的 Weilan target → Signing & Capabilities 中确认 Team、Bundle Identifier 和 WeatherKit 都已启用。
4. 重新连接设备，执行 Product → Clean Build Folder，删除手机上的旧 App 后再运行，让 Xcode 重新生成 provisioning profile。
