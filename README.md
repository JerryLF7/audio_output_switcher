# 音频输出切换器

轻量级 Windows 系统托盘工具，一键快速切换音频输出设备。

## 功能

- **系统托盘图标**：左键单击循环切换设备，右键菜单精确选择
- **全局快捷键**：`Alt + Shift + S` 快速切换
- **自动检测**：首次运行自动列出所有音频播放设备
- **同步通信设备**：切换时同时更新多媒体和通信默认设备（覆盖 Teams / Discord / Zoom 等会议应用）

## 文件结构

```
audio_output_switcher/
├── audio_output_switcher.ahk    # 主脚本
├── lib/
│   └── SoundVolumeView.exe      # NirSoft 音频控制工具
└── README.md
```

## 使用方法

### 前提条件

安装 [AutoHotkey v2](https://www.autohotkey.com/)（仅运行源码需要，打包后无需安装）。

### 运行

双击 `audio_output_switcher.ahk` 启动，系统托盘会出现一个默认图标。

### 首次配置

1. 首次运行会自动检测所有音频输出设备，弹出选择窗口
2. 按住 **Ctrl** 或 **Shift** 可多选要在之间切换的设备（至少选 2 个）
3. 点击**确定**保存配置
4. 如果列表为空，点击**查看设备名**打开 SoundVolumeView 查看

### 日常使用

| 操作 | 说明 |
|------|------|
| `Alt + Shift + S` | 在配置的设备间循环切换 |
| 左键单击托盘图标 | 同上 |
| 右键托盘图标 | 打开菜单，可选择指定设备、重新配置或退出 |

## 重新配置

右键托盘图标 → **重新配置设备...**，可重新选择要切换的设备。

## 打包为独立 exe

如果不想安装 AutoHotkey，可用 Ahk2Exe 打包：

```powershell
# AutoHotkey 安装目录下找到 Ahk2Exe.exe
Ahk2Exe /in audio_output_switcher.ahk /out AudioSwitcher.exe /compress 1
```

打包后的 `AudioSwitcher.exe` 仍需 `lib\SoundVolumeView.exe` 在同目录下。

## 配置存储

设备列表保存在脚本同目录的 `config.ini` 中，格式如下：

```ini
[Devices]
Device1=Speakers (Realtek(R) Audio)
Device2=Headphones (USB Audio)
```

## 依赖

- [SoundVolumeView](https://www.nirsoft.net/utils/sound_volume_view.html) by Nir Sofer — 绿色单文件，已包含在 `lib/` 目录

## 许可

本项目脚本部分自由使用。SoundVolumeView 为 NirSoft 作品，遵循其使用条款。
