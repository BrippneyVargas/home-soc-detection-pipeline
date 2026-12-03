param(
    [Parameter(Mandatory)] [string]$AdminPw
)

$LogFile = "C:\AtomicRedTeam\baseline-log.csv"
$Duration = New-TimeSpan -Hours 2
$EndTime = (Get-Date) + $Duration

function Log($activity, $status) {
    $ts = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    "$ts,$activity,$status" | Out-File -FilePath $LogFile -Append -Encoding UTF8
}

"timestamp,activity,status" | Out-File -FilePath $LogFile -Encoding UTF8

while ((Get-Date) -lt $EndTime) {

    try {
        $cmd = "Get-Process | Select-Object -First 5"
        $bytes = [System.Text.Encoding]::Unicode.GetBytes($cmd)
        $encoded = [Convert]::ToBase64String($bytes)
        powershell.exe -EncodedCommand $encoded | Out-Null
        Log "legit-encoded-powershell" "success"
    } catch {
        Log "legit-encoded-powershell" "FAILED: $_"
    }
    Start-Sleep -Seconds 30

    net use \\DC01\C$ /user:adm.carol $AdminPw 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Log "legit-admin-share-access" "success"
        net use \\DC01\C$ /delete 2>&1 | Out-Null
    } else {
        Log "legit-admin-share-access" "FAILED: exit code $LASTEXITCODE"
    }
    Start-Sleep -Seconds 30

    net use \\DC01\IPC$ /user:CORP\alice WrongPass123 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Log "mistyped-password-single" "unexpected-success"
        net use \\DC01\IPC$ /delete 2>&1 | Out-Null
    } else {
        Log "mistyped-password-single" "expected-fail: exit code $LASTEXITCODE"
    }
    Start-Sleep -Seconds 30

    schtasks /create /tn "BaselineTestTask" /tr "C:\Windows\System32\cmd.exe /c echo hi" /sc once /st 23:59 /f | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Log "legit-scheduled-task" "success"
        schtasks /delete /tn "BaselineTestTask" /f | Out-Null
    } else {
        Log "legit-scheduled-task" "FAILED: exit code $LASTEXITCODE"
    }
    Start-Sleep -Seconds 30

    $ports = 80,443,445,3389,53
    $okCount = 0
    foreach ($p in $ports) {
        $result = Test-NetConnection -ComputerName DC01 -Port $p -WarningAction SilentlyContinue
        if ($result.TcpTestSucceeded) { $okCount++ }
    }
    Log "authorized-port-check-5ports" "checked-$okCount-of-5-open"
    Start-Sleep -Seconds 30
}

Log "baseline-complete" "done"
