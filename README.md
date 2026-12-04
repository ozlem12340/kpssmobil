# KPSS Takip – Kişisel KPSS Çalışma ve İlerleme Takip Uygulaması

KPSS Takip, kullanıcıların KPSS hazırlık sürecindeki derslerini, konu ilerlemelerini ve çalışma sürelerini kolayca takip edebilmeleri için Flutter kullanılarak geliştirilmiş bir mobil uygulamadır.

Sade ve modern arayüzü sayesinde kullanıcıların çalışma planlarını düzenlemelerine, tamamladıkları konuları işaretlemelerine ve sınava hazırlık süreçlerini takip etmelerine yardımcı olur.

## Özellikler

### Ders Yönetimi

- KPSS derslerinin listelenmesi
- Derslere ait konuların görüntülenmesi
- Derslerin açılıp kapatılabilen listeler halinde gösterilmesi
- Her dersin konu ilerlemesinin ayrı ayrı takip edilmesi

Desteklenen dersler:

- Türkçe
- Matematik
- Geometri
- Tarih
- Coğrafya
- Vatandaşlık
- Güncel Bilgiler

### Konu Takibi

- Tamamlanan konuları işaretleme
- Konu tamamlama durumunu takip etme
- Tamamlanan ve tamamlanmayan konuları görüntüleme
- Konu durumlarının uygulama kapatıldığında da korunması

### İlerleme Takibi

- Toplam konu sayısını görüntüleme
- Tamamlanan konu sayısını hesaplama
- Genel ilerleme yüzdesini gösterme
- Her ders için ayrı ilerleme oranı görüntüleme
- İlerleme çubuklarıyla çalışma durumunu takip etme

### Çalışma Kronometresi

- Genel çalışma süresini ölçme
- Kronometreyi başlatma ve duraklatma
- Çalışma süresini sıfırlama
- Geçen süreyi saat, dakika ve saniye olarak görüntüleme
- Kronometre verilerini cihazda saklama
- Uygulama yeniden açıldığında kayıtlı çalışma süresini koruma

### Ana Ekran ve Genel Özet

- Derslerin ana ekranda listelenmesi
- Genel konu ilerlemesinin görüntülenmesi
- Ders bazlı çalışma durumunun takip edilmesi
- Çalışma kronometresine ana ekrandan erişim
- Tamamlanan konuların genel ilerlemeye yansıtılması

## Tasarım

KPSS Takip, sade ve modern bir kullanıcı arayüzü anlayışıyla geliştirilmiştir.

- Koyu tema tasarımı
- Material Design 3 bileşenleri
- Kart tabanlı ders görünümü
- İlerleme çubukları
- Genişletilebilir ders listeleri
- Kullanımı kolay konu işaretleme alanları
- Çalışma süresini gösteren dijital kronometre

## Kullanılan Teknolojiler

| Teknoloji | Kullanım Amacı |
|---|---|
| Dart | Programlama dili |
| Flutter | Mobil uygulama geliştirme |
| Material Design 3 | Kullanıcı arayüzü bileşenleri |
| SharedPreferences | Yerel veri saklama |
| JSON | Veri serileştirme ve ayrıştırma |
| Android Studio | Geliştirme ortamı |

## Teknik Yapı

Uygulama Flutter'ın StatefulWidget yapısı kullanılarak geliştirilmiştir.

- **UI Layer:** Flutter Material Design bileşenleri
- **State Management:** StatefulWidget ve setState
- **Local Storage:** SharedPreferences
- **Data Management:** Ders ve konu listelerinin yönetimi
- **Progress Tracking:** Konu tamamlama ve ilerleme hesaplamaları
- **Timer Management:** Dart Timer ve DateTime kullanılarak çalışma süresinin ölçülmesi

Kullanıcı tarafından tamamlanan konular ve kronometre bilgileri SharedPreferences aracılığıyla cihaz üzerinde saklanır. Uygulama yeniden başlatıldığında kayıtlı ilerleme ve çalışma süresi tekrar yüklenir.

## Veri Saklama

KPSS Takip, kullanıcı verilerini cihaz üzerinde saklamak için SharedPreferences kullanır.

Saklanan veriler:

- Tamamlanan konu bilgileri
- Derslerin konu ilerleme durumları
- Toplam çalışma süresi
- Kronometrenin çalışma durumu
- Kronometrenin son başlatılma zamanı

Veriler yerel olarak saklanır. Böylece kullanıcı uygulamayı kapatıp tekrar açtığında önceki çalışma ilerlemesini koruyabilir.

## Projenin Amacı

Bu uygulamanın amacı, KPSS'ye hazırlanan kullanıcıların ders ve konu takibini tek bir platform üzerinden gerçekleştirmelerini sağlamaktır. Kullanıcılar tamamladıkları konuları işaretleyebilir, genel ilerlemelerini görüntüleyebilir ve çalışma sürelerini kronometre yardımıyla takip edebilir.
