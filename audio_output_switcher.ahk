#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================================
; 音频输出切换器
; 轻量级系统托盘工具，快速切换 Windows 音频输出设备
; 快捷键：Alt + Shift + S
; ============================================================

ConfigFile := A_ScriptDir "\config.ini"
SVCL := A_ScriptDir "\lib\SoundVolumeView.exe"

global AudioDevices := []
global CurrentDeviceIndex := 1

; === 初始化 ===
CheckDependencies()
LoadConfig()
SyncCurrentDevice()
SetupTrayMenu()

; ============================================================
; 依赖检查
; ============================================================
CheckDependencies() {
    if !FileExist(SVCL) {
        MsgBox("未找到 SoundVolumeView.exe。`n`n请从以下地址下载 64 位版本：`nhttps://www.nirsoft.net/utils/soundvolumeview-x64.zip`n`n解压后将 SoundVolumeView.exe 放入 lib\ 目录。", "缺少依赖", "Icon!")
        ExitApp()
    }
}

; ============================================================
; 配置管理
; ============================================================
LoadConfig() {
    if !FileExist(ConfigFile) {
        ShowFirstRunWizard()
        return
    }

    i := 1
    Loop {
        device := IniRead(ConfigFile, "Devices", "Device" i, "")
        if (device == "")
            break
        AudioDevices.Push(device)
        i++
    }

    if (AudioDevices.Length == 0) {
        ShowFirstRunWizard()
    }
}

SaveConfig() {
    if FileExist(ConfigFile)
        FileDelete(ConfigFile)

    for i, device in AudioDevices {
        IniWrite(device, ConfigFile, "Devices", "Device" i)
    }
}

; ============================================================
; 设备检测（通过 SoundVolumeView CSV 导出）
; ============================================================
DetectRenderDevices() {
    tempCsv := A_Temp "\sv_devices.csv"

    if FileExist(tempCsv)
        FileDelete(tempCsv)

    RunWait('"' SVCL '" /scomma "' tempCsv '"',, "Hide")

    devices := []
    if !FileExist(tempCsv)
        return devices

    Loop read, tempCsv {
        if (A_Index == 1)
            continue

        line := A_LoopReadLine
        fields := StrSplit(line, ",")
        if (fields.Length >= 3) {
            name := Trim(fields[1], '"')
            itemType := Trim(fields[2], '"')
            direction := Trim(fields[3], '"')

            if (itemType == "Device" && direction == "Render")
                devices.Push(name)
        }
    }

    FileDelete(tempCsv)
    return devices
}

GetCurrentDevice() {
    tempCsv := A_Temp "\sv_current.csv"

    if FileExist(tempCsv)
        FileDelete(tempCsv)

    RunWait('"' SVCL '" /scomma "' tempCsv '"',, "Hide")

    result := ""
    if FileExist(tempCsv) {
        Loop read, tempCsv {
            if (A_Index == 1)
                continue

            line := A_LoopReadLine
            ; CSV 列顺序: Name, Item Type, Direction, Direction Name, Device State, Default Multimedia, ...
            fields := StrSplit(line, ",")
            if (fields.Length >= 6) {
                name := Trim(fields[1], '"')
                itemType := Trim(fields[2], '"')
                direction := Trim(fields[3], '"')
                defaultMulti := Trim(fields[6], '"')

                if (itemType == "Device" && direction == "Render" && defaultMulti == "Default") {
                    result := name
                    break
                }
            }
        }
        FileDelete(tempCsv)
    }

    return result
}

SyncCurrentDevice() {
    global CurrentDeviceIndex
    current := GetCurrentDevice()
    for i, device in AudioDevices {
        if (device == current) {
            CurrentDeviceIndex := i
            return
        }
    }
}

