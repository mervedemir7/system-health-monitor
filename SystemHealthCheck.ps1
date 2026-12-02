<#
.SYNOPSIS
    Sistem sağlık kontrolü yapar ve rapor üretir (CPU, RAM, Disk, Servisler).

.DESCRIPTION
    Bu script bir Windows bilgisayarın temel sağlık metriklerini toplar:
    - CPU kullanım yüzdesi
    - RAM kullanım durumu
    - Disk alanı (her sürücü için)
    - Kritik servislerin çalışma durumu
    - Son 24 saatteki sistem hataları (Event Log)

    Sonuçları hem ekrana yazdırır hem de bir HTML rapor dosyası üretir.
    İsteğe bağlı olarak e-posta ile gönderebilir.

.PARAMETER SendEmail
    Raporu e-posta ile göndermek için bu switch'i kullanın.

.PARAMETER EmailTo
    Raporun gönderileceği e-posta adresi.

.EXAMPLE
    .\SystemHealthCheck.ps1
    Sadece ekrana ve HTML dosyasına rapor üretir.

.EXAMPLE
    .\SystemHealthCheck.ps1 -SendEmail -EmailTo "admin@sirket.com"
    Raporu üretir ve belirtilen adrese e-posta ile gönderir.

.NOTES
    Yazar: [Senin Adın]
    Amaç: IT Destek ekipleri için günlük/periyodik sistem kontrolü otomasyonu.
#>

param(
    [switch]$SendEmail,
    [string]$EmailTo = "",
    [string]$SmtpServer = "smtp.ofis.com",
    [int]$DiskWarningThreshold = 15  # Disk boş alanı bu yüzdenin altındaysa uyar
)

$ErrorActionPreference = "Stop"
$reportDate = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$computerName = $env:COMPUTERNAME

Write-Host "`n=== Sistem Sağlık Kontrolü Başlatılıyor ===" -ForegroundColor Cyan
Write-Host "Bilgisayar: $computerName"
Write-Host "Tarih: $reportDate`n"

# ---------------------------------------------------
# 1. CPU Kullanımı
# ---------------------------------------------------
Write-Host "[1/5] CPU kullanımı ölçülüyor..." -ForegroundColor Yellow
$cpuUsage = (Get-Counter '\Processor(_Total)\% Processor Time' -SampleInterval 1 -MaxSamples 2).CounterSamples[-1].CookedValue
$cpuUsage = [math]::Round($cpuUsage, 2)
$cpuStatus = if ($cpuUsage -gt 85) { "KRİTİK" } elseif ($cpuUsage -gt 60) { "UYARI" } else { "NORMAL" }

# ---------------------------------------------------
# 2. RAM Kullanımı
# ---------------------------------------------------
Write-Host "[2/5] Bellek kullanımı kontrol ediliyor..." -ForegroundColor Yellow
$os = Get-CimInstance Win32_OperatingSystem
$totalRAM = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
$freeRAM = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
$usedRAM = [math]::Round($totalRAM - $freeRAM, 2)
$ramUsagePercent = [math]::Round(($usedRAM / $totalRAM) * 100, 2)
$ramStatus = if ($ramUsagePercent -gt 90) { "KRİTİK" } elseif ($ramUsagePercent -gt 75) { "UYARI" } else { "NORMAL" }

# ---------------------------------------------------
# 3. Disk Alanı
# ---------------------------------------------------
Write-Host "[3/5] Disk alanları kontrol ediliyor..." -ForegroundColor Yellow
$disks = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3" | ForEach-Object {
    $freePercent = [math]::Round(($_.FreeSpace / $_.Size) * 100, 2)
    [PSCustomObject]@{
        Surucu      = $_.DeviceID
        ToplamGB    = [math]::Round($_.Size / 1GB, 2)
        BosGB       = [math]::Round($_.FreeSpace / 1GB, 2)
        BosYuzde    = $freePercent
        Durum       = if ($freePercent -lt $DiskWarningThreshold) { "KRİTİK" } else { "NORMAL" }
    }
}

