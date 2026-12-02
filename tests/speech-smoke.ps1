param(
    [Parameter(Mandatory)][string]$WorkerPath,
    [Parameter(Mandatory)][string]$OutputDirectory
)

$ErrorActionPreference = 'Stop'
$workerText = [IO.File]::ReadAllText($WorkerPath)
$loopPosition = $workerText.IndexOf('if (Test-Path -LiteralPath $readyPath)', [StringComparison]::Ordinal)
if ($loopPosition -lt 0) { throw 'Cannot locate worker request loop.' }
$setup = $workerText.Substring(0, $loopPosition)
$setup = [Regex]::Replace($setup, '\$parentProcessId = \d+',
    '$parentProcessId = [Diagnostics.Process]::GetCurrentProcess().Id')
. ([ScriptBlock]::Create($setup))
$script:edgeConnection = $null

Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class SpeechSmokeMci {
    [DllImport("winmm.dll", CharSet = CharSet.Unicode)]
    public static extern uint mciSendString(string command, StringBuilder result, int size, IntPtr callback);
}
'@

function Invoke-Mci([string]$command) {
    $result = [Text.StringBuilder]::new(256)
    $errorCode = [SpeechSmokeMci]::mciSendString($command, $result, 256, [IntPtr]::Zero)
    if ($errorCode) { throw "MCI error $errorCode for $command" }
    return $result.ToString()
}

try {
    # Only fixed test text is submitted. Playback is muted before starting.
    $sample = 'This is a speech segment. The next segment is prepared during playback. '
    $rates = @('-25%', '+0%', '+25%', '+50%', '+100%')
    $labels = @('0.75x', '1x', '1.25x', '1.5x', '2x')
    $connection = $null
    $previousDuration = 0
    for ($index = 0; $index -lt $rates.Count; $index++) {
        $audioPath = Join-Path $OutputDirectory ("smoke_$index.mp3")
        $errorPath = Join-Path $OutputDirectory ("smoke_$index.error")
        $donePath = Join-Path $OutputDirectory ("smoke_$index.done")
        Invoke-EdgeSpeechRequest ($sample * 2) 'en-US-JennyNeural' $audioPath $errorPath $donePath $rates[$index]
        if (Test-Path -LiteralPath $errorPath) { throw ([IO.File]::ReadAllText($errorPath)) }
        if (-not (Test-Path -LiteralPath $donePath) -or (Get-Item -LiteralPath $audioPath).Length -eq 0) {
            throw 'Speech worker did not finish with nonempty audio.'
        }
        $cues = [IO.File]::ReadAllLines($donePath)
        if ($cues.Count -lt 2 -or $cues[0] -notmatch '^\d+ 0 4$' -or $cues[1] -notmatch '^\d+ 5 2$') {
            throw "Missing word timings for 'This is' at $rate."
        }
        if ($index -eq 0) { $connection = $script:edgeConnection }
        elseif (-not [Object]::ReferenceEquals($connection, $script:edgeConnection)) {
            throw 'Speech connection was not reused for the next segment.'
        }
        $null = Invoke-Mci ('open "' + $audioPath + '" type mpegvideo alias YiDuSpeechSmoke')
        try {
            $null = Invoke-Mci 'set YiDuSpeechSmoke time format milliseconds'
            $duration = [int](Invoke-Mci 'status YiDuSpeechSmoke length')
            if ($duration -le 0 -or ($previousDuration -gt 0 -and $duration -ge $previousDuration)) {
                throw 'Increasing the speech speed did not shorten the audio.'
            }
            $previousDuration = $duration
            $null = Invoke-Mci 'setaudio YiDuSpeechSmoke volume to 0'
            $null = Invoke-Mci 'play YiDuSpeechSmoke'
            if ((Invoke-Mci 'status YiDuSpeechSmoke mode') -ne 'playing') { throw 'Audio did not start playing.' }
            if ($index -eq 0) {
                Start-Sleep -Milliseconds 150
                $null = Invoke-Mci 'pause YiDuSpeechSmoke'
                if ((Invoke-Mci 'status YiDuSpeechSmoke mode') -ne 'paused') { throw 'Audio did not pause.' }
                $pausedPosition = [int](Invoke-Mci 'status YiDuSpeechSmoke position')
                Start-Sleep -Milliseconds 200
                $heldPosition = [int](Invoke-Mci 'status YiDuSpeechSmoke position')
                if ($pausedPosition -le 0 -or [Math]::Abs($heldPosition - $pausedPosition) -gt 30) {
                    throw 'Paused playback position was not preserved.'
                }
                $null = Invoke-Mci 'resume YiDuSpeechSmoke'
                if ((Invoke-Mci 'status YiDuSpeechSmoke mode') -ne 'playing') { throw 'Audio did not resume.' }
                Start-Sleep -Milliseconds 150
                $resumedPosition = [int](Invoke-Mci 'status YiDuSpeechSmoke position')
                if ($resumedPosition -le $heldPosition) { throw 'Resume did not continue from the paused position.' }
                Write-Output 'PASS: real MCI pause/resume preserves playback position'
            }
            Write-Output ("PASS: live speech {0}, {1} ms, {2} bytes, MCI playback" -f $labels[$index], $duration, (Get-Item -LiteralPath $audioPath).Length)
        }
        finally { $null = Invoke-Mci 'close YiDuSpeechSmoke' }
    }
    $sample = ConvertFrom-Json '"\u4f60\u597d\u4e16\u754c\u3002\n\u518d\u8bfb\u4e00\u6b21\u3002"'
    Invoke-EdgeSpeechRequest $sample 'zh-CN-XiaoyiNeural' $audioPath $errorPath $donePath
    if (Test-Path -LiteralPath $errorPath) { throw ([IO.File]::ReadAllText($errorPath)) }
    $spoken = foreach ($cue in [IO.File]::ReadAllLines($donePath)) {
        if ($cue -notmatch '^(\d+) (\d+) (\d+)$') { throw 'Invalid Chinese word timing' }
        $sample.Substring([int]$Matches[2], [int]$Matches[3])
    }
    if ((($spoken -join '') -replace '[\s\p{P}]') -ne ($sample -replace '[\s\p{P}]')) {
        throw 'Chinese word timings did not cover both lines'
    }
    Write-Output 'PASS: live Chinese word timings across lines'
}
finally {
    Close-EdgeSpeechConnection
    $parentProcess.Dispose()
}
