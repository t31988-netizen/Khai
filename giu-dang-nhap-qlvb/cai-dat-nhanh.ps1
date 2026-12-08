# Dan toan bo doan nay vao PowerShell (khong can quyen Admin) roi Enter.
$dir = "$env:LOCALAPPDATA\GiuDangNhapQLVB"
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$script = @'
<#
  Giu phien dang nhap trang Quan ly van ban (QLVB) Lai Chau.
  Moi lan chay: voi moi ho so Chrome (Chrome phai dang mo), mo cac trang
  trong $Urls (moi trang mot tab) trong mot cua so moi (dung chung cookie
  dang nhap), doi trang tai xong,
  roi dong dung cua so vua mo. Trinh duyet chua mo thi bo qua.
#>
param(
    # Cac trang can giu dang nhap. Them trang moi: them mot dong '...', vao danh sach.
    [string[]]$Urls = @(
        'https://qlvb.laichau.gov.vn/qlvbdh_lcu/main?lang=vi'
    ),
    [int]$WaitSeconds = 20,
    # Ten ho so (profile) Chrome. De trong = tat ca ho so Chrome tren may.
    # Chi dinh cu the: -Profiles 'Default','Profile 1'
    [string[]]$Profiles = @()
)

$ErrorActionPreference = 'Stop'
$LogFile = Join-Path $PSScriptRoot 'giu-dang-nhap.log'
function Write-Log([string]$msg) {
    $line = '{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $msg
    Add-Content -Path $LogFile -Value $line -Encoding UTF8
}

Add-Type -TypeDefinition @"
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
"@

$Browsers = @(
    @{ Name = 'Chrome'; Process = 'chrome'; Paths = @(
        "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
        "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
        "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") }
)

function Get-Pids($procName) {
    $set = New-Object 'System.Collections.Generic.HashSet[uint32]'
    Get-Process -Name $procName -ErrorAction SilentlyContinue | ForEach-Object { [void]$set.Add([uint32]$_.Id) }
    return ,$set
}

if (-not $Profiles -or $Profiles.Count -eq 0) {
    try {
        $ls = Get-Content "$env:LOCALAPPDATA\Google\Chrome\User Data\Local State" -Raw -Encoding UTF8 | ConvertFrom-Json
        $Profiles = @($ls.profile.info_cache.PSObject.Properties.Name)
    } catch { }
    if (-not $Profiles -or $Profiles.Count -eq 0) { $Profiles = @('Default') }
}

foreach ($b in $Browsers) { foreach ($prof in $Profiles) {
    $tag = "$($b.Name) [$prof]"
    try {
        $exe = $b.Paths | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
        if (-not $exe) { Write-Log "${tag}: chua cai dat, bo qua."; continue }

        $pids = Get-Pids $b.Process
        if ($pids.Count -eq 0) { Write-Log "${tag}: dang dong, bo qua (hay mo va dang nhap san)."; continue }

        $before = [Win]::BrowserWindows($pids)
        Start-Process -FilePath $exe -ArgumentList (@("--profile-directory=`"$prof`"", '--new-window') + $Urls)

        # Tim cua so moi xuat hien
        $new = @()
        for ($i = 0; $i -lt 20 -and $new.Count -eq 0; $i++) {
            Start-Sleep -Milliseconds 500
            $after = [Win]::BrowserWindows((Get-Pids $b.Process))
            $new = @($after | Where-Object { $before -notcontains $_ })
        }
        if ($new.Count -eq 0) { Write-Log "${tag}: da mo trang nhung khong tim thay cua so moi de dong."; continue }

        Start-Sleep -Seconds $WaitSeconds
        foreach ($h in $new) { [void][Win]::PostMessage([IntPtr]$h, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero) } # WM_CLOSE
        Write-Log "${tag}: da truy cap $($Urls.Count) trang va dong cua so."
    } catch {
        Write-Log "${tag}: LOI - $($_.Exception.Message)"
    }
} }
'@
Set-Content -Path "$dir\giu-dang-nhap.ps1" -Value $script -Encoding UTF8
schtasks /Create /F /TN "GiuDangNhapQLVB" /SC MINUTE /MO 10 /TR "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$dir\giu-dang-nhap.ps1`"" /IT
schtasks /Run /TN "GiuDangNhapQLVB"
Start-Sleep -Seconds 60
Get-Content "$dir\giu-dang-nhap.log" -Tail 10
