# Roblox kod örnekleri

Geliştirdiğim Roblox oyunlarından seçtiğim kod parçaları. Oyunların tamamı gizli, burada yalnızca nasıl çalıştığını göstermek istediğim bölümler var.

*Selected Luau code from my Roblox games. The full projects are private.*

## Yıkılabilir çevre (AnimeRift)

AnimeRift, geliştirme aşamasında olan bir arena dövüş oyunu. Sert bir darbeyle savrulan karakter, çarptığı sokak eşyasını kırıyor. Eşya 25 saniye sonra yerine geliyor.

| Dosya | Nerede çalışır | Ne yapar |
| --- | --- | --- |
| [Destruct.luau](yikilabilir-cevre/Destruct.luau) | Sunucu | Neyin kırılacağına karar verir, eşyayı gizler ve geri getirir |
| [KirilmaEfekti.client.luau](yikilabilir-cevre/KirilmaEfekti.client.luau) | Oyuncunun cihazı | Parçaları, tozu ve sesi gösterir |

### Nasıl çalışıyor

1. Kırılabilen modellerin üstünde `Breakable` özelliği var. Kod eşyaları tek tek tanımak zorunda kalmıyor.
2. Sunucu, savrulan karakterin hızına bakıyor. Yeterince hızlıysa çevresindeki kırılabilir modelleri buluyor.
3. Model silinmiyor. Görünmez ve çarpışmasız yapılıyor, eski değerleri saklanıyor.
4. Sunucu tüm oyunculara `Break` olayını gönderiyor. Parçaları her oyuncunun kendi cihazı oluşturuyor.
5. Süre dolunca eşya geri geliyor. Yerinde biri duruyorsa 3 saniye sonra tekrar deneniyor, böylece kimse eşyanın içinde sıkışmıyor.

### Neden böyle

- **Karar sunucuda:** Oyuncu "bunu kırdım" diyemiyor, bu da hileyi zorlaştırıyor.
- **Parçalar oyuncuda:** Uçuşan parçalar sunucuya yük bindirmiyor. Aynı anda en fazla 150 parça var.
- **Sınırlı kontrol:** Tarama her karede değil, saniyede en fazla 20 kez ve yalnızca savrulan karakterler için yapılıyor.

Bu dosyalar oyunun diğer modüllerine bağlı, tek başına çalışmaz.

## Yapay zekâ kullanımı

Bu oyunları yapay zekâ desteğiyle geliştiriyorum. Buradaki kod da bu şekilde yazıldı.

*These games are developed with AI assistance, including the code shown here.*

## Haklar

© 2026 Adnan Salih Zengi. Tüm hakları saklıdır. Kod incelemek içindir, izinsiz kullanılamaz.
