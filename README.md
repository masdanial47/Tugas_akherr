# Dans Komik

Aplikasi web marketplace toko komik berbasis Vue 3 + Vite yang terhubung ke backend Cloudflare Workers dan database Cloudflare D1. Pengguna dapat melakukan login, menelusuri katalog komik, menambahkan item ke keranjang, checkout data pengiriman, serta memberikan komentar dan rating untuk komik maupun website.

## Demo / Live App

- Aplikasi Web: `https://tugas-akherr.toko-komik-kalcer.workers.dev`
- Backend API: `https://dns-komik-api.toko-komik-kalcer.workers.dev`

## Fitur Utama

- **Autentikasi & Akun**: Login pengguna serta fitur ganti akun / logout.
- **Beranda & Hero Slider**: Banner komik unggulan dengan rotasi otomatis, sinopsis, dan aksi beli langsung.
- **Katalog & Filter**: Pencarian berdasarkan judul/genre, tab kategori (`All`, `Action`, `Fantasy`, `Adventure`, `History`, `Comedy`), serta pengurutan judul (`A - Z` / `Z - A`).
- **Rekomendasi Pilihan**: Kurasi komik populer berbasis `is_popular`.
- **Keranjang & Checkout**: Atur jumlah item, hapus item, hitung total otomatis, dan kirim data penerima/alamat ke `/api/orders`.
- **Komentar & Rating Publik**: Kirim ulasan bintang 1–5, filter berdasarkan komik/topik, hitung rata-rata rating, dan muat ulang data dari `/api/comments` (dengan fallback `/api/komentar`).

## Tech Stack

- **Frontend**: Vue 3 (`<script setup>`), Vite, TypeScript (`vue-tsc`)
- **Backend / API**: Cloudflare Workers
- **Database**: Cloudflare D1 (termasuk tabel `komentar_komik` dan pesanan)
- **Version Control & CI/CD**: GitHub (`masdanial47/Tugas_akherr`) & Cloudflare deployment

## Menjalankan Proyek Secara Lokal

```bash
cd toko_komik
npm install
npm run dev
