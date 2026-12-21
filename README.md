# 药准时（MedReminder）

蓝白简约风的安卓吃药提醒应用，为荣耀 WIN（MagicOS）适配。纯原生框架（Java + XML），
**零第三方依赖、无网络权限**，数据全部保存在本机。

## 功能

- 药物自定义：名称、类型（片剂/胶囊/口服液等）、单次剂量、备注
- 重要性三级：高（常驻通知 + 全屏亮屏提醒 + 震动）/ 中（横幅提醒）/ 低（普通通知）
- 提醒时间：每种药可添加多个时间点
- 循环规则：每天 / 间隔 N 天 / 每周指定星期
- 循环次数：共 N 个服药日，达到后自动停止；0 = 长期
- 到点提醒后需点击「确认已服用」，支持稍后 10 分钟、超时补服
- 服药记录：按日期分组，记录实际确认时间，超时标记「补服」
- 桌面组件 5 种尺寸：2×1 胶囊 / 2×2 方卡 / 4×1 横条 / 4×2 清单 / 4×3 大清单
- 开机、改时间、应用更新后自动重建闹钟；每天 0 点刷新今日清单

## 目录结构

```
AndroidManifest.xml     清单（含 5 个 AppWidgetProvider）
src/com/dhr/medreminder/
  Med / Repo            数据模型 + JSON 本地存储
  Schedule / Scheduler  循环规则计算 + AlarmManager 精确闹钟
  AlarmReceiver         到点分级通知
  ConfirmReceiver       通知/组件按钮：确认、稍后
  BootReceiver          开机/改时间重建闹钟
  WidgetBase + Widget*  5 种尺寸桌面组件
  WidgetListService     清单组件列表数据源
  Main/Meds/Edit/History/Settings/Reminder  六个页面
res/                    蓝白主题、布局、矢量图标
build.sh                无 Gradle 手动打包脚本（Linux）
```

## 用 Android Studio 编译

1. Android Studio 直接打开本目录（单模块工程，AGP 7.4.2 + Gradle 7.6.4，需 JDK 17）
2. 首次同步如提示升级 AGP，可保持 7.4.2 或按提示升级（升级后需把 Manifest 里的
   `package` 属性移到 build.gradle 的 `namespace`）
3. Run 到手机即可；minSdk 26（Android 8.0+），targetSdk 34

## 用脚本打包（Linux，无需 Gradle）

```bash
# 准备 build-tools 34 与 platforms/android-34 后：
bash build.sh
# 产物：上级目录 药准时_v1.0.apk
```

## 荣耀 WIN 必做设置

系统管家 → 应用启动管理 → 药准时 → 关闭自动管理，允许自启动/关联启动/后台活动；
设置中允许通知、精确闹钟、电池优化白名单（应用内「设置」页有一键跳转）。