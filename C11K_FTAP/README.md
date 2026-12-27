# C11K_FTAP v2.0.0

**Yapımcı: deniz**

Fling Things and People (PlaceId: `6961824067`) için tek dosyalık, harici kütüphane gerektirmeyen Luau istemci arayüzü.

## Kurulum

### Loadstring ile

Dosyayı GitHub deposunun kök dizinine (`C11K_FTAP.lua`) koyup herkese açık bir depo kullan:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/OfficalC11K/c11k-ftapp/refs/heads/main/C11K_FTAP/C11K_FTAP.lua"))()
```

- Depo **public** olmalı.
- Dal adı `main` değilse (`master` gibi) URL'deki `main` kısmını ona göre değiştir.
- En sağlam yöntem: GitHub'da dosyayı açıp **Raw** bağlantısını kopyalamak.

### Yerel dosya ile

1. Oyunu aç.
2. Executor üzerinden `C11K_FTAP.lua` dosyasını çalıştır.
3. Menü varsayılan olarak `RightShift` tuşuyla açılıp kapanır. Pencere sürüklenebilir, küçültülebilir ve kapatılabilir.

## Özellik Özeti

- 222 kayıtlı kontrol: 154 toggle, 46 slider, 21 dropdown, 1 metin girişi ve 52 eylem butonu.
- 9 sekme: Main, Target, Anti, Misc, Telekinesis, Visuals, Clicker, Config, Settings.
- Canlı özellik arama, profil kaydetme/yükleme/silme, bildirimler, aktivite günlüğü ve FPS/ping göstergesi.

### Target

- Bring, Kick, Ragdoll, Void, Teleport, Freeze/Unfreeze, Fling, Spin, Sky Lock, Loop ve toplu eylemler.
- Aimbot, Triggerbot, Silent Aim, FOV çemberi, Super Strength Grab ve grab fizik modları.
- Auralar: Ragdoll, Fling, Bring, Spin, Void, Kick, Teleport, Freeze, Grab, Sit, Telekinesis ve Death.
- Blobman: Auto Sit, Blob Kick, Hard Kick, Bring, Lock, Fly, Kick All ve Blobman yok etme.
- Pallet Ragdoll, Banana Ragdoll, Snowball Ragdoll, Hole Target, Grab Kill, rakip Gucci temizliği.

### Anti

- Anti-Grab (Combined), Anti-Grab modları, Gucci toy modu ve Anti-Grab TP.
- Anti-Kick Item, Shuriken, Pencil, EndGrabEarly engelleme, Auto-Enable ve Anti-AntiKick.
- Anti-Void, Anti-Burn, Anti-Explosion, Anti-Explosion Visual, Anti-Paint, Anti-Sticky, Anti-Poison, Anti-Snowball, Anti-Banana, Anti-Ragdoll ve Anti-Ragdoll (On Blob).
- Anti-Loop TP, Anti-Loop Kill, Pos Lock, Anti-Freeze, Anti-Sit, Anti-Blobman, Anti-Ownership, Anti-Lag, Auto Anti-Lag (FPS + paket yoğunluğu), Anti-Input Lag, Anti-Input (Banjo), Remove Anti-Input, Remove Anti-Kick ve Auto Break PCLD.
- Auto Attacker, Fight Back ve seçilebilir karşılık modları (Ragdoll, Fling, Void, Kick, Bring, Freeze, Repulsion, Sky Launch, Death, Grab Line, Combined).
- Auto Reset ve Auto Leave.

### Misc

- Hareket: Walk Speed, Jump Power, Infinite Jump, Noclip, Fly, Gravity, Click TP, Spinbot, Spider, Water Walk, Platform TP, Position Desync, Invisibility, Speed Tractor, Tractor Nitro, Fake Death, FPS Cap.
- Işınlanma: konum seçerek ışınlanma, döngüsel ışınlanma, hedef izleme, Bring Train, düşük oyunculu sunucuya geçiş ve otomatik server hop.
- Plot ve gamepass: plot kırma, plot sahiplenme, Faster Escape, Multi-Color Line, Free Farther Reach, Barrier Noclip.
- Sunucu ve toplu işlemler: Rejoin, Server Hop, Packet Lag, Line Lag, Bring All, Kick All, Destroy Server, Coin Farm.
- Eğlence: Push Local Player, Spam Dance, Spam Pew.

### Telekinesis

- 8 şekil, yarıçap, yükseklik, ağaç yüksekliği, hız, dönüş X/Y/Z, Look At Me, Crazy Radius ve maksimum nesne sayısı.
- Freeze nesneleri: yakın nesne, tutulan nesne, ana parça, otomatik kurtarma, döndürme, blobman dondurma ve nesne kontrolü.

### Visuals

- Player ESP, isimler, PCLD ESP, ESP renk teması, Rainbow ESP/PCLD, Sticky ESP, Blackhole ESP.
- FOV, üçüncü şahıs, Fullbright, özel nişangâh, saat değiştirici, Player Trail, China Hat, Forcefield Skin.
- FPS Booster, Night Mode, hava durumu (kar, yağmur, yapraklar, sihirli toz), skybox paketleri, shader filtreleri, hedefe çizgi ve LSD ekran efekti.

### Clicker

- Figure Grab, uzuv seçimi, konum ve dönüş kaydırıcıları, yumuşatma, kameraya sabitleme, hedefe dönme, dik tutma, döndürme, süzülme.
- 8 hazır poz, dondurma, sıfırlama, serbest bırakma ve bırakınca fırlatma.

### Config ve Settings

- Profil oluşturma, kaydetme, yükleme, yenileme ve silme.
- Arayüz ölçeği ve bildirim ayarları.

## Depo Düzeni

- `C11K_FTAP.lua`: Çalıştırılacak tek dosyalık sürüm. Loadstring için bu dosyanın kök dizinde olması yeterlidir.
- `README.md`: Bu açıklama.
- `source/`: Tek dosyayı oluşturan numaralı Luau parçaları (`00_core.lua`, `01_ui.lua` ve devamı). Geliştirme içindir; loadstring ile çalıştırmak için kök dizindeki `C11K_FTAP.lua` kullanılır.

## Notlar

- Luau dosyasında yorum satırı bulunmaz.
- Ayarlar `C11K_FTAP/configs` klasöründe saklanır.
- Webhook, harici kod yükleme veya kullanıcı verisi toplama yoktur. Sunucu atlama özelliği isteğe bağlı olarak Roblox sunucu listesi API'sini kullanır. Skybox ve görsel özellikler yalnızca Roblox asset kimliklerini kullanır.
- Kullanım riski kullanıcıya aittir.
