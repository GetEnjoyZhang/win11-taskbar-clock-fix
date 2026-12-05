<# : batch portion
@echo off
setlocal
title Taskbar Clock Color Fix
rem Single-file launcher: the PowerShell code is read from this same file.
rem How this batch/PowerShell hybrid works: https://stackoverflow.com/a/59348074
powershell -NoProfile -ExecutionPolicy Bypass -Command "& ([scriptblock]::Create((Get-Content -Raw -Encoding UTF8 -LiteralPath '%~f0'))) %*"
exit /b %errorlevel%
: end batch / begin powershell #>

<#
    Windows 11 任务栏透明后时钟看不清 —— 一键切换时钟文字颜色
    Taskbar Clock Color Fix for Windows 11 (transparent taskbar)

    适用场景 / When to use
      用了 TranslucentTB 等工具把任务栏设成全透明之后：
        · 壁纸偏浅色 → 白色的时钟、托盘图标看不清  → 选 [1] 变黑字
        · 壁纸偏深色 → 浅色模式下的黑色时钟看不清  → 选 [2] 变白字

    原理 / How it works
      Windows 11 任务栏的文字颜色跟随「设置 → 个性化 → 颜色 → 选择模式」里的 Windows 模式：
        浅色 = 黑字，深色 = 白字。
      另外「在开始菜单和任务栏上显示主题色」打开时，任务栏内容会强制使用白字。
      本脚本只修改当前用户的下面两个注册表值，不改「应用模式」，也不需要管理员权限：
        HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize
          SystemUsesLightTheme  1 = Windows 模式浅色（黑字），0 = 深色（白字）
          ColorPrevalence       1 = 开始菜单/任务栏使用主题色，0 = 不使用

    用法 / Usage
      双击本文件，按提示选择即可。
      命令行：
        TaskbarClockFix.bat black    黑字（适合浅色壁纸）
        TaskbarClockFix.bat white    白字（适合深色壁纸）
        TaskbarClockFix.bat status   只查看当前设置，不做修改

    副作用 / Side effect
      选「黑字」后 Windows 模式变为浅色，开始菜单、搜索、通知等系统界面也会变成浅色。
      选「白字」会把切到黑字时关掉的「主题色」开关恢复原状。
#>

$ErrorActionPreference = 'Stop'

$personalize = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
$stateKey    = 'HKCU:\Software\TaskbarClockColorFix'   # 记住原来的「主题色」开关，切回白字时恢复

function Get-Dword([string]$Path, [string]$Name) {
    $value = (Get-ItemProperty -Path $Path -Name $Name -ErrorAction SilentlyContinue).$Name
    if ($null -eq $value) { 0 } else { [int]$value }
}

