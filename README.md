# Deadly Wars — Cyber Relic Edition

**RPG kad fantasi · Cyberpunk + Klasik · Single-player offline**

Terokai runtuhan purba yang diterangi neon, kumpul relik dan bina dua deck untuk serangan dan pertahanan. Pilih kad daripada faksi Earth, Heaven atau Hell mengikut kos MP dan kelebihan faksi, kemudian uji formasi kau menentang boss Quest dan pencabar Arena.

## Ciri permainan

- **42 kad berilustrasi**, termasuk bentuk evolusi dan kad material. Kad baharu yang ditemui direkodkan dalam Arkib.
- **12 stage Quest** untuk mengumpul EXP, Gil dan relik. Duel Arena menggunakan BP dan memaparkan keputusan serta kemahiran yang tercetus.
- **Kemajuan Quest berurutan**: stage seterusnya terbuka selepas stage sebelumnya selesai. Run yang belum selesai boleh ditutup; ganjaran run ulangan ialah 50%.
- **Deck ATK dan DEF** dengan sehingga lima kad setiap satu. Susun sendiri atau guna Auto Deck.
- **Card Lab** menunjukkan perubahan stat dan kos sebelum kau Enhance atau Evolve kad. Summon menggunakan Friendship Points, Gil atau tiket; Rare Summon menyokong cabutan 1x dan 5x menggunakan tiket. Kad yang diperoleh boleh dituntut dalam Gift Box.
- **Save tempatan dengan sandaran**, supaya data save terdahulu boleh dipulihkan jika save utama rosak.
- **Tiga trek muzik instrumental** bertukar mengikut ruang permainan, daripada pintu kota ke Arena dan bengkel relik.

## Screenshot

Screenshot menggambarkan UI build biasa tanpa butang ujian/debug. Klik gambar untuk buka saiz penuh.

| Skrin Pembukaan | Quest — run ulangan |
| :---: | :---: |
| [![Pintu kota klasik dengan pencahayaan neon](screenshots/01-skrin-pembukaan.png)](screenshots/01-skrin-pembukaan.png) | [![Panel Quest menunjukkan progres run ulangan, ganjaran 50% dan butang Tutup Adventure](screenshots/02-quest.png)](screenshots/02-quest.png) |

| Arena | Formasi Deck |
| :---: | :---: |
| [![Keputusan duel Arena dan barisan kad kedua-dua pihak](screenshots/03-arena.png)](screenshots/03-arena.png) | [![Formasi ATK dan DEF bersama kos MP](screenshots/04-formasi-deck.png)](screenshots/04-formasi-deck.png) |

| Card Lab | Summon |
| :---: | :---: |
| [![Pratonton evolusi Pyro Swordsman Arth di Card Lab](screenshots/05-card-lab.png)](screenshots/05-card-lab.png) | [![Rare Summon dengan pilihan tiket 1x dan tiket 5x](screenshots/06-summon.png)](screenshots/06-summon.png) |

## Cara main

Ekstrak projek Deadly Wars, import `project.godot` dalam **Godot 4.7** dan tekan **F5**. Buka tab **Quest** dan pilih **Teruskan** untuk memulakan pengembaraan.

## Simulasi imbangan Quest

`tools/balance_sim.gd` menjalankan pertempuran Quest secara automatik (berbenih, tanpa UI) untuk menyemak keluk kesukaran setiap stage. Ia hanya mencetak laporan — tiada data permainan diubah.

```bash
godot --headless --path . res://tools/balance_sim.tscn -- --runs=1000
```

Guna laluan penuh jika Godot tiada dalam `PATH`, contohnya `"C:\Godot\Godot_v4.7.2-stable_win64.exe" --headless --path . res://tools/balance_sim.tscn -- --runs=1000`.

