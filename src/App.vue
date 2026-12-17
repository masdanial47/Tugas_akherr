<script setup>
import { ref, computed, onMounted, onUnmounted } from 'vue'
import Navbar from './components/navbar.vue'
import LoginForm from './components/LoginForm.vue'

const API_URL = 'https://dns-komik-api.toko-komik-kalcer.workers.dev/api/comics'
const GENRE_TABS = ['All', 'Action', 'Fantasy', 'Adventure', 'History', 'Comedy']

// Data khusus banner & deskripsi per judul komik (tanpa ubah API/database)
const BANNER_EXTRAS = {
  Naruto: {
    banner: '/banners/naruto.jpg',
    description:
      'Dikucilkan karena menyegel siluman rubah berekor sembilan di dalam tubuhnya, ninja muda bernama Naruto Uzumaki berjuang keras membuktikan diri demi meraih mimpi terbesarnya: menjadi Hokage.'
  },
  'One Piece': {
    banner: '/banners/one_piece.jpg',
    description:
      'Demi menemukan harta karun legendaris One Piece dan menjadi Raja Bajak Laut, Monkey D. Luffy yang bertubuh karet berlayar mengarungi lautan berbahaya Grand Line bersama kru Bajak Laut Topi Jerami.'
  },
  'Demon Slayer': {
    banner: '/banners/demon slayer.jpg',
    description:
      'Tanjiro Kamado bergabung dengan Korps Pembasmi Iblis demi membalaskan dendam keluarganya dan mencari cara menyembuhkan adiknya, Nezuko.'
  },
  'Jujutsu Kaisen': {
    banner: '/banners/jujutsu.jpg',
    description:
      'Yuji Itadori terseret ke dunia kutukan gelap setelah menelan jari Ryomen Sukuna dan berjuang sebagai penyihir jujutsu.'
  },
  'Chainsaw Man': {
    banner: '/banners/chain.jpg',
    description:
      'Denji, pemburu iblis miskin yang menyatu dengan iblis gergaji mesin Pochita, bertarung demi kehidupan layak di tengah ancaman iblis.'
  }
}

const GENRE_MAP = {
  sejarah: 'History',
  petualangan: 'Adventure',
  aksi: 'Action',
  komedi: 'Comedy',
  fantasi: 'Fantasy',
  horor: 'Horror',
  romantis: 'Romance'
}

const formatGenre = (genre) => {
  if (!genre) return 'Manga'
  const key = genre.trim().toLowerCase()
  return GENRE_MAP[key] || genre.trim()
}

// Mengubah format harga seperti "Rp35.000" atau 35000 menjadi angka 35000
const parsePrice = (price) => {
  if (typeof price === 'number') return Number.isFinite(price) ? price : 0
  if (!price) return 0
  const digitsOnly = String(price).replace(/[^\d]/g, '')
  return digitsOnly ? Number(digitsOnly) : 0
}

const formatRupiah = (amount) => {
  return `Rp${Number(amount || 0).toLocaleString('id-ID')}`
}

const isLoggedIn = ref(localStorage.getItem('komik_logged_in') === 'true')

const parseSavedUser = () => {
  const raw = localStorage.getItem('komik_user')
  if (!raw) return null
  try {
    return JSON.parse(raw)
  } catch {
    return null
  }
}

const currentUser = ref(parseSavedUser())

const comics = ref([])
const isLoading = ref(true)
const errorMessage = ref('')
const searchQuery = ref('')
const activeTab = ref('All')
// 'beranda' | 'katalog' | 'rekomendasi' | 'keranjang'
const activeSection = ref('beranda')
const sortOrder = ref('default') // 'default' | 'title-asc' | 'title-desc'

// Daftar barang yang sudah dimasukkan ke keranjang / checkout
const cartItems = ref([])
const toastMessage = ref('')
let toastTimeout = null

const cartCount = computed(() =>
  cartItems.value.reduce((sum, item) => sum + item.qty, 0)
)

