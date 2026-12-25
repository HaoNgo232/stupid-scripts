param(
    [double]$IntervalSec = 1,
    [int]$TopN = 10,
    [int]$MaxSamples = 0
)

$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public static class RamProbe
{
    [StructLayout(LayoutKind.Sequential)]
    struct MEMORYSTATUSEX
    {
        public uint dwLength;
        public uint dwMemoryLoad;
        public ulong ullTotalPhys;
        public ulong ullAvailPhys;
        public ulong ullTotalPageFile;
        public ulong ullAvailPageFile;
        public ulong ullTotalVirtual;
        public ulong ullAvailVirtual;
        public ulong ullAvailExtendedVirtual;
    }

    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool GlobalMemoryStatusEx(ref MEMORYSTATUSEX lpBuffer);

    public static ulong[] Get()
    {
        MEMORYSTATUSEX m = new MEMORYSTATUSEX();
        m.dwLength = (uint)Marshal.SizeOf(typeof(MEMORYSTATUSEX));
        if (!GlobalMemoryStatusEx(ref m))
            throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
        return new ulong[] { m.dwMemoryLoad, m.ullTotalPhys, m.ullAvailPhys, m.ullTotalPageFile, m.ullAvailPageFile };
    }
}
'@

$logsDir = Join-Path $PSScriptRoot 'logs'
if (-not (Test-Path -LiteralPath $logsDir)) {
    New-Item -ItemType Directory -Path $logsDir | Out-Null
}

$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$csvPath = Join-Path $logsDir "ram_$stamp.csv"
$inv = [Globalization.CultureInfo]::InvariantCulture

function Fmt([double]$v, [string]$f) { return $v.ToString($f, $inv) }

function Get-TopProcs {
    Get-Process | Group-Object ProcessName | ForEach-Object {
        [pscustomobject]@{
            Name = $_.Name
            MB = [math]::Round((($_.Group | Measure-Object WorkingSet64 -Sum).Sum) / 1MB)
        }
    } | Sort-Object MB -Descending | Select-Object -First $TopN
}

function Test-StopKey {
    if ([Console]::IsInputRedirected) { return $false }
    try {
        while ([Console]::KeyAvailable) {
            $k = [Console]::ReadKey($true)
            if ($k.Key -eq [ConsoleKey]::Q -or $k.Key -eq [ConsoleKey]::Escape) { return $true }
        }
    }
    catch { }
    return $false
}

$sampleCount = 0
$writer = New-Object System.IO.StreamWriter($csvPath, $false, (New-Object System.Text.UTF8Encoding($false)))
$writer.AutoFlush = $true
$writer.WriteLine('time,ram_used_pct,ram_used_mb,ram_avail_mb,ram_total_mb,commit_used_pct,commit_used_mb,commit_limit_mb,top_processes')

$intervalMs = [Math]::Max(100, [int]($IntervalSec * 1000))
$sw = [Diagnostics.Stopwatch]::StartNew()
$nextTick = 0
$stop = $false

try {
    Write-Host 'RAM logger dang chay. Bam Q (hoac Esc) de dung.' -ForegroundColor Cyan
    Write-Host ''

    while (-not $stop) {
        $now = Get-Date
        $m = [RamProbe]::Get()
        $totalMB = $m[1] / 1MB
        $availMB = $m[2] / 1MB
        $usedMB = $totalMB - $availMB
        $usedPct = if ($totalMB -gt 0) { $usedMB / $totalMB * 100 } else { 0 }
        $commitLimitMB = $m[3] / 1MB
        $commitUsedMB = $commitLimitMB - ($m[4] / 1MB)
        $commitPct = if ($commitLimitMB -gt 0) { $commitUsedMB / $commitLimitMB * 100 } else { 0 }

        try { $top = @(Get-TopProcs) } catch { $top = @() }
        $topStr = ($top | ForEach-Object { '{0}:{1}' -f $_.Name, $_.MB }) -join ';'

        $writer.WriteLine(('{0},{1},{2},{3},{4},{5},{6},{7},{8}' -f `
            $now.ToString('yyyy-MM-dd HH:mm:ss.fff'), (Fmt $usedPct 'F1'), (Fmt $usedMB 'F0'), (Fmt $availMB 'F0'), `
            (Fmt $totalMB 'F0'), (Fmt $commitPct 'F1'), (Fmt $commitUsedMB 'F0'), (Fmt $commitLimitMB 'F0'), $topStr))
        $sampleCount++

        $topShort = ($top | Select-Object -First 5 | ForEach-Object { '{0} {1}MB' -f $_.Name, $_.MB }) -join ', '
        $line = '  [{0}] RAM {1}%  {2}/{3} GB  top: {4}' -f $now.ToString('HH:mm:ss'), (Fmt $usedPct 'F1'), `
            (Fmt ($usedMB / 1024) 'F1'), (Fmt ($totalMB / 1024) 'F1'), $topShort
        if ($line.Length -gt 110) { $line = $line.Substring(0, 110) }
        Write-Host ("`r" + $line.PadRight(112)) -NoNewline -ForegroundColor DarkGray

        if ($MaxSamples -gt 0 -and $sampleCount -ge $MaxSamples) { break }

        $nextTick += $intervalMs
        while ($sw.ElapsedMilliseconds -lt $nextTick) {
            if (Test-StopKey) { $stop = $true; break }
            Start-Sleep -Milliseconds 50
        }
    }
}
finally {
    try { $writer.Flush(); $writer.Dispose() } catch { }
    Write-Host ''
    Write-Host '=== RAM log da dung ===' -ForegroundColor Cyan
    Write-Host ('  File log: ' + $csvPath) -ForegroundColor Green
    Write-Host ('  Samples : ' + $sampleCount) -ForegroundColor Green
    Write-Host '  Gui file .csv nay cho agent de phan tich.' -ForegroundColor Yellow
    try { Set-Clipboard -Value $csvPath } catch { }
}
