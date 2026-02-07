# 1. 強制設定輸出編碼為 UTF-8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

try {
    # ================= 配置設定 =================
    $monitorList = @(
        @{ RestartInterval = 3600; Name = "ServiceABC"; Path = "D:\APP\ServiceABC.exe" },
        @{ RestartInterval = 0;    Name = "ServiceDEF"; Path = "D:\APP\ServiceDEF.exe" }
    )
    $checkInterval = 10
    $logFile = "$PSScriptRoot\監控日誌.txt"
    # ============================================

    while ($true) {
        Clear-Host
        Write-Host "===============================================" -ForegroundColor Cyan
        Write-Host "      多程式自動監控儀表板 (即時更新模式)" -ForegroundColor Cyan
        Write-Host "===============================================" -ForegroundColor Cyan
        Write-Host " 檢查頻率：每 $checkInterval 秒更新一次"
        Write-Host " 日誌路徑：$logFile"
        Write-Host " 最後更新：$(Get-Date -Format 'yyyy/MM/dd HH:mm:ss')"
        Write-Host "-----------------------------------------------`n"

        # 表格標頭
        Write-Host " 狀態    " -NoNewline
        Write-Host "進程名稱          " -NoNewline
        Write-Host "PID       " -NoNewline
        Write-Host "最後動作"
        Write-Host " ----    --------          ---       -------"

        foreach ($item in $monitorList) {
            $pName = $item.Name
            $pPath = $item.Path
            $pRestartSec = if ($item.RestartInterval) { $item.RestartInterval } else { 0 }

            # 關鍵修正：確保只抓取一個進程物件
            $allProcs = Get-Process -Name $pName -ErrorAction SilentlyContinue
            $proc = $allProcs | Select-Object -First 1

            $currentTime = Get-Date -Format "yyyy/MM/dd HH:mm:ss"

            # 檢查個別的定時重啟設定
            if ($proc -and $pRestartSec -gt 0) {
                try {
                    $uptime = (Get-Date) - $proc.StartTime
                    if ($uptime.TotalSeconds -ge $pRestartSec) {
                        "[$currentTime] $pName 已運行 $($uptime.TotalSeconds) 秒，超過個別設定值 $pRestartSec 秒，執行定時重啟。" | Out-File $logFile -Append -Encoding utf8
                        Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
                        $proc = $null # 清空以觸發下方的啟動邏輯
                    }
                } catch {
                    "[$currentTime] 無法獲取 $pName 啟動時間，略過定時重啟檢查。" | Out-File $logFile -Append -Encoding utf8
                }
            }

            if ($proc) {
                # [正常] 狀態
                $pidStr = $proc.Id.ToString()
                Write-Host " [正常]  " -ForegroundColor Green -NoNewline
                Write-Host "$($pName.PadRight(18))" -NoNewline
                Write-Host "$($pidStr.PadRight(10))" -NoNewline
                Write-Host "運行中"
            } else {
                # [重啟] 狀態
                Write-Host " [重啟]  " -ForegroundColor Red -NoNewline
                Write-Host "$($pName.PadRight(18))" -NoNewline
                Write-Host "----      " -NoNewline
                Write-Host "偵測停擺，已發送啟動指令" -ForegroundColor Yellow

                # 寫入日誌 (背景)
                "[$currentTime] 偵測到 $pName 已停止，嘗試重新啟動..." | Out-File $logFile -Append -Encoding utf8

                try {
                    if (Test-Path $pPath) {
                        # 繼承 .bat 的管理員權限直接啟動
                        Start-Process -FilePath $pPath -WindowStyle Normal
                        "[$currentTime] $pName 已成功重啟。" | Out-File $logFile -Append -Encoding utf8
                    } else {
                        "[$currentTime] 錯誤：找不到路徑 $pPath" | Out-File $logFile -Append -Encoding utf8
                    }
                } catch {
                    "[$currentTime] 無法啟動 $pName - $($PSItem.Exception.Message)" | Out-File $logFile -Append -Encoding utf8
                }
            }
        }

        Write-Host "`n-----------------------------------------------"
        Write-Host "下次檢查倒數中... (Ctrl+C 停止監控)"
        Start-Sleep -Seconds $checkInterval
    }
}
finally {
    Write-Host "`n監控終止。按 Enter 退出。"
    Read-Host
}