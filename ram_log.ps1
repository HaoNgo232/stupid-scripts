param(
    [int]$IntervalSec = 2,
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
$mdPath = Join-Path $logsDir "ram_$stamp.md"
$inv = [Globalization.CultureInfo]::InvariantCulture

function Fmt([double]$v, [string]$f) { return $v.ToString($f, $inv) }

function Format-Span([TimeSpan]$t) {
    if ($t.TotalHours -ge 1) {
        return ('{0}h {1:00}m {2:00}s' -f [int][Math]::Floor($t.TotalHours), $t.Minutes, $t.Seconds)
    }
    return ('{0}m {1:00}s' -f $t.Minutes, $t.Seconds)
}

function Get-TopProcs {
    Get-Process | Group-Object ProcessName | ForEach-Object {
        [pscustomobject]@{
            Name = $_.Name
            MB = [math]::Round((($_.Group | Measure-Object WorkingSet64 -Sum).Sum) / 1MB)
        }
    } | Sort-Object MB -Descending | Select-Object -First 5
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

$samples = New-Object System.Collections.Generic.List[object]
$writer = New-Object System.IO.StreamWriter($csvPath, $false, (New-Object System.Text.UTF8Encoding($false)))
$writer.AutoFlush = $true
$writer.WriteLine('time,ram_used_pct,ram_used_mb,ram_avail_mb,ram_total_mb,commit_used_pct,commit_used_mb,commit_limit_mb,top_processes')

$startedAt = Get-Date
$intervalMs = [Math]::Max(200, $IntervalSec * 1000)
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
            $now.ToString('yyyy-MM-dd HH:mm:ss'), (Fmt $usedPct 'F1'), (Fmt $usedMB 'F0'), (Fmt $availMB 'F0'), `
            (Fmt $totalMB 'F0'), (Fmt $commitPct 'F1'), (Fmt $commitUsedMB 'F0'), (Fmt $commitLimitMB 'F0'), $topStr))

        $samples.Add([pscustomobject]@{
            Time = $now
            UsedPct = $usedPct
            UsedMB = $usedMB
            AvailMB = $availMB
            TotalMB = $totalMB
            CommitPct = $commitPct
            CommitUsedMB = $commitUsedMB
            CommitLimitMB = $commitLimitMB
            Top = $top
        })

        $topShort = ($top | ForEach-Object { '{0} {1}MB' -f $_.Name, $_.MB }) -join ', '
        $line = '  [{0}] RAM {1}%  {2}/{3} GB  top: {4}' -f $now.ToString('HH:mm:ss'), (Fmt $usedPct 'F1'), `
            (Fmt ($usedMB / 1024) 'F1'), (Fmt ($totalMB / 1024) 'F1'), $topShort
        if ($line.Length -gt 110) { $line = $line.Substring(0, 110) }
        Write-Host ("`r" + $line.PadRight(112)) -NoNewline -ForegroundColor DarkGray

        if ($MaxSamples -gt 0 -and $samples.Count -ge $MaxSamples) { break }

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

    $endAt = Get-Date
    $md = New-Object System.Collections.Generic.List[string]
    $md.Add('# RAM usage log summary')
    $md.Add('')
    $md.Add(('- Start: ' + $startedAt.ToString('yyyy-MM-dd HH:mm:ss')))
    $md.Add(('- End: ' + $endAt.ToString('yyyy-MM-dd HH:mm:ss')))
    $md.Add(('- Duration: ' + (Format-Span ($endAt - $startedAt))))
    $md.Add(('- Samples: {0} (every {1} s)' -f $samples.Count, $IntervalSec))
    $md.Add('')

    if ($samples.Count -gt 0) {
        $uStat = $samples | ForEach-Object { $_.UsedPct } | Measure-Object -Minimum -Maximum -Average
        $peak = $samples | Sort-Object UsedPct -Descending | Select-Object -First 1
        $cStat = $samples | ForEach-Object { $_.CommitPct } | Measure-Object -Minimum -Maximum -Average
        $over80 = @($samples | Where-Object { $_.UsedPct -ge 80 }).Count
        $over90 = @($samples | Where-Object { $_.UsedPct -ge 90 }).Count

        $md.Add('## RAM')
        $md.Add(('- Total physical: {0} GB' -f (Fmt ($samples[0].TotalMB / 1024) 'F1')))
        $md.Add(('- Used: min {0}%, avg {1}%, max {2}% (at {3})' -f `
            (Fmt $uStat.Minimum 'F1'), (Fmt $uStat.Average 'F1'), (Fmt $uStat.Maximum 'F1'), `
            $peak.Time.ToString('yyyy-MM-dd HH:mm:ss')))
        $md.Add(('- Samples at or above 80%: {0}; at or above 90%: {1}' -f $over80, $over90))
        $md.Add(('- Commit charge: min {0}%, avg {1}%, max {2}%' -f `
            (Fmt $cStat.Minimum 'F1'), (Fmt $cStat.Average 'F1'), (Fmt $cStat.Maximum 'F1')))
        $md.Add('')

        $procMax = @{}
        foreach ($s in $samples) {
            foreach ($t in $s.Top) {
                if (-not $procMax.ContainsKey($t.Name) -or $t.MB -gt $procMax[$t.Name]) {
                    $procMax[$t.Name] = $t.MB
                }
            }
        }
        $md.Add('## Top processes (peak working set while in top 5)')
        $procMax.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10 | ForEach-Object {
            $md.Add(('- {0}: {1} MB' -f $_.Key, $_.Value))
        }
        $md.Add('')

        $jumps = New-Object System.Collections.Generic.List[object]
        for ($i = 1; $i -lt $samples.Count; $i++) {
            $d = $samples[$i].UsedMB - $samples[$i - 1].UsedMB
            if ([Math]::Abs($d) -ge 200) {
                $jumps.Add([pscustomobject]@{
                    Time = $samples[$i].Time
                    Delta = $d
                    From = $samples[$i - 1].UsedPct
                    To = $samples[$i].UsedPct
                })
            }
        }
        $md.Add('## Big jumps in used RAM (>= 200 MB between samples)')
        if ($jumps.Count -eq 0) {
            $md.Add('- None')
        }
        else {
            $jumps | Sort-Object { [Math]::Abs($_.Delta) } -Descending | Select-Object -First 10 | ForEach-Object {
                $sign = if ($_.Delta -ge 0) { '+' } else { '-' }
                $md.Add(('- {0}: {1}{2} MB ({3}% -> {4}%)' -f `
                    $_.Time.ToString('HH:mm:ss'), $sign, (Fmt ([Math]::Abs($_.Delta)) 'F0'), `
                    (Fmt $_.From 'F1'), (Fmt $_.To 'F1')))
            }
        }
        $md.Add('')

        $md.Add(('Full CSV: `' + $csvPath + '`'))
    }

    Set-Content -LiteralPath $mdPath -Value $md -Encoding UTF8

    Write-Host '=== RAM log da dung ===' -ForegroundColor Cyan
    Write-Host ('  CSV    : ' + $csvPath)
    Write-Host ('  Bao cao: ' + $mdPath) -ForegroundColor Green
    Write-Host '  Gui file .md (hoac .csv) nay cho agent de phan tich.' -ForegroundColor Yellow
    try { Set-Clipboard -Value $mdPath } catch { }
}
