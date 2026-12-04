# 宝马自检 · NinebotDash 自定义主题

为九号 **M5 100**（5 寸 TFT 仪表，848×480）打造的宝马风仪表主题，基于开源投屏工具 [NinebotDash](https://github.com/zyfzsi/NinebotDash) 的社区主题机制开发。深黑底、圆弧大表盘、蓝白圆标——最有仪式感的是投屏开始时完整播放一遍约 2.3 秒的**开机自检动画**，随后进入实时数据主界面。

（落定主界面图与自检动画预览视频为二进制文件，未随本源码目录上传；实车效果为主题实时渲染，可装 APK 直接看。）

## 效果说明

**开机自检（约 2.3 秒，投屏开始时播放一遍）**

1. 蓝白圆标在屏幕中央淡入，伴「SELF CHECK」字样，随后缩小飞向左上角成为常驻徽标
2. 时速表光弧从 0 扫到满格再回落，中央数字同步跳动
3. 故障灯带（ENG / BAT / TCS / ABS / BEAM / 左右转向）全亮后逐个熄灭，只剩绿色 READY
4. 右侧数据列（模式、电量、续航、行程、时钟）依次浮现，落定为主界面

**落定主界面**

- 240° 圆弧时速表（80% 刻度后为红区），中央大号车速数字，下方 MAX/AVG 记录
- 模式徽标、电量条（真实百分比 + 电压）、续航里程、本次行程（TRIP）、时钟、气温（有数据时）
- 左下角 M 风格三色斜条；导航投屏时表盘平滑让位并显示导航视口；有胎压数据时显示胎压组件

## 功能清单（数据来源与限制）

| 功能 | 实现 | 数据来源 / 限制 |
|---|---|---|
| 开机自检动画 | ✅ 完整实现 | 主题内时间轴（以投屏数据流启动为锚点），约 2.3 秒 |
| 车速 / 电量 / 续航 / 行程 / 胎压 | ✅ 真实数据 | NinebotDash 遥测（蓝牙实车数据或 GPS）；无数据的项目自动隐藏，不写死假数 |
| 模式徽标 P / A / C / F / X1 / X2 | ⚠️ 派生映射 | 主题 API **没有真实档位字段**，由功率等级与 nitro 状态映射：驻车=P、行驶=A、eco=C、sport=F、boost=X1、满功率/氮气=X2；切换时有字母脉冲 + 光弧换色动画。GPS 模式下只能得到 P/A |
| 功率页 | ✅ 真实数据 | 蓝牙模式显示实时功率（W）、输出/回收弧、峰值与回收峰值；GPS 模式无功率，按 NinebotDash 其他主题惯例改显纵向 G 值 |
| 音乐页 | ⚠️ 占位演示 | 主题 API **没有媒体/音乐数据源**；页面为完整宝马媒体风视觉，曲目为演示数据且画面上有明确标注，不冒充真实在播 |
| 多页切换 | ⚠️ 状态驱动 | 主题层没有功能键/手势事件机制；页面按骑行状态自动切换（高功率→功率页、驻车停留→音乐页、导航时强制主页），带交叉淡入过渡 |

## 安装使用

1. 安装定制版 NinebotDash APK（包含本主题的构建产物；构建方法见下节）
2. 手机连接九号仪表热点，按 NinebotDash 原项目说明开启投屏
3. 在主题列表中选择社区主题「**宝马自检**」（id: `bmwcheck`）
4. 投屏开始即自动播放开机自检动画，随后进入实时主界面

> iOS 端：本主题为标准 NinebotDash 单文件 Swift 主题，同样可被原项目同步与使用。

## 构建方法

```bash
# 1) 将主题文件放入 NinebotDash 仓库
cp theme/BmwCheckTheme.swift <NinebotDash>/Sources/NinebotDashCore/Themes/Community/

# 2) 同步生成 Android Kotlin 代码与双端索引（Kotlin 文件也已附在本仓库 theme/ 下备查）
cd <NinebotDash> && python3 Tools/sync_themes.py

# 3) 编译 Android APK（需 JDK 17 + JDK 21、Android SDK 35）
cd AndroidApp && ./gradlew :app:assembleDebug
```

## 目录

- `theme/BmwCheckTheme.swift` — 主题源码（唯一手写文件）
- `theme/BmwCheckTheme.kt` — 由 sync_themes.py 生成的 Android 端代码

## 开源许可与致谢

- 本主题基于 [NinebotDash](https://github.com/zyfzsi/NinebotDash)（作者 zyfzsi）开发，遵循 **GPL-3.0** 协议开源，完整许可文本见 [LICENSE](LICENSE)。
- 感谢 NinebotDash 项目提供的主题机制、遥测 API 与设计规范。
- 本主题为个人学习作品，与宝马公司无关；画面中的圆标为通用几何图形绘制，并非 BMW 商标。