const cartTotal = computed(() =>
  cartItems.value.reduce((sum, item) => sum + item.unitPrice * item.qty, 0)
)

const currentSlide = ref(0)
let slideInterval = null

const fetchComics = async () => {
  isLoading.value = true
  errorMessage.value = ''
  try {
    const response = await fetch(API_URL)
    if (!response.ok) {
      throw new Error(`Gagal memuat data (${response.status})`)
    }
    const data = await response.json()
    comics.value = Array.isArray(data) ? data : []
    currentSlide.value = 0
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : 'Terjadi kesalahan saat mengambil data komik.'
  } finally {
    isLoading.value = false
  }
}

const heroComics = computed(() => {
  if (!comics.value.length) return []
  const popular = comics.value.filter((item) => Number(item.is_popular) === 1)
  const list = popular.length > 0 ? popular : comics.value
  return list.slice(0, 5)
})

const activeHeroComic = computed(() => {
  if (!heroComics.value.length) return null
  return heroComics.value[currentSlide.value] || heroComics.value[0]
})

const bannerDetails = computed(() => {
  const comic = activeHeroComic.value
  if (!comic) {
    return {
      banner: '',
      description: ''
    }
  }

  const extra = BANNER_EXTRAS[comic.title] || {}

  return {
    banner: extra.banner || comic.image,
    description:
      extra.description ||
      comic.synopsis ||
      comic.description ||
      `Ikuti kisah seru ${comic.title} dan koleksi chapter terbarunya.`
  }
})

const handleBannerError = (event) => {
  if (activeHeroComic.value?.image && event.target.src !== activeHeroComic.value.image) {
    event.target.src = activeHeroComic.value.image
  }
}

const nextSlide = () => {
  if (heroComics.value.length <= 1) return
  currentSlide.value = (currentSlide.value + 1) % heroComics.value.length
}

const prevSlide = () => {
  if (heroComics.value.length <= 1) return
  currentSlide.value =
    (currentSlide.value - 1 + heroComics.value.length) % heroComics.value.length
}

const goToSlide = (index) => {
  currentSlide.value = index
}

const startAutoSlide = () => {
  stopAutoSlide()
  slideInterval = setInterval(() => {
    nextSlide()
  }, 5000)
}

const stopAutoSlide = () => {
  if (slideInterval) {
    clearInterval(slideInterval)
    slideInterval = null
  }
}

onMounted(() => {
  if (isLoggedIn.value) {
    fetchComics()
  } else {
    isLoading.value = false
  }
  startAutoSlide()
})

onUnmounted(() => {
  stopAutoSlide()
  if (toastTimeout) {
    clearTimeout(toastTimeout)
  }
})

const handleLoginSuccess = (userData) => {
  isLoggedIn.value = true
  currentUser.value = userData
  fetchComics()
}

const handleLogout = () => {
  localStorage.removeItem('komik_logged_in')
  localStorage.removeItem('komik_user')
  isLoggedIn.value = false
  currentUser.value = null
}

const showToast = (msg) => {
  toastMessage.value = msg
  if (toastTimeout) clearTimeout(toastTimeout)
  toastTimeout = setTimeout(() => {
    toastMessage.value = ''
  }, 2200)
}

// Tambah komik ke daftar keranjang/checkout tanpa pindah section
const handleAddToCart = (comic) => {
  if (!comic) return

  const id = comic.id ?? comic.title
  const existing = cartItems.value.find((item) => item.id === id)

  if (existing) {
    existing.qty += 1
  } else {
    cartItems.value.push({
      id,
      title: comic.title,
      genre: formatGenre(comic.genre),
      image: comic.image,
      priceLabel: comic.price || formatRupiah(parsePrice(comic.price)),
      unitPrice: parsePrice(comic.price),
      qty: 1
    })
  }

  showToast(`"${comic.title}" ditambahkan ke keranjang`)
}

