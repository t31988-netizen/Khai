<#
  Giu phien dang nhap trang Quan ly van ban (QLVB) Lai Chau.
  Moi lan chay: voi moi trinh duyet dang mo (Chrome, Edge), mo trang QLVB
  trong mot cua so moi (dung chung cookie dang nhap), doi trang tai xong,
  roi dong dung cua so vua mo. Trinh duyet chua mo thi bo qua.
#>
param(
    [string]$Url = 'https://qlvb.laichau.gov.vn/qlvbdh_lcu/main?lang=vi',
    [int]$WaitSeconds = 20
)

$ErrorActionPreference = 'Stop'
$LogFile = Join-Path $PSScriptRoot 'giu-dang-nhap.log'
function Write-Log([string]$msg) {
    $line = '{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $msg
    Add-Content -Path $LogFile -Value $line -Encoding UTF8
}

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
public static class Win {
    delegate bool EnumProc(IntPtr h, IntPtr p);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr p);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] static extern int GetWindowTextLength(IntPtr h);
    [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
    public static List<long> BrowserWindows(HashSet<uint> pids) {
        var r = new List<long>();
        EnumWindows((h, p) => {
            uint pid; GetWindowThreadProcessId(h, out pid);
            if (!pids.Contains(pid) || !IsWindowVisible(h) || GetWindowTextLength(h) == 0) return true;
            var sb = new StringBuilder(64); GetClassName(h, sb, 64);
            if (sb.ToString() == "Chrome_WidgetWin_1") r.Add(h.ToInt64());
            return true;
        }, IntPtr.Zero);
        return r;
    }
}
'@

$Browsers = @(
    @{ Name = 'Chrome'; Process = 'chrome'; Paths = @(
        "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
        "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
        "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") },
    @{ Name = 'Edge'; Process = 'msedge'; Paths = @(
        "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
        "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") }
)

function Get-Pids($procName) {
    $set = New-Object 'System.Collections.Generic.HashSet[uint32]'
    Get-Process -Name $procName -ErrorAction SilentlyContinue | ForEach-Object { [void]$set.Add([uint32]$_.Id) }
    return ,$set
}

foreach ($b in $Browsers) {
    try {
        $exe = $b.Paths | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
        if (-not $exe) { Write-Log "$($b.Name): chua cai dat, bo qua."; continue }

        $pids = Get-Pids $b.Process
        if ($pids.Count -eq 0) { Write-Log "$($b.Name): dang dong, bo qua (hay mo va dang nhap san)."; continue }

        $before = [Win]::BrowserWindows($pids)
        Start-Process -FilePath $exe -ArgumentList @('--new-window', $Url)

        # Tim cua so moi xuat hien
        $new = @()
        for ($i = 0; $i -lt 20 -and $new.Count -eq 0; $i++) {
            Start-Sleep -Milliseconds 500
            $after = [Win]::BrowserWindows((Get-Pids $b.Process))
            $new = @($after | Where-Object { $before -notcontains $_ })
        }
        if ($new.Count -eq 0) { Write-Log "$($b.Name): da mo trang nhung khong tim thay cua so moi de dong."; continue }

        Start-Sleep -Seconds $WaitSeconds
        foreach ($h in $new) { [void][Win]::PostMessage([IntPtr]$h, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero) } # WM_CLOSE
        Write-Log "$($b.Name): da truy cap trang QLVB va dong cua so."
    } catch {
        Write-Log "$($b.Name): LOI - $($_.Exception.Message)"
    }
}