# ---------------------------------------------------
# 4. Kritik Servisler
# ---------------------------------------------------
Write-Host "[4/5] Kritik servisler kontrol ediliyor..." -ForegroundColor Yellow
$criticalServices = @("Spooler", "WinRM", "Dnscache", "Dhcp", "EventLog")
$serviceStatus = foreach ($svc in $criticalServices) {
    $s = Get-Service -Name $svc -ErrorAction SilentlyContinue
    if ($s) {
        [PSCustomObject]@{
            Servis = $s.DisplayName
            Durum  = $s.Status
        }
    }
}

# ---------------------------------------------------
# 5. Son 24 Saatteki Sistem Hataları
# ---------------------------------------------------
Write-Host "[5/5] Event Log taranıyor (son 24 saat)..." -ForegroundColor Yellow
$since = (Get-Date).AddHours(-24)
$recentErrors = Get-WinEvent -FilterHashtable @{LogName='System'; Level=2; StartTime=$since} -MaxEvents 10 -ErrorAction SilentlyContinue |
    Select-Object TimeCreated, Id, Message

# ---------------------------------------------------
# ÖZET - Ekrana Yazdırma
# ---------------------------------------------------
Write-Host "`n=== ÖZET RAPOR ===" -ForegroundColor Cyan
Write-Host ("CPU Kullanımı   : {0}% [{1}]" -f $cpuUsage, $cpuStatus)
Write-Host ("RAM Kullanımı   : {0}% [{1}]" -f $ramUsagePercent, $ramStatus)
Write-Host "Disk Durumu     :"
$disks | Format-Table -AutoSize
Write-Host "Servis Durumu   :"
$serviceStatus | Format-Table -AutoSize
Write-Host ("Son 24s Hata Sayısı: {0}" -f $recentErrors.Count)

# ---------------------------------------------------
# HTML Rapor Üretme
# ---------------------------------------------------
$diskHtml = $disks | ConvertTo-Html -Fragment -PreContent "<h3>Disk Durumu</h3>"
$serviceHtml = $serviceStatus | ConvertTo-Html -Fragment -PreContent "<h3>Servis Durumu</h3>"
$errorHtml = if ($recentErrors) {
    $recentErrors | ConvertTo-Html -Fragment -PreContent "<h3>Son 24 Saatteki Sistem Hataları</h3>"
} else {
    "<h3>Son 24 Saatteki Sistem Hataları</h3><p>Hata bulunamadı ✅</p>"
}

$htmlReport = @"
<html>
<head>
<style>
body { font-family: Arial, sans-serif; margin: 20px; }
table { border-collapse: collapse; width: 100%; margin-bottom: 20px; }
th, td { border: 1px solid #ddd; padding: 8px; text-align: left; }
th { background-color: #2c3e50; color: white; }
.kritik { color: red; font-weight: bold; }
.normal { color: green; }
</style>
</head>
<body>
<h1>Sistem Sağlık Raporu - $computerName</h1>
<p>Rapor Tarihi: $reportDate</p>
<h3>Genel Durum</h3>
<p>CPU Kullanımı: <b>$cpuUsage%</b> [$cpuStatus]</p>
<p>RAM Kullanımı: <b>$ramUsagePercent%</b> [$ramStatus] ($usedRAM GB / $totalRAM GB)</p>
$diskHtml
$serviceHtml
$errorHtml
</body>
</html>
"@

$reportPath = ".\SaglikRaporu_$(Get-Date -Format 'yyyyMMdd_HHmmss').html"
$htmlReport | Out-File -FilePath $reportPath -Encoding UTF8
Write-Host "`nHTML rapor oluşturuldu: $reportPath" -ForegroundColor Green

# ---------------------------------------------------
# E-posta Gönderimi (İsteğe Bağlı)
# ---------------------------------------------------
if ($SendEmail -and $EmailTo) {
    try {
        Send-MailMessage -To $EmailTo -From "healthcheck@ofis.com" `
            -Subject "Sistem Sağlık Raporu - $computerName - $reportDate" `
            -Body $htmlReport -BodyAsHtml `
            -SmtpServer $SmtpServer
        Write-Host "Rapor e-posta ile gönderildi: $EmailTo" -ForegroundColor Green
    }
    catch {
        Write-Host "E-posta gönderilemedi: $_" -ForegroundColor Red
    }
}

Write-Host "`n=== Kontrol Tamamlandı ===" -ForegroundColor Cyan