const updateCartQty = (id, delta) => {
  const target = cartItems.value.find((item) => item.id === id)
  if (!target) return

  const nextQty = target.qty + delta
  if (nextQty <= 0) {
    removeFromCart(id)
  } else {
    target.qty = nextQty
  }
}

const removeFromCart = (id) => {
  cartItems.value = cartItems.value.filter((item) => item.id !== id)
}

const clearCart = () => {
  cartItems.value = []
}

// Filter komik berdasarkan pencarian dan tab genre
const filteredComics = computed(() => {
  const keyword = searchQuery.value.trim().toLowerCase()

  const list = comics.value.filter((comic) => {
    const rawGenre = (comic.genre || '').trim()
    const englishGenre = formatGenre(rawGenre)

    const matchSearch =
      !keyword ||
      (comic.title || '').toLowerCase().includes(keyword) ||
      rawGenre.toLowerCase().includes(keyword) ||
      englishGenre.toLowerCase().includes(keyword)

    const matchTab =
      activeTab.value === 'All' ||
      englishGenre.toLowerCase() === activeTab.value.toLowerCase()

    return matchSearch && matchTab
  })

  if (sortOrder.value === 'title-asc') {
    return [...list].sort((a, b) => (a.title || '').localeCompare(b.title || ''))
  }
  if (sortOrder.value === 'title-desc') {
    return [...list].sort((a, b) => (b.title || '').localeCompare(a.title || ''))
  }
  return list
})

// Daftar komik rekomendasi (berdasarkan is_popular === 1)
const recommendedComics = computed(() => {
  const popular = comics.value.filter((item) => Number(item.is_popular) === 1)
  return popular.length > 0 ? popular : comics.value.slice(0, 6)
})
</script>