; ============================================================
; 首次配置向导
; ============================================================
ShowFirstRunWizard() {
    allDevices := DetectRenderDevices()

    wizard := Gui("+AlwaysOnTop", "音频输出切换器 - 首次配置")
    wizard.SetFont("s10", "Segoe UI")
    wizard.Add("Text", "w400", "请选择要切换的音频输出设备（按住 Ctrl 或 Shift 可多选）：")

    if (allDevices.Length == 0) {
        wizard.Add("Text", "w400 cRed", "未检测到播放设备。请确保音频设备已连接。")
        listBox := wizard.Add("ListBox", "w400 h180", [])
    } else {
        listBox := wizard.Add("ListBox", "w400 h180 Multi", allDevices)
    }

    wizard.Add("Text", "xm y+10 w400", "提示：列表为空时点击「查看设备名」按钮打开工具查看。")

    btnOK := wizard.Add("Button", "xm y+15 w80 Default", "确定")
    btnOK.OnEvent("Click", (*) => OnWizardOK(wizard, listBox))

    btnHelp := wizard.Add("Button", "x+10 yp w100", "查看设备名")
    btnHelp.OnEvent("Click", (*) => Run('"' SVCL '"'))

    btnCancel := wizard.Add("Button", "x+10 yp w80", "退出")
    btnCancel.OnEvent("Click", (*) => ExitApp())

    wizard.OnEvent("Close", (*) => ExitApp())
    wizard.Show("Center")

    WinWaitClose(wizard.Hwnd)
}

OnWizardOK(wizard, listBox) {
    global AudioDevices

    selected := listBox.Text
    AudioDevices := []

    if (Type(selected) == "Array") {
        for item in selected {
            trimmed := Trim(item)
            if (trimmed != "")
                AudioDevices.Push(trimmed)
        }
    } else {
        if (selected == "") {
            MsgBox("请至少选择一个设备。", "提示", "Icon!")
            return
        }
        for _, name in StrSplit(selected, "|") {
            trimmed := Trim(name)
            if (trimmed != "")
                AudioDevices.Push(trimmed)
        }
    }

    if (AudioDevices.Length == 0) {
        MsgBox("请至少选择一个设备。", "提示", "Icon!")
        return
    }

    SaveConfig()
    wizard.Destroy()
    SetupTrayMenu()
}

; ============================================================
; 托盘菜单
; ============================================================
SetupTrayMenu() {
    A_TrayMenu.Delete()

    A_TrayMenu.Add("切换设备", (*) => CycleDevice())
    A_TrayMenu.Default := "切换设备"
    A_TrayMenu.ClickCount := 1

    A_TrayMenu.Add()

    currentDevice := GetCurrentDevice()

    for i, device in AudioDevices {
        prefix := (device == currentDevice) ? "● " : "○ "
        menuText := prefix device
        A_TrayMenu.Add(menuText, CreateSwitchHandler(device))
    }

    A_TrayMenu.Add()
    A_TrayMenu.Add("重新配置设备...", (*) => ShowFirstRunWizard())
    A_TrayMenu.Add("退出", (*) => ExitApp())

    A_IconTip := "音频输出切换器`n设备数: " AudioDevices.Length "`n按 Alt+Shift+S 切换"
}

CreateSwitchHandler(dev) {
    return (ItemName, ItemPos, Menu) => SwitchToDevice(dev)
}

; ============================================================
; 设备切换
; ============================================================
CycleDevice() {
    global CurrentDeviceIndex

    if (AudioDevices.Length == 0) {
        TrayTip("音频输出切换器", "未配置设备，右键托盘图标配置", 2)
        return
    }

    CurrentDeviceIndex := Mod(CurrentDeviceIndex, AudioDevices.Length) + 1
    SwitchToDevice(AudioDevices[CurrentDeviceIndex])
}

SwitchToDevice(deviceName) {
    global CurrentDeviceIndex

    if (deviceName == "")
        return

    RunWait('"' SVCL '" /SetDefault "' deviceName '" ""',, "Hide")
    RunWait('"' SVCL '" /SetDefault "' deviceName '" "Communications"',, "Hide")

    TrayTip("音频输出切换器", "已切换到: " deviceName, 1)

    for i, device in AudioDevices {
        if (device == deviceName) {
            CurrentDeviceIndex := i
            break
        }
    }

    SetupTrayMenu()
}

; ============================================================
; 全局热键：Alt + Shift + S
; ============================================================
!+s::CycleDevice()
