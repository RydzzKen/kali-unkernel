# kali-unkernel

Kali Linux (kali-rolling, arm64) yang berjalan di terminal lewat [unkernel](https://github.com/pithings/unkernel).

Proyek tidak resmi. Tidak berafiliasi dengan OffSec atau Kali Linux.

## Pakai

Butuh Node (disarankan 24 atau lebih baru), npm, curl.

    curl -fLO https://raw.githubusercontent.com/RydzzKen/kali-unkernel/main/kali-uk
    sh kali-uk

User: `kali`, sudo tanpa password. Keluar dengan `poweroff`.
Default mode live (tidak disimpan). Untuk menyimpan: `sh kali-uk --data kali.img`

## Isi

zsh, nmap, sqlmap, ffuf, curl, wget, whois, dnsutils, netcat, git.

## Batasan

CPU diemulasi (lambat), jaringan terbatas. Untuk nmap gunakan `nmap -sT -Pn`.
Gunakan hanya pada target milik sendiri atau yang sudah memberi izin.

## Build sendiri

    sudo bash build-kali.sh [--user NAMA] [--host NAMA]

## Source dan lisensi

- Image dibangun dari unkernel commit [0f20c07](https://github.com/pithings/unkernel/tree/0f20c0710b13033d052ebf693d8bf69aa5c400b8).
- Dijalankan dengan paket npm `unkernel@0.3.0-261211-8c60aa6`.
- Skrip di repo ini: GPL-2.0. Paket di dalam image mengikuti lisensinya masing-masing (lihat `/usr/share/doc/*/copyright`).