<template>
  <LoginForm v-if="!isLoggedIn" @login-success="handleLoginSuccess" />

  <div v-else class="dark-page">
    <Navbar
      :active-section="activeSection"
      :cart-count="cartCount"
      @change-section="(sec) => (activeSection = sec)"
      @open-cart="activeSection = 'keranjang'"
    />

    <div v-if="toastMessage" class="cart-toast">
      {{ toastMessage }}
    </div>

    <main class="home">
      <div class="top-utility">
        <div class="account-bar">
          <span v-if="currentUser">Halo, <strong>{{ currentUser.name }}</strong></span>
          <button type="button" class="logout-btn" @click="handleLogout">
            Ganti Akun / Logout
          </button>
        </div>

        <input
          v-model="searchQuery"
          type="text"
          class="search-input"
          placeholder="Buscar / Cari judul atau genre..."
        />
      </div>

      <p v-if="isLoading" class="empty-state">
        Memuat daftar komik dari database...
      </p>

      <p v-else-if="errorMessage" class="empty-state">
        {{ errorMessage }}
      </p>

      <template v-else>
        <!-- TAMPILAN 1: BERANDA -->
        <template v-if="activeSection === 'beranda'">
          <section
            v-if="activeHeroComic"
            class="hero-banner"
            @mouseenter="stopAutoSlide"
            @mouseleave="startAutoSlide"
          >
            <img
              :key="activeHeroComic.id"
              :src="bannerDetails.banner"
              :alt="activeHeroComic.title"
              class="hero-bg"
              @error="handleBannerError"
            />
            <div class="hero-overlay" />

            <div class="hero-content">
              <div class="hero-badges">
                <span v-if="activeHeroComic.genre" class="badge">
                  {{ formatGenre(activeHeroComic.genre) }}
                </span>
                <span v-if="activeHeroComic.price" class="badge badge-secondary">
                  {{ activeHeroComic.price }}
                </span>
              </div>

              <h1>{{ activeHeroComic.title }}</h1>

              <p class="hero-synopsis">
                {{ bannerDetails.description }}
              </p>

              <div class="hero-actions">
                <button
                  type="button"
                  class="btn-primary"
                  @click="handleAddToCart(activeHeroComic)"
                >
                  Beli sekarang
                </button>
                <button type="button" class="btn-secondary">Lihat Detail</button>
              </div>
            </div>

            <button
              v-if="heroComics.length > 1"
              type="button"
              class="slider-arrow prev"
              aria-label="Sebelumnya"
              @click="prevSlide"
            >
              &#10094;
            </button>

            <button
              v-if="heroComics.length > 1"
              type="button"
              class="slider-arrow next"
              aria-label="Berikutnya"
              @click="nextSlide"
            >
              &#10095;
            </button>

            <div v-if="heroComics.length > 1" class="slider-dots">
              <button
                v-for="(item, index) in heroComics"
                :key="item.id"
                type="button"
                class="dot-btn"
                :class="{ active: currentSlide === index }"
                :aria-label="`Slide ${index + 1}`"
                @click="goToSlide(index)"
              />
            </div>
          </section>

          <section class="trending-section">
            <div class="trending-header">
              <h2>Tendencias</h2>

              <div class="tab-group">
                <button
                  v-for="tab in GENRE_TABS"
                  :key="tab"
                  type="button"
                  class="tab-btn"
                  :class="{ active: activeTab === tab }"
                  @click="activeTab = tab"
                >
                  {{ tab }}
                </button>
              </div>
            </div>

            <div v-if="filteredComics.length > 0" class="trending-grid">
              <article
                v-for="comic in filteredComics"
                :key="comic.id"
                class="trending-card"
              >
                <img :src="comic.image" :alt="comic.title" />
                <div class="card-gradient" />

                <div class="card-body">
                  <h3>{{ comic.title }}</h3>
                  <div class="card-meta">
                    <span class="type-tag">{{ formatGenre(comic.genre) }}</span>
                    <span v-if="comic.price" class="price-tag">{{ comic.price }}</span>
                    <button
                      type="button"
                      class="card-buy-btn"
                      @click="handleAddToCart(comic)"
                    >
                      Beli
                    </button>
                  </div>
                </div>
              </article>
            </div>

            <p v-else class="empty-state">
              Komik tidak ditemukan untuk kategori atau pencarian tersebut.
            </p>
          </section>
        </template>

        <!-- TAMPILAN 2: KATALOG LENGKAP -->
        <section v-else-if="activeSection === 'katalog'" class="trending-section">
          <div class="trending-header katalog-header">
            <div>
              <h2>Katalog Komik</h2>
              <p class="section-subtitle">
                Menampilkan {{ filteredComics.length }} dari {{ comics.length }} koleksi komik tersedia
              </p>
            </div>

            <div class="katalog-controls">
              <select v-model="sortOrder" class="sort-select">
                <option value="default">Urutan: Default</option>
                <option value="title-asc">Judul: A - Z</option>
                <option value="title-desc">Judul: Z - A</option>
              </select>
            </div>
          </div>

          <div class="tab-group" style="margin-bottom: 18px">
            <button
              v-for="tab in GENRE_TABS"
              :key="tab"
              type="button"
              class="tab-btn"
              :class="{ active: activeTab === tab }"
              @click="activeTab = tab"
            >
              {{ tab }}
            </button>
          </div>

          <div v-if="filteredComics.length > 0" class="trending-grid">
            <article
              v-for="comic in filteredComics"
              :key="comic.id"
              class="trending-card"
            >
              <img :src="comic.image" :alt="comic.title" />
              <div class="card-gradient" />

              <div class="card-body">
                <h3>{{ comic.title }}</h3>
                <div class="card-meta">
                  <span class="type-tag">{{ formatGenre(comic.genre) }}</span>
                  <span v-if="comic.price" class="price-tag">{{ comic.price }}</span>
                  <button
                    type="button"
                    class="card-buy-btn"
                    @click="handleAddToCart(comic)"
                  >
                    Beli
                  </button>
                </div>
              </div>
            </article>
          </div>

          <p v-else class="empty-state">
            Tidak ada komik yang cocok di katalog.
          </p>
        </section>

        <!-- TAMPILAN 3: REKOMENDASI PILIHAN -->
        <section v-else-if="activeSection === 'rekomendasi'" class="trending-section">
          <div class="trending-header">
            <div>
              <h2>Rekomendasi Pilihan</h2>
              <p class="section-subtitle">
                Kurasi komik populer dan paling banyak dicari pembaca
              </p>
            </div>
          </div>

          <div v-if="recommendedComics.length > 0" class="trending-grid">
            <article
              v-for="comic in recommendedComics"
              :key="comic.id"
              class="trending-card"
            >
              <span class="rec-badge">Rekomendasi</span>
              <img :src="comic.image" :alt="comic.title" />
              <div class="card-gradient" />

              <div class="card-body">
                <h3>{{ comic.title }}</h3>
                <div class="card-meta">
                  <span class="type-tag">{{ formatGenre(comic.genre) }}</span>
                  <span v-if="comic.price" class="price-tag">{{ comic.price }}</span>
                  <button
                    type="button"
                    class="card-buy-btn"
                    @click="handleAddToCart(comic)"
                  >
                    Beli
                  </button>
                </div>
              </div>
            </article>
          </div>
        </section>

        <!-- TAMPILAN 4: DAFTAR BARANG DI KERANJANG / CHECKOUT -->
        <section v-else-if="activeSection === 'keranjang'" class="cart-section">
          <div class="trending-header">
            <div>
              <h2>Keranjang Belanja</h2>
              <p class="section-subtitle">
                {{ cartCount }} item komik di dalam keranjang
              </p>
            </div>

            <div class="cart-header-actions">
              <button
                v-if="cartItems.length > 0"
                type="button"
                class="btn-secondary"
                @click="clearCart"
              >
                Kosongkan Keranjang
              </button>
              <button
                type="button"
                class="btn-primary"
                @click="activeSection = 'beranda'"
              >
                Kembali ke Beranda
              </button>
            </div>
          </div>

          <div v-if="cartItems.length > 0" class="cart-layout">
            <div class="cart-list">
              <article
                v-for="item in cartItems"
                :key="item.id"
                class="cart-item"
              >
                <img
                  v-if="item.image"
                  :src="item.image"
                  :alt="item.title"
                  class="cart-thumb"
                />

                <div class="cart-info">
                  <h3>{{ item.title }}</h3>
                  <span class="type-tag">{{ item.genre }}</span>
                  <p class="cart-unit-price">
                    Harga: {{ item.priceLabel }}
                  </p>
                </div>

                <div class="cart-qty-controls">
                  <button
                    type="button"
                    class="qty-btn"
                    @click="updateCartQty(item.id, -1)"
                  >
                    -
                  </button>
                  <span class="qty-value">{{ item.qty }}</span>
                  <button
                    type="button"
                    class="qty-btn"
                    @click="updateCartQty(item.id, 1)"
                  >
                    +
                  </button>
                </div>

                <div class="cart-subtotal">
                  {{ formatRupiah(item.unitPrice * item.qty) }}
                </div>

                <button
                  type="button"
                  class="remove-btn"
                  @click="removeFromCart(item.id)"
                >
                  Hapus
                </button>
              </article>
            </div>

            <aside class="cart-summary">
              <h3>Ringkasan Checkout</h3>
              <div class="summary-row">
                <span>Total Item</span>
                <strong>{{ cartCount }}</strong>
              </div>
              <div class="summary-row total">
                <span>Total Bayar</span>
                <strong>{{ formatRupiah(cartTotal) }}</strong>
              </div>
              <button
                type="button"
                class="btn-primary checkout-btn"
                @click="alert(`Checkout berhasil untuk ${cartCount} item (${formatRupiah(cartTotal)})`)"
              >
                Checkout Sekarang
              </button>
            </aside>
          </div>

          <div v-else class="empty-cart-box">
            <p class="empty-state">Keranjang kamu masih kosong.</p>
            <button
              type="button"
              class="btn-primary"
              @click="activeSection = 'beranda'"
            >
              Kembali ke Beranda
            </button>
          </div>
        </section>
      </template>
    </main>
  </div>
