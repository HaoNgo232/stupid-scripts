$ErrorActionPreference = 'Stop'

function Get-Minutes {
    while ($true) {
        $raw = (Read-Host 'Nhap so phut (1-999999)').Trim()
        if ($raw -match '^[0-9]{1,6}$') {
            $n = [int]$raw
            if ($n -ge 1) { return $n }
        }
        Write-Host '  Khong hop le. Chi nhap so nguyen tu 1 den 999999.' -ForegroundColor Red
    }
}

$minutes = Get-Minutes
$totalSeconds = [long]$minutes * 60
$endAt = (Get-Date).AddSeconds($totalSeconds)
$shutdownAt = $endAt.ToString('HH:mm:ss')
$Host.UI.RawUI.WindowTitle = "Shutdown Timer - $minutes phut"

$rule = '  +' + ('-' * 56) + '+'
Write-Host ''
Write-Host $rule -ForegroundColor DarkCyan
Write-Host ('  |  ' + 'SHUTDOWN TIMER'.PadRight(54) + '|') -ForegroundColor Cyan
Write-Host ('  |  ' + ("Tu dong tat may sau $minutes phut").PadRight(54) + '|') -ForegroundColor White
Write-Host ('  |  ' + ("Du kien tat luc $shutdownAt").PadRight(54) + '|') -ForegroundColor White
Write-Host ('  |  ' + 'Nhan Ctrl+C de huy'.PadRight(54) + '|') -ForegroundColor DarkGray
Write-Host $rule -ForegroundColor DarkCyan
Write-Host ''

$barWidth = 24
try {
    while ($true) {
        $sec = [int][Math]::Ceiling(($endAt - (Get-Date)).TotalSeconds)
        if ($sec -le 0) { break }

        $ts = [TimeSpan]::FromSeconds($sec)
        $hours = [int][Math]::Floor($ts.TotalHours)
        $clock = '{0:D2}:{1:D2}:{2:D2}' -f $hours, $ts.Minutes, $ts.Seconds

        $ratio = [Math]::Min(1.0, [Math]::Max(0.0, ($totalSeconds - $sec) / [double]$totalSeconds))
        $filled = [int][Math]::Floor($ratio * $barWidth)
        $bar = ('=' * $filled) + (' ' * ($barWidth - $filled))
        $line = '  Con lai  {0}  [{1}]  {2,3}%' -f $clock, $bar, [int][Math]::Floor($ratio * 100)

        if ($sec -le 60) { $color = 'Red' }
        elseif ($sec -le 300) { $color = 'Yellow' }
        else { $color = 'Green' }
        Write-Host ("`r" + $line + (' ' * 20)) -NoNewline -ForegroundColor $color
        Start-Sleep -Milliseconds 200
    }
}
finally {
    Write-Host ''
}

Write-Host ''
Write-Host '  Dang tat may...' -ForegroundColor Red
Stop-Computer -Force
