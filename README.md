# 🖥️ System Health Monitor (PowerShell)

Windows sistemler için otomatik sağlık kontrolü ve raporlama scripti. IT destek ekiplerinin günlük/periyodik olarak sunucu veya istemci bilgisayarların durumunu hızlıca kontrol etmesi için geliştirildi.

## 📋 Özellikler

- **CPU kullanımı** ölçümü ve eşik bazlı durum tespiti (Normal / Uyarı / Kritik)
- **RAM kullanımı** analizi (toplam / kullanılan / boş)
- **Disk alanı** kontrolü — her sürücü için ayrı ayrı, kritik eşik altına düşenleri işaretler
- **Kritik servislerin** çalışma durumu (Spooler, WinRM, DNS Cache, DHCP, Event Log)
- **Event Log taraması** — son 24 saatteki sistem hatalarını listeler
- **HTML rapor** otomatik üretimi (renkli, okunabilir format)
- İsteğe bağlı **e-posta ile gönderim**

## 🚀 Kullanım

### Temel kullanım (sadece rapor üret)
```powershell
.\SystemHealthCheck.ps1
```

### E-posta ile gönderme
```powershell
.\SystemHealthCheck.ps1 -SendEmail -EmailTo "admin@sirket.com" -SmtpServer "smtp.sirket.com"
```

### Disk uyarı eşiğini özelleştirme (varsayılan %15)
```powershell
.\SystemHealthCheck.ps1 -DiskWarningThreshold 20
```

## 🛠️ Gereksinimler

- Windows PowerShell 5.1+ veya PowerShell 7+
- Script çalıştırma izni (gerekirse: `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser`)
- E-posta gönderimi için geçerli bir SMTP sunucusu

## 📂 Çıktı Örneği

Script çalıştığında hem konsola özet basar hem de proje klasörüne şu formatta bir HTML dosyası üretir:

```
SaglikRaporu_20261202_143000.html
```

Bu dosya tarayıcıda açılabilir ve tablo formatında CPU, RAM, disk ve servis durumlarını gösterir.

## 💡 Gerçek Dünya Kullanım Senaryosu

Bu script, **Görev Zamanlayıcı (Task Scheduler)** ile her sabah otomatik çalışacak şekilde ayarlanıp, IT destek ekibine günlük sistem durumu raporu gönderecek şekilde kullanılabilir. Böylece sorunlar kullanıcı şikayet etmeden önce fark edilebilir (proaktif destek).

## 🔧 Geliştirme Fikirleri (Yapılacaklar)

- [ ] Birden fazla bilgisayarı uzaktan tarama desteği (`-ComputerName` parametresi, `Invoke-Command` ile)
- [ ] Sonuçları bir CSV/veritabanına kaydedip zaman içindeki trendi grafikle gösterme
- [ ] Slack/Teams webhook entegrasyonu ile anlık bildirim
- [ ] Windows Update durumu kontrolü ekleme

## 👤 Yazar

[Adın Soyadın] — YBS Mezunu, IT Destek pozisyonuna başvuru sürecinde geliştirildi.

## 📄 Lisans

MIT License — özgürce kullanabilir, değiştirebilirsiniz.