</template>

<style scoped>
.dark-page {
  min-height: 100vh;
  background: #121316;
  color: #ffffff;
}

.cart-toast {
  position: fixed;
  right: 24px;
  bottom: 24px;
  z-index: 60;
  background: #4f46e5;
  color: #ffffff;
  padding: 10px 16px;
  border-radius: 10px;
  font-size: 13px;
  font-weight: 600;
  box-shadow: 0 10px 25px rgba(0, 0, 0, 0.45);
}

.home {
  max-width: 1280px;
  margin: 0 auto;
  padding: 20px 24px 64px;
}

.top-utility {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  margin-bottom: 20px;
}

.account-bar {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 8px 14px;
  background: #1a1c22;
  border: 1px solid rgba(255, 255, 255, 0.08);
  border-radius: 8px;
  font-size: 13px;
  color: #e5e7eb;
}

.logout-btn {
  padding: 5px 10px;
  border: 1px solid rgba(255, 255, 255, 0.16);
  border-radius: 6px;
  background: #242730;
  color: #ffffff;
  cursor: pointer;
  font-size: 12px;
}

.search-input {
  min-width: 240px;
  padding: 9px 14px;
  border: 1px solid rgba(255, 255, 255, 0.12);
  border-radius: 8px;
  background: #1a1c22;
  color: #ffffff;
  font-size: 13px;
}

