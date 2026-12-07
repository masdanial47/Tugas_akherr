
import { createApp } from 'vue'//menjalankan aplikasi Vue.
import App from './App.vue'

// Import CSS utama
import './assets/styles/variables.css'//menyimpan warna dan pengaturan desain.
import './assets/styles/main.css'//menyimpan gaya dasar seluruh aplikasi.

createApp(App).mount('#app')//menampilkan aplikasi ke halaman web.