function Set-Dword([string]$Path, [string]$Name, [int]$Value) {
    if (-not (Test-Path -Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    Set-ItemProperty -Path $Path -Name $Name -Value $Value -Type DWord
}

function Get-SavedAccent {
    $value = (Get-ItemProperty -Path $stateKey -Name 'ColorPrevalence' -ErrorAction SilentlyContinue).ColorPrevalence
    if ($null -eq $value) { $null } else { [int]$value }
}

function Update-Theme {
    # 广播 WM_SETTINGCHANGE，让任务栏和开始菜单立刻刷新（和在「设置」里切换主题的效果一样）
    try {
        $signature = '[DllImport("user32.dll")] public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out IntPtr lpdwResult);'
        Add-Type -MemberDefinition $signature -Name NativeMethods -Namespace TaskbarClockFix
        $result = [IntPtr]::Zero
        [TaskbarClockFix.NativeMethods]::SendMessageTimeout([IntPtr]0xFFFF, 0x1A, [UIntPtr]::Zero, 'ImmersiveColorSet', 2, 3000, [ref]$result) | Out-Null
    } catch { }
}

function Get-State {
    $light     = (Get-Dword $personalize 'SystemUsesLightTheme') -eq 1
    $appsLight = (Get-Dword $personalize 'AppsUseLightTheme') -eq 1
    $accent    = (Get-Dword $personalize 'ColorPrevalence') -eq 1

    # 「主题色」开关打开时，任务栏内容强制为白色
    $text = if ($light -and -not $accent) { 'black' } else { 'white' }
    $windowsMode = if ($light) { '浅色 (light)' } else { '深色 (dark)' }
    $appsMode = if ($appsLight) { '浅色 (light)' } else { '深色 (dark)' }
    $textLabel = if ($text -eq 'black') { '黑色 (black)' } else { '白色 (white)' }

    [pscustomobject]@{
        Text        = $text
        TextLabel   = $textLabel
        WindowsMode = $windowsMode
        AppsMode    = $appsMode
        Accent      = $accent
    }
}

function Set-ClockColor([string]$Color) {
    if ($Color -eq 'black') {
        # 第一次切换时记下原来的「主题色」开关，之后不再覆盖
        if ((Get-Dword $personalize 'ColorPrevalence') -eq 1 -and $null -eq (Get-SavedAccent)) {
            Set-Dword $stateKey 'ColorPrevalence' 1
        }
        Set-Dword $personalize 'SystemUsesLightTheme' 1
        Set-Dword $personalize 'ColorPrevalence' 0
    } else {
        Set-Dword $personalize 'SystemUsesLightTheme' 0
        # 把切到黑字时关掉的「主题色」开关恢复
        $saved = Get-SavedAccent
        if ($null -ne $saved) {
            if ($saved -eq 1) { Set-Dword $personalize 'ColorPrevalence' 1 }
            Remove-Item -Path $stateKey -Force
        }
    }
    Update-Theme
}

function Show-State {
    $s = Get-State
    $accentLabel = if ($s.Accent) { '开 (on)' } else { '关 (off)' }
    Write-Host ''
    Write-Host '  当前设置 / Current settings' -ForegroundColor Cyan
    Write-Host "    Windows 模式 (Windows mode)             : $($s.WindowsMode)"
    Write-Host "    应用模式 (App mode)                    : $($s.AppsMode)   本脚本不会修改 / not touched"
    Write-Host "    主题色用于开始菜单和任务栏 (Accent color) : $accentLabel"
    Write-Host "    任务栏时钟文字 (Taskbar clock text)     : $($s.TextLabel)"
}

function Invoke-Fix([string]$Color) {
    Set-ClockColor $Color
    Start-Sleep -Milliseconds 500

    Write-Host ''
    if ((Get-State).Text -eq $Color) {
        $label = if ($Color -eq 'black') { '黑色 (black)' } else { '白色 (white)' }
        Write-Host "  完成！任务栏时钟文字已切换为 $label" -ForegroundColor Green
        if ($Color -eq 'black') {
            Write-Host '  注意：Windows 模式现在是浅色，开始菜单 / 搜索 / 通知等系统界面也会变成浅色。'
        }
        Write-Host '  如果任务栏没有立刻变化，请注销后重新登录。'
        Write-Host '  If the taskbar does not change right away, sign out and sign back in.'
    } else {
        Write-Host '  设置已写入，但似乎没有生效。请注销后重新登录再试。' -ForegroundColor Yellow
        Write-Host '  Settings were written, but did not seem to apply. Please sign out and sign back in.'
    }
}

function Pause-BeforeExit {
    # 双击运行（输入没有被重定向）时让窗口停留，方便看清结果
    if (-not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected) { cmd /c pause | Out-Null }
}

try {
    Write-Host ''
    Write-Host '======================================================' -ForegroundColor Cyan
    Write-Host '  Windows 11 任务栏时钟看不清？一键切换时钟文字颜色'
    Write-Host '  Taskbar Clock Color Fix for Windows 11'
    Write-Host '======================================================' -ForegroundColor Cyan
    Write-Host ''
    Write-Host '  任务栏透明（TranslucentTB 等）后，时钟是白字，遇到浅色壁纸就看不清。'
    Write-Host '  Transparent taskbar + light wallpaper = invisible white clock.'
    Write-Host '  本脚本通过切换 Windows 模式，把时钟文字变成黑色或白色；应用模式保持不变。'

    if (Get-Process -Name 'TranslucentTB' -ErrorAction SilentlyContinue) {
        Write-Host '  已检测到 TranslucentTB 正在运行。'
    }

    Show-State

    $arg = ''
    if ($args.Count -gt 0) { $arg = ([string]$args[0]).Trim().ToLower() }

    if ($arg) {
        if ($arg -in 'black', 'white') {
            Invoke-Fix $arg
        } elseif ($arg -ne 'status') {
            Write-Host ''
            Write-Host "  未知参数 / Unknown argument: $arg   可用 / valid: black, white, status" -ForegroundColor Yellow
        }
    } else {
        Write-Host ''
        Write-Host '  请选择 / Choose one:' -ForegroundColor Cyan
        Write-Host '    [1] 时钟变黑字 —— 壁纸偏浅色时选这个    Black clock (for light wallpapers)'
        Write-Host '    [2] 时钟变白字 —— 壁纸偏深色时选这个    White clock (for dark wallpapers)'
        Write-Host ''
        $choice = ([string](Read-Host '  输入 1 或 2 后回车，直接回车则取消 / Enter 1 or 2 (Enter to cancel)')).Trim()
        if ($choice -eq '1') {
            Invoke-Fix 'black'
        } elseif ($choice -eq '2') {
            Invoke-Fix 'white'
        } elseif ($choice) {
            Write-Host ''
            Write-Host '  输入无效，没有做任何修改。Invalid input, nothing changed.' -ForegroundColor Yellow
        } else {
            Write-Host ''
            Write-Host '  已取消，没有做任何修改。Cancelled, nothing changed.'
        }
    }

    Pause-BeforeExit
    exit 0
} catch {
    Write-Host ''
    Write-Host "  出错了 / Something went wrong: $($_.Exception.Message)" -ForegroundColor Red
    Pause-BeforeExit
    exit 1
}