.search-input::placeholder {
  color: #9ca3af;
}

.hero-banner {
  position: relative;
  border-radius: 16px;
  overflow: hidden;
  min-height: 390px;
  border: 1px solid rgba(255, 255, 255, 0.08);
  background: #181a20;
  margin-bottom: 36px;
}

.hero-bg {
  width: 100%;
  height: 390px;
  object-fit: cover;
  display: block;
}

.hero-overlay {
  position: absolute;
  inset: 0;
  background: linear-gradient(
    90deg,
    rgba(18, 19, 22, 0.96) 0%,
    rgba(18, 19, 22, 0.75) 48%,
    rgba(18, 19, 22, 0.15) 100%
  );
}

.hero-content {
  position: relative;
  z-index: 2;
  max-width: 560px;
  padding: 40px 64px;
  margin-top: -390px;
  min-height: 390px;
  display: flex;
  flex-direction: column;
  justify-content: center;
}

.hero-badges {
  display: flex;
  gap: 8px;
  margin-bottom: 12px;
}

.badge {
  padding: 4px 10px;
  border-radius: 6px;
  background: #4f46e5;
  color: #ffffff;
  font-size: 12px;
  font-weight: 600;
}

.badge-secondary {
  background: rgba(255, 255, 255, 0.14);
}

.hero-content h1 {
  font-size: 32px;
  line-height: 1.15;
  font-weight: 800;
  margin: 0 0 12px;
}

.hero-synopsis {
  font-size: 14px;
  line-height: 1.55;
  color: #d1d5db;
  display: -webkit-box;
  -webkit-line-clamp: 3;
  -webkit-box-orient: vertical;
  overflow: hidden;
  margin: 0 0 22px;
}

.hero-actions {
  display: flex;
  gap: 12px;
}

.btn-primary,
.btn-secondary {
  padding: 10px 18px;
  border-radius: 8px;
  font-size: 13px;
  font-weight: 600;
  cursor: pointer;
  border: none;
}

.btn-primary {
  background: #4f46e5;
  color: #ffffff;
}

.btn-primary:hover {
  background: #4338ca;
}