| Argumen | Fungsi |
| --- | --- |
| `--runs=N` | Bilangan larian bagi setiap senario (lalai 1000). Lebih banyak larian, lebih stabil win rate. |
| `--quests=q_1_1,q_4_3` | Hadkan simulasi kepada stage yang disenaraikan sahaja, untuk kalibrasi pantas. |
| `--verbose` | Cetak setiap kad dalam kolam (ATK, kos MP, faksi) bagi menerangkan sebab sesuatu deck dipilih. |
| `--faction-blind` | Matikan pengejaran kelebihan faksi semasa memilih deck; mewakili had bawah pemain yang mengabaikan faksi. |
| `--mp-level=N` | Ganti MP bebas yang diberi setiap level up (lalai 6) untuk kajian ekonomi MP, tanpa mengubah kod permainan. |
| `--mp-clear=N` | Ganti bonus MP clear pertama setiap stage (lalai 2) untuk kajian ekonomi MP yang sama. |
| `--boss-def=<stage>:<nilai>` | Ganti DEF bos bagi stage tertentu tanpa mengubah kod, cth. `--boss-def=q_1_3:85000`. |
| `--enemy-def=<stage>:<nilai>` | Ganti DEF musuh biasa bagi stage tertentu, cth. `--enemy-def=q_4_2:44000`. |
| `--check` | Gerbang regresi: bandingkan 24 win rate TIPIKAL (12 stage × biasa/boss) dengan baseline terbina, dan semak jalur SUBOPT 50–95% serta jalur Arena (serang 50–95%, bertahan 25–95%). |
| `--print-baseline` | Cetak blok `TIPIKAL_BASELINE` siap tampal daripada larian semasa, untuk mengemas kini baseline selepas retune DEF. |
| `--defense` | Laporan tambahan pertempuran pertahanan (deck DEF lawan serangan musuh). Laporan sahaja — belum digerbang oleh `--check`. |
| `--def-share=<0-1>` | Bahagian MP bebas yang diberi kepada deck DEF dalam laporan `--defense` (lalai 0.4, iaitu baki selepas bahagian ATK; 1.0 = pemain khusus pertahanan). |
| `--arena` | Laporan duel Arena lwn semua rival dalam `RivalDatabase`, untuk laluan menyerang dan bertahan. Bila digabung dengan `--check`, jalurnya digerbang. |
| `tools/run_balance.sh` (tiada argumen) | Pembalut selamat: jalankan `--check` pada 1000 larian dengan `user://` terasing; argumen lain dihantar terus ke harness. |

Override DEF boleh diberi berbilang sekali gus dengan memisahkan pasangan menggunakan koma, cth. `--boss-def=q_1_2:7600,q_2_1:15000`.

`--check` mencetak `LULUS` atau `SISIH` bagi setiap angka baseline, bertoleransi ±0.5 mata peratus. Kesemua 24 angka mesti dijalankan: `--check` yang digabung dengan `--quests` sehingga melangkau stage akan gagal walaupun angka yang diuji sepadan. Selain itu setiap angka mesti berada dalam jalur kesukaran: kad biasa 80–90% dan bos 55–75% untuk deck TIPIKAL, serta 50–95% untuk deck SUBOPT (pemain yang membaca faksi tanpa pengoptimum penuh), jadi penyelarasan DEF yang melampaui jalur tetap gagal walaupun baseline dijana semula. Angka yang berada dalam 2 mata peratus dari tepi jalur ditandakan `HAMPIR` sebagai amaran sahaja (tidak menggagalkan gate), kerana retune kecil boleh menolaknya keluar jalur. Gerbang turut menuntut progression mampu dibiayai: laporan keperluan MP mesti tiada jurang positif, jika tidak `--check` gagal walaupun semua win rate sepadan. Dua belas angka Arena (enam rival × serang/bertahan) turut disemak terhadap jalur serang 50–95% dan jalur bertahan 25–95%, jadi retune `enemy_atk`/`enemy_def` dalam `RivalDatabase` yang menolak duel keluar jalur akan menggagalkan `--check`. Sebarang sisihan, angka yang tertinggal atau angka di luar jalur menamatkan proses dengan exit code 1 (dan 0 hanya jika kesemua 24 angka lulus dan berada dalam jalur), jadi ia boleh dijadikan gerbang sebelum commit. Jalankan dengan `--runs=1000` (lalai) kerana baseline dikalibrasi pada jumlah larian itu dengan seed tetap. Gerbang `--check` yang sama juga dijalankan dalam CI pada setiap push ke `main` dan setiap pull request (`.github/workflows/balance-check.yml`).
Selepas retune, `--print-baseline` mencetak blok `TIPIKAL_BASELINE` siap tampal daripada larian itu, supaya angka tidak perlu disalin dengan tangan.


Untuk larian setempat yang selamat, `tools/run_balance.sh` membalut arahan di atas: ia menghala `user://` ke direktori sementara dan memadamnya selepas larian, jadi save pemain tidak pernah disentuh. Tanpa argumen ia menjalankan `--check`; argumen lain dihantar terus, cth. `tools/run_balance.sh --runs=200 --quests=q_1_1`. Tetapkan `GODOT=/laluan/ke/godot` jika Godot tiada dalam `PATH`.

## Nota penamaan

Nama produk rasmi ialah **Deadly Wars — Cyber Relic Edition**, sepadan dengan `config/name` dalam `project.godot`, tajuk skrin pembukaan dan nama fail eksport Windows.

Nama "Deity Wars" hanya kekal pada nama teknikal warisan yang tidak mengubah paparan produk:

- folder projek `deity_wars_godot4` (nama folder kerja asal),
- fail save `deity_wars_save_cyber_v3.json` (menukarnya akan memutuskan save pemain sedia ada),
- fail icon `deity-wars-icon-*.png` (dirujuk melalui UID dalam preset eksport Web).