.btn-secondary {
  background: rgba(255, 255, 255, 0.14);
  color: #ffffff;
  border: 1px solid rgba(255, 255, 255, 0.2);
}

.slider-arrow {
  position: absolute;
  top: 50%;
  transform: translateY(-50%);
  z-index: 3;
  width: 38px;
  height: 38px;
  border-radius: 50%;
  border: 1px solid rgba(255, 255, 255, 0.2);
  background: rgba(18, 19, 22, 0.65);
  color: #ffffff;
  font-size: 16px;
  cursor: pointer;
  display: flex;
  align-items: center;
  justify-content: center;
  transition: background 0.2s ease;
}

.slider-arrow:hover {
  background: #4f46e5;
}

.slider-arrow.prev {
  left: 14px;
}

.slider-arrow.next {
  right: 14px;
}

.slider-dots {
  position: absolute;
  bottom: 16px;
  left: 50%;
  transform: translateX(-50%);
  z-index: 3;
  display: flex;
  gap: 8px;
}

.dot-btn {
  width: 9px;
  height: 9px;
  border-radius: 999px;
  border: none;
  background: rgba(255, 255, 255, 0.35);
  cursor: pointer;
  padding: 0;
  transition: width 0.25s ease, background 0.25s ease;
}

.dot-btn.active {
  width: 24px;
  background: #4f46e5;
}

.trending-header {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 20px;
  margin-bottom: 18px;
}

.trending-header h2 {
  font-size: 22px;
  font-weight: 700;
  margin: 0;
}

.section-subtitle {
  margin: 4px 0 0;
  font-size: 13px;
  color: #9ca3af;
}

.sort-select {
  padding: 8px 12px;
  border-radius: 8px;
  border: 1px solid rgba(255, 255, 255, 0.14);
  background: #1a1c22;
  color: #ffffff;
  font-size: 13px;
}

.tab-group {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

.tab-btn {
  padding: 6px 14px;
  border-radius: 8px;
  border: none;
  background: transparent;
  color: #9ca3af;
  font-size: 13px;
  font-weight: 600;
  cursor: pointer;
}

.tab-btn.active {
  background: #4f46e5;
  color: #ffffff;
}

.trending-grid {
  display: grid;
  grid-template-columns: repeat(5, 1fr);
  gap: 18px;
}

.trending-card {
  position: relative;
  aspect-ratio: 2 / 3;
  border-radius: 12px;
  overflow: hidden;
  background: #181a20;
  border: 1px solid rgba(255, 255, 255, 0.08);
  transition: transform 0.2s ease, border-color 0.2s ease;
}

.trending-card:hover {
  transform: translateY(-4px);
  border-color: rgba(79, 70, 229, 0.6);
}

.rec-badge {
  position: absolute;
  top: 10px;
  left: 10px;
  z-index: 3;
  padding: 4px 8px;
  border-radius: 6px;
  background: #4f46e5;
  color: #ffffff;
  font-size: 11px;
  font-weight: 700;
}

.trending-card img {
  width: 100%;
  height: 100%;
  object-fit: cover;
  object-position: top center;
  display: block;
}

.card-gradient {
  position: absolute;
  inset: 0;
  background: linear-gradient(
    0deg,
    rgba(0, 0, 0, 0.92) 0%,
    rgba(0, 0, 0, 0.28) 60%,
    transparent 100%
  );
}

.card-body {
  position: absolute;
  left: 0;
  right: 0;
  bottom: 0;
  z-index: 2;
  padding: 12px 14px;
}

.card-body h3 {
  font-size: 14px;
  font-weight: 700;
  margin: 0 0 6px;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.card-meta {
  display: flex;
  align-items: center;
  gap: 6px;
  flex-wrap: nowrap;
}

.type-tag,
.price-tag {
  font-size: 11px;
  padding: 4px 7px;
  border-radius: 5px;
  background: rgba(255, 255, 255, 0.16);
  color: #f3f4f6;
  white-space: nowrap;
}

.card-buy-btn {
  margin-left: auto;
  min-width: 72px;
  padding: 6px 16px;
  border-radius: 7px;
  border: none;
  background: #4f46e5;
  color: #ffffff;
  font-size: 12px;
  font-weight: 700;
  cursor: pointer;
  white-space: nowrap;
  transition: background 0.2s ease, transform 0.15s ease;
}

.card-buy-btn:hover {
  background: #4338ca;
  transform: translateY(-1px);
}

/* Tampilan Keranjang / Checkout */
.cart-header-actions {
  display: flex;
  gap: 10px;
  flex-wrap: wrap;
}

.cart-layout {
  display: grid;
  grid-template-columns: 1fr 320px;
  gap: 24px;
  align-items: start;
}

.cart-list {
  display: flex;
  flex-direction: column;
  gap: 14px;
}

.cart-item {
  display: flex;
  align-items: center;
  gap: 16px;
  background: #1a1c22;
  border: 1px solid rgba(255, 255, 255, 0.08);
  border-radius: 12px;
  padding: 14px;
}

.cart-thumb {
  width: 64px;
  height: 92px;
  object-fit: cover;
  border-radius: 8px;
  flex-shrink: 0;
}

.cart-info {
  flex: 1;
  min-width: 0;
}

.cart-info h3 {
  margin: 0 0 6px;
  font-size: 16px;
}

.cart-unit-price {
  margin: 6px 0 0;
  font-size: 13px;
  color: #d1d5db;
}

.cart-qty-controls {
  display: flex;
  align-items: center;
  gap: 8px;
}

.qty-btn {
  width: 30px;
  height: 30px;
  border-radius: 6px;
  border: 1px solid rgba(255, 255, 255, 0.16);
  background: #242730;
  color: #ffffff;
  font-weight: 700;
  cursor: pointer;
}

.qty-value {
  min-width: 24px;
  text-align: center;
  font-weight: 600;
}

.cart-subtotal {
  min-width: 105px;
  text-align: right;
  font-weight: 700;
  font-size: 14px;
}

.remove-btn {
  padding: 6px 10px;
  border-radius: 6px;
  border: 1px solid rgba(248, 113, 113, 0.35);
  background: rgba(239, 68, 68, 0.12);
  color: #fca5a5;
  font-size: 12px;
  cursor: pointer;
}

.cart-summary {
  background: #1a1c22;
  border: 1px solid rgba(255, 255, 255, 0.08);
  border-radius: 12px;
  padding: 20px;
}

.cart-summary h3 {
  margin: 0 0 16px;
  font-size: 17px;
}

.summary-row {
  display: flex;
  justify-content: space-between;
  margin-bottom: 12px;
  font-size: 14px;
  color: #d1d5db;
}

.summary-row.total {
  border-top: 1px solid rgba(255, 255, 255, 0.1);
  padding-top: 12px;
  margin-top: 12px;
  font-size: 16px;
  color: #ffffff;
}

.checkout-btn {
  width: 100%;
  margin-top: 8px;
}

.empty-cart-box {
  background: #1a1c22;
  border: 1px solid rgba(255, 255, 255, 0.08);
  border-radius: 12px;
  padding: 36px 20px;
  text-align: center;
}

.empty-state {
  color: #9ca3af;
  padding: 24px 0;
}

@media (max-width: 1024px) {
  .trending-grid {
    grid-template-columns: repeat(3, 1fr);
  }

  .cart-layout {
    grid-template-columns: 1fr;
  }
}

@media (max-width: 640px) {
  .trending-grid {
    grid-template-columns: repeat(2, 1fr);
    gap: 12px;
  }

  .hero-content {
    padding: 24px 42px;
  }

  .hero-content h1 {
    font-size: 24px;
  }

  .cart-item {
    flex-wrap: wrap;
  }

  .cart-subtotal {
    text-align: left;
    min-width: auto;
  }
}
</style>