<script setup>
import { ref, computed, onMounted, onUnmounted } from 'vue'
import Navbar from './components/navbar.vue'
import LoginForm from './components/LoginForm.vue'

const WORKER_BASE_URL = 'https://dns-komik-api.toko-komik-kalcer.workers.dev'
const API_URL = `${WORKER_BASE_URL}/api/comics`
const ORDERS_API_URL = `${WORKER_BASE_URL}/api/orders`
const COMMENTS_API_URL = `${WORKER_BASE_URL}/api/comments`
const COMMENTS_FALLBACK_URL = `${WORKER_BASE_URL}/api/komentar`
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

const parsePriceNumber = (price) => {
  if (typeof price === 'number') return Number.isFinite(price) ? price : 0
  if (!price) return 0
  const digitsOnly = String(price).replace(/[^\d]/g, '')
  return digitsOnly ? Number(digitsOnly) : 0
}

const formatPriceLabel = (price) => {
  const num = parsePriceNumber(price)
  if (num > 0) return `Rp${num.toLocaleString('id-ID')}`
  return price ? String(price) : ''
}

const getComicImage = (comic) => {
  if (!comic) return ''
  return (
    comic.image ||
    comic.image_url ||
    comic.cover_url ||
    comic.cover ||
    comic.thumbnail ||
    ''
  )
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
const activeSection = ref('beranda') // 'beranda' | 'katalog' | 'rekomendasi' | 'komentar'
const sortOrder = ref('default') // 'default' | 'title-asc' | 'title-desc'

const cartItems = ref([])
const isCartOpen = ref(false)
const checkoutStep = ref('cart') // 'cart' | 'shipping'
const isSubmittingOrder = ref(false)
const orderStatusMsg = ref('')
const orderErrorMsg = ref('')
const lastAddedId = ref(null)
let addedFeedbackTimer = null

// State Komentar & Rating (tabel komentar_komik)
const comments = ref([])
const isLoadingComments = ref(false)
const isSubmittingComment = ref(false)
const commentErrorMsg = ref('')
const commentSuccessMsg = ref('')
const commentFilterTitle = ref('ALL')
const commentForm = ref({
  nama_pengguna: currentUser.value?.name || '',
  judul_komik: 'Website Dans Komik',
  rating: 5,
  isi_komentar: ''
})

const createEmptyShippingForm = () => ({
  nama_penerima: currentUser.value?.name || '',
  no_telepon: '',
  provinsi: '',
  kabupaten_kota: '',
  desa: '',
  alamat_lengkap: ''
})

const shippingForm = ref(createEmptyShippingForm())

const cartCount = computed(() =>
  cartItems.value.reduce((sum, item) => sum + item.qty, 0)
)

const cartTotal = computed(() =>
  cartItems.value.reduce((sum, item) => sum + item.unitPrice * item.qty, 0)
)

const commentComicOptions = computed(() => {
  const titles = comics.value.map((c) => c.title).filter(Boolean)
  const fromComments = comments.value.map((c) => c.judul_komik).filter(Boolean)
  return Array.from(new Set(['Website Dans Komik', ...titles, ...fromComments]))
})

const filteredComments = computed(() => {
  if (commentFilterTitle.value === 'ALL') return comments.value
  return comments.value.filter((item) => item.judul_komik === commentFilterTitle.value)
})

const averageCommentRating = computed(() => {
  if (!comments.value.length) return '0.0'
  const sum = comments.value.reduce((acc, item) => acc + Number(item.rating || 0), 0)
  return (sum / comments.value.length).toFixed(1)
})

const requestCommentsEndpoint = async (method, payload) => {
  const urls = [COMMENTS_API_URL, COMMENTS_FALLBACK_URL]
  let lastError = null

  for (const url of urls) {
    try {
      const options = { method }
      if (method === 'POST') {
        options.headers = { 'Content-Type': 'application/json' }
        options.body = JSON.stringify(payload)
      }
      const res = await fetch(url, options)
      if (res.status === 404 && url !== urls[urls.length - 1]) {
        continue
      }
      const data = await res.json().catch(() => ({}))
      if (!res.ok) {
        throw new Error(data.error || data.message || `Gagal memproses komentar (${res.status})`)
      }
      return data
    } catch (err) {
      lastError = err
    }
  }

  throw lastError || new Error('Endpoint komentar tidak ditemukan.')
}

const fetchComments = async () => {
  isLoadingComments.value = true
  commentErrorMsg.value = ''
  try {
    const data = await requestCommentsEndpoint('GET')
    const list = Array.isArray(data) ? data : data.data || data.results || data.comments || []
    comments.value = list
  } catch (err) {
    commentErrorMsg.value =
      err instanceof Error ? err.message : 'Gagal memuat komentar dari database.'
  } finally {
    isLoadingComments.value = false
  }
}

const submitComment = async () => {
  commentErrorMsg.value = ''
  commentSuccessMsg.value = ''

  const isi = commentForm.value.isi_komentar.trim()
  const rating = Number(commentForm.value.rating)

  if (!isi) {
    commentErrorMsg.value = 'Isi komentar wajib diisi.'
    return
  }
  if (!Number.isFinite(rating) || rating < 1 || rating > 5) {
    commentErrorMsg.value = 'Rating harus antara 1 sampai 5 bintang.'
    return
  }

  isSubmittingComment.value = true
  try {
    await requestCommentsEndpoint('POST', {
      nama_pengguna: (commentForm.value.nama_pengguna || currentUser.value?.name || 'Anonim').trim(),
      judul_komik: commentForm.value.judul_komik || 'Website Dans Komik',
      rating,
      isi_komentar: isi
    })

    commentForm.value.isi_komentar = ''
    commentSuccessMsg.value = 'Komentar & rating berhasil disimpan ke database!'
    await fetchComments()
  } catch (err) {
    commentErrorMsg.value =
      err instanceof Error ? err.message : 'Gagal mengirim komentar.'
  } finally {
    isSubmittingComment.value = false
  }
}

const handleSectionChange = (sec) => {
  activeSection.value = sec
  if (sec === 'komentar') {
    fetchComments()
  }
}

const openCartModal = () => {
  orderStatusMsg.value = ''
  orderErrorMsg.value = ''
  checkoutStep.value = 'cart'
  isCartOpen.value = true
}

const addComicToCart = (comic) => {
  if (!comic) return
  const itemKey = comic.id ?? comic.title
  const unitPrice = parsePriceNumber(comic.price)
  const imageUrl = getComicImage(comic)
  const existing = cartItems.value.find((entry) => entry.id === itemKey)

  if (existing) {
    existing.qty += 1
    if (!existing.image && imageUrl) {
      existing.image = imageUrl
    }
  } else {
    cartItems.value.push({
      id: itemKey,
      title: comic.title || 'Komik',
      unitPrice,
      priceLabel: formatPriceLabel(comic.price),
      image: imageUrl,
      qty: 1
    })
  }

  lastAddedId.value = itemKey
  if (addedFeedbackTimer) clearTimeout(addedFeedbackTimer)
  addedFeedbackTimer = setTimeout(() => {
    lastAddedId.value = null
  }, 900)
}

const removeFromCart = (itemKey) => {
  cartItems.value = cartItems.value.filter((entry) => entry.id !== itemKey)
}

const updateItemQty = (itemKey, delta) => {
  const target = cartItems.value.find((entry) => entry.id === itemKey)
  if (!target) return
  const nextQty = target.qty + delta
  if (nextQty <= 0) {
    removeFromCart(itemKey)
  } else {
    target.qty = nextQty
  }
}

const submitOrderToCloudflare = async () => {
  orderErrorMsg.value = ''
  orderStatusMsg.value = ''

  if (
    !shippingForm.value.nama_penerima.trim() ||
    !shippingForm.value.no_telepon.trim() ||
    !shippingForm.value.provinsi.trim() ||
    !shippingForm.value.kabupaten_kota.trim() ||
    !shippingForm.value.desa.trim() ||
    !shippingForm.value.alamat_lengkap.trim()
  ) {
    orderErrorMsg.value = 'Semua kolom penerima dan alamat wajib diisi.'
    return
  }

  if (!Array.isArray(cartItems.value) || cartItems.value.length === 0) {
    orderErrorMsg.value = 'Keranjang masih kosong.'
    return
  }

  isSubmittingOrder.value = true
  try {
    const payload = {
      user_name: currentUser.value?.name || null,
      customer: {
        name: shippingForm.value.nama_penerima.trim(),
        phone: shippingForm.value.no_telepon.trim(),
        province: shippingForm.value.provinsi.trim(),
        city: shippingForm.value.kabupaten_kota.trim(),
        village: shippingForm.value.desa.trim(),
        address: shippingForm.value.alamat_lengkap.trim()
      },
      total_items: cartCount.value,
      total_price: cartTotal.value,
      items: cartItems.value.map((item) => ({
        id: item.id,
        title: item.title,
        unit_price: item.unitPrice,
        qty: item.qty
      }))
    }

    const response = await fetch(ORDERS_API_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload)
    })

    const data = await response.json().catch(() => ({}))

    if (!response.ok) {
      throw new Error(data.error || `Gagal menyimpan pesanan (${response.status})`)
    }

    cartItems.value = []
    checkoutStep.value = 'cart'
    shippingForm.value = createEmptyShippingForm()
    orderStatusMsg.value = `Pesanan #${data.order_id ?? ''} berhasil disimpan ke database.`
  } catch (err) {
    orderErrorMsg.value =
      err instanceof Error ? err.message : 'Terjadi kesalahan saat mengirim pesanan.'
  } finally {
    isSubmittingOrder.value = false
  }
}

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
    banner: extra.banner || getComicImage(comic),
    description:
      extra.description ||
      comic.synopsis ||
      comic.description ||
      `Ikuti kisah seru ${comic.title} dan koleksi chapter terbarunya.`
  }
})

const handleBannerError = (event) => {
  const fallback = getComicImage(activeHeroComic.value)
  if (fallback && event.target.src !== fallback) {
    event.target.src = fallback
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
    fetchComments()
  } else {
    isLoading.value = false
  }
  startAutoSlide()
})

onUnmounted(() => {
  stopAutoSlide()
  if (addedFeedbackTimer) clearTimeout(addedFeedbackTimer)
})

const handleLoginSuccess = (userData) => {
  isLoggedIn.value = true
  currentUser.value = userData
  if (!shippingForm.value.nama_penerima && userData?.name) {
    shippingForm.value.nama_penerima = userData.name
  }
  if (!commentForm.value.nama_pengguna && userData?.name) {
    commentForm.value.nama_pengguna = userData.name
  }
  fetchComics()
  fetchComments()
}

const handleLogout = () => {
  localStorage.removeItem('komik_logged_in')
  localStorage.removeItem('komik_user')
  isLoggedIn.value = false
  currentUser.value = null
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
      @change-section="handleSectionChange"
      @open-cart="openCartModal"
    />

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
                  {{ formatPriceLabel(activeHeroComic.price) }}
                </span>
              </div>

              <h1>{{ activeHeroComic.title }}</h1>

              <p class="hero-synopsis">
                {{ bannerDetails.description }}
              </p>

              <div class="hero-actions">
                <button type="button" class="btn-primary" @click="addComicToCart(activeHeroComic)">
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
              <h2>pilihan komik
              </h2>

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
                <img :src="getComicImage(comic)" :alt="comic.title" />
                <div class="card-gradient" />

                <div class="card-body">
                  <h3>{{ comic.title }}</h3>
                  <div class="card-meta">
                    <span class="type-tag">{{ formatGenre(comic.genre) }}</span>
                    <span v-if="comic.price" class="price-tag">{{ formatPriceLabel(comic.price) }}</span>
                    <button
                      type="button"
                      class="buy-btn"
                      :class="{ added: lastAddedId === (comic.id ?? comic.title) }"
                      @click.stop="addComicToCart(comic)"
                    >
                      {{ lastAddedId === (comic.id ?? comic.title) ? '✓ Masuk' : '+ Beli' }}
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
              <img :src="getComicImage(comic)" :alt="comic.title" />
              <div class="card-gradient" />

              <div class="card-body">
                <h3>{{ comic.title }}</h3>
                <div class="card-meta">
                  <span class="type-tag">{{ formatGenre(comic.genre) }}</span>
                  <span v-if="comic.price" class="price-tag">{{ formatPriceLabel(comic.price) }}</span>
                  <button
                    type="button"
                    class="buy-btn"
                    :class="{ added: lastAddedId === (comic.id ?? comic.title) }"
                    @click.stop="addComicToCart(comic)"
                  >
                    {{ lastAddedId === (comic.id ?? comic.title) ? '✓ Masuk' : '+ Beli' }}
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
              <img :src="getComicImage(comic)" :alt="comic.title" />
              <div class="card-gradient" />

              <div class="card-body">
                <h3>{{ comic.title }}</h3>
                <div class="card-meta">
                  <span class="type-tag">{{ formatGenre(comic.genre) }}</span>
                  <span v-if="comic.price" class="price-tag">{{ formatPriceLabel(comic.price) }}</span>
                  <button
                    type="button"
                    class="buy-btn"
                    :class="{ added: lastAddedId === (comic.id ?? comic.title) }"
                    @click.stop="addComicToCart(comic)"
                  >
                    {{ lastAddedId === (comic.id ?? comic.title) ? '✓ Masuk' : '+ Beli' }}
                  </button>
                </div>
              </div>
            </article>
          </div>
        </section>

        <!-- TAMPILAN 4: KOMENTAR & RATING PUBLIK -->
        <section v-else-if="activeSection === 'komentar'" class="trending-section">
          <div class="trending-header">
            <div>
              <h2>Komentar & Rating</h2>
              <p class="section-subtitle">
                Pendapat publik tentang website Dans Komik dan komik yang dibeli
              </p>
            </div>

            <div class="comment-summary-bar">
              <div class="rating-summary-box">
                <span>Rata-rata</span>
                <strong>★ {{ averageCommentRating }} ({{ comments.length }})</strong>
              </div>
              <button type="button" class="logout-btn" @click="fetchComments">
                Refresh
              </button>
            </div>
          </div>

          <form class="comment-form" @submit.prevent="submitComment">
            <div class="comment-form-grid">
              <div class="field-group">
                <label>Nama (bebas / boleh kosong)</label>
                <input
                  v-model="commentForm.nama_pengguna"
                  type="text"
                  class="shipping-input"
                  placeholder="Contoh: masdan atau Anonim"
                />
              </div>

              <div class="field-group">
                <label>Komik / Topik yang Dikomentari</label>
                <select v-model="commentForm.judul_komik" class="shipping-input">
                  <option v-for="title in commentComicOptions" :key="title" :value="title">
                    {{ title }}
                  </option>
                </select>
              </div>

              <div class="field-group">
                <label>Rating Bintang (1 - 5)</label>
                <div class="star-picker">
                  <button
                    v-for="star in 5"
                    :key="star"
                    type="button"
                    class="star-btn"
                    :class="{ active: star <= commentForm.rating }"
                    @click="commentForm.rating = star"
                  >
                    ★
                  </button>
                  <span class="star-label">{{ commentForm.rating }}/5</span>
                </div>
              </div>
            </div>

            <div class="field-group">
              <label>Komentar</label>
              <textarea
                v-model="commentForm.isi_komentar"
                rows="3"
                class="shipping-input"
                placeholder="Tulis pendapatmu tentang website ini atau komik yang dibeli..."
              />
            </div>

            <p v-if="commentErrorMsg" class="order-error">{{ commentErrorMsg }}</p>
            <p v-if="commentSuccessMsg" class="order-success">{{ commentSuccessMsg }}</p>

            <button
              type="submit"
              class="btn-primary"
              :disabled="isSubmittingComment"
            >
              {{ isSubmittingComment ? 'Menyimpan...' : 'Kirim Komentar' }}
            </button>
          </form>

          <div class="comment-list-header">
            <h3>Daftar Komentar Publik</h3>
            <select v-model="commentFilterTitle" class="sort-select">
              <option value="ALL">Semua Komik & Website</option>
              <option v-for="title in commentComicOptions" :key="title" :value="title">
                {{ title }}
              </option>
            </select>
          </div>

          <p v-if="isLoadingComments" class="empty-state">
            Memuat komentar dari database...
          </p>

          <p v-else-if="filteredComments.length === 0" class="empty-state">
            Belum ada komentar untuk pilihan ini.
          </p>

          <div v-else class="comment-list">
            <article v-for="item in filteredComments" :key="item.id" class="comment-card">
              <div class="comment-card-top">
                <div class="comment-meta-left">
                  <strong>{{ item.nama_pengguna || 'Anonim' }}</strong>
                  <span class="comment-comic-tag">{{ item.judul_komik || 'Website Dans Komik' }}</span>
                </div>
                <div class="comment-stars">
                  {{ '★'.repeat(Math.min(5, Math.max(1, Number(item.rating || 0)))) }}
                  {{ '☆'.repeat(Math.max(0, 5 - Math.min(5, Math.max(1, Number(item.rating || 0))))) }}
                  <span>({{ item.rating }}/5)</span>
                </div>
              </div>
              <p class="comment-body">{{ item.isi_komentar }}</p>
              <div class="comment-date">{{ item.created_at }}</div>
            </article>
          </div>
        </section>
      </template>
    </main>

    <!-- MODAL KERANJANG & FORM PENGIRIMAN -->
    <div v-if="isCartOpen" class="cart-backdrop" @click.self="isCartOpen = false">
      <div class="cart-modal">
        <div class="cart-modal-header">
          <h3>
            {{ checkoutStep === 'cart' ? `Keranjang (${cartCount})` : 'Data Penerima & Alamat' }}
          </h3>
          <button type="button" class="cart-close" @click="isCartOpen = false">✕</button>
        </div>

        <p v-if="orderStatusMsg" class="order-success">{{ orderStatusMsg }}</p>

        <!-- TAHAP 1: DAFTAR ITEM KERANJANG -->
        <template v-if="checkoutStep === 'cart'">
          <p v-if="cartItems.length === 0" class="cart-empty">
            Belum ada komik di keranjang. Klik tombol <strong>+ Beli</strong> di samping harga komik.
          </p>

          <div v-else class="cart-items">
            <div v-for="item in cartItems" :key="item.id" class="cart-row">
              <img
                v-if="item.image"
                :src="item.image"
                :alt="item.title"
                class="cart-thumb"
                @error="(e) => (e.target.style.display = 'none')"
              />

              <div class="cart-row-info">
                <div class="cart-row-title">{{ item.title }}</div>
                <div class="cart-row-price">
                  {{ item.unitPrice > 0 ? `Rp${(item.unitPrice * item.qty).toLocaleString('id-ID')}` : item.priceLabel || 'Gratis' }}
                </div>
              </div>

              <div class="cart-row-actions">
                <button type="button" class="qty-btn" @click="updateItemQty(item.id, -1)">-</button>
                <span class="qty-num">{{ item.qty }}</span>
                <button type="button" class="qty-btn" @click="updateItemQty(item.id, 1)">+</button>
                <button type="button" class="del-btn" @click="removeFromCart(item.id)">Hapus</button>
              </div>
            </div>
          </div>

          <div class="cart-modal-footer">
            <div class="cart-total">
              <span>Total</span>
              <strong>Rp{{ cartTotal.toLocaleString('id-ID') }}</strong>
            </div>
            <button
              type="button"
              class="btn-primary"
              :disabled="cartItems.length === 0"
              @click="orderStatusMsg = ''; orderErrorMsg = ''; checkoutStep = 'shipping'"
            >
              Selesaikan Pesanan
            </button>
          </div>
        </template>

        <!-- TAHAP 2: FORM PENERIMA & ALAMAT -->
        <form v-else class="shipping-form" @submit.prevent="submitOrderToCloudflare">
          <input
            v-model="shippingForm.nama_penerima"
            type="text"
            class="shipping-input"
            placeholder="Nama penerima"
            required
          />
          <input
            v-model="shippingForm.no_telepon"
            type="tel"
            class="shipping-input"
            placeholder="No. telepon / WhatsApp"
            required
          />
          <input
            v-model="shippingForm.provinsi"
            type="text"
            class="shipping-input"
            placeholder="Provinsi"
            required
          />
          <input
            v-model="shippingForm.kabupaten_kota"
            type="text"
            class="shipping-input"
            placeholder="Kabupaten / Kota"
            required
          />
          <input
            v-model="shippingForm.desa"
            type="text"
            class="shipping-input"
            placeholder="Desa / Kelurahan"
            required
          />
          <textarea
            v-model="shippingForm.alamat_lengkap"
            rows="3"
            class="shipping-input"
            placeholder="Alamat lengkap (jalan, RT/RW, patokan)"
            required
          />

          <p v-if="orderErrorMsg" class="order-error">{{ orderErrorMsg }}</p>

          <div class="cart-modal-footer">
            <button type="button" class="btn-secondary" @click="checkoutStep = 'cart'">
              Kembali
            </button>
            <button type="submit" class="btn-primary" :disabled="isSubmittingOrder">
              {{ isSubmittingOrder ? 'Mengirim...' : 'Kirim Pesanan' }}
            </button>
          </div>
        </form>
      </div>
    </div>
  </div>
</template>

<style>
*,
*::before,
*::after {
  box-sizing: border-box;
}

html,
body,
#app {
  width: 100%;
  max-width: 100%;
  min-height: 100vh;
  margin: 0;
  padding: 0;
  overflow-x: clip;
  background: #0b0d13;
  color: #f4f6fb;
  font-family: system-ui, -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
}

.dark-page {
  width: 100%;
  max-width: 100%;
  min-height: 100vh;
  overflow-x: clip;
  background: #0b0d13;
}

/* Jangan pakai overflow-x: hidden di nav/navbar agar horizontal scroll menu HP tetap jalan */
.dark-page :is(header, .top-nav) {
  width: 100%;
  max-width: 100%;
  min-width: 0;
  overflow-x: clip;
}

.dark-page :is(nav, .navbar, .nav) {
  width: 100%;
  max-width: 100%;
  min-width: 0;
}

.dark-page img,
.navbar img,
header img,
nav img {
  max-width: 100%;
  height: auto;
}

.home {
  width: 100%;
  max-width: 1280px;
  margin: 0 auto;
  padding: 16px;
  overflow-x: clip;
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
  flex-wrap: wrap;
  align-items: center;
  gap: 10px;
  min-width: 0;
}

.search-input,
.shipping-input,
.sort-select {
  width: 100%;
  max-width: 100%;
  min-width: 0;
  background: #151924;
  color: #f4f6fb;
  border: 1px solid #2b3246;
  border-radius: 10px;
  padding: 10px 12px;
  font-size: 0.95rem;
}

.top-utility .search-input {
  flex: 1 1 240px;
  max-width: 380px;
}

.logout-btn,
.tab-btn,
.buy-btn,
.btn-primary,
.btn-secondary,
.qty-btn,
.del-btn,
.cart-close,
.star-btn {
  cursor: pointer;
  border: none;
  border-radius: 8px;
  font-weight: 600;
}

.logout-btn {
  background: #202638;
  color: #e6ebf5;
  padding: 8px 12px;
  font-size: 0.85rem;
  white-space: nowrap;
}

.hero-banner {
  position: relative;
  width: 100%;
  max-width: 100%;
  min-height: 320px;
  border-radius: 16px;
  overflow: hidden;
  margin-bottom: 28px;
  background: #141824;
}

.hero-bg {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  object-fit: cover;
  display: block;
}

.hero-overlay {
  position: absolute;
  inset: 0;
  background: linear-gradient(90deg, rgba(11, 13, 19, 0.92) 0%, rgba(11, 13, 19, 0.55) 60%, rgba(11, 13, 19, 0.25) 100%);
}

.hero-content {
  position: relative;
  z-index: 2;
  max-width: 640px;
  padding: 28px 56px;
}

.hero-badges {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin-bottom: 10px;
}

.badge,
.badge-secondary,
.type-tag,
.price-tag,
.comment-comic-tag,
.rec-badge {
  display: inline-block;
  padding: 4px 10px;
  border-radius: 999px;
  font-size: 0.78rem;
  background: #242b40;
  color: #f4f6fb;
}

.hero-content h1 {
  margin: 0 0 10px;
  font-size: clamp(1.5rem, 4vw, 2.5rem);
  line-height: 1.15;
  overflow-wrap: anywhere;
}

.hero-synopsis {
  margin: 0 0 18px;
  color: #d3d9e8;
  font-size: 0.95rem;
  line-height: 1.5;
}

.hero-actions {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
}

.btn-primary {
  background: #6d4aff;
  color: #fff;
  padding: 10px 16px;
}

.btn-secondary {
  background: rgba(255, 255, 255, 0.14);
  color: #fff;
  padding: 10px 16px;
}

.slider-arrow {
  position: absolute;
  top: 50%;
  transform: translateY(-50%);
  z-index: 3;
  width: 36px;
  height: 36px;
  border-radius: 999px;
  border: none;
  background: rgba(11, 13, 19, 0.75);
  color: #fff;
  cursor: pointer;
}

.slider-arrow.prev {
  left: 12px;
}

.slider-arrow.next {
  right: 12px;
}

.slider-dots {
  position: absolute;
  left: 50%;
  bottom: 12px;
  transform: translateX(-50%);
  z-index: 3;
  display: flex;
  gap: 8px;
}

.dot-btn {
  width: 9px;
  height: 9px;
  padding: 0;
  border-radius: 999px;
  border: none;
  background: rgba(255, 255, 255, 0.35);
  cursor: pointer;
}

.dot-btn.active {
  width: 22px;
  background: #6d4aff;
}

.trending-section {
  width: 100%;
  max-width: 100%;
  overflow-x: clip;
}

.trending-header {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  margin-bottom: 16px;
}

.trending-header h2,
.section-subtitle {
  margin: 0;
  overflow-wrap: anywhere;
}

.section-subtitle {
  color: #a6b0c6;
  font-size: 0.9rem;
  margin-top: 4px;
}

.tab-group {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  max-width: 100%;
}

.tab-btn {
  background: #171c2a;
  color: #c5cde0;
  padding: 7px 12px;
  font-size: 0.85rem;
}

.tab-btn.active {
  background: #6d4aff;
  color: #fff;
}

.trending-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(160px, 1fr));
  gap: 14px;
  width: 100%;
}

.trending-card {
  position: relative;
  min-width: 0;
  border-radius: 12px;
  overflow: hidden;
  background: #151924;
  aspect-ratio: 3 / 4.4;
}

.trending-card img {
  width: 100%;
  height: 100%;
  object-fit: cover;
  display: block;
}

.card-gradient {
  position: absolute;
  inset: 0;
  background: linear-gradient(180deg, transparent 40%, rgba(11, 13, 19, 0.95) 100%);
}

.card-body {
  position: absolute;
  left: 0;
  right: 0;
  bottom: 0;
  z-index: 2;
  padding: 10px;
}

.card-body h3 {
  margin: 0 0 6px;
  font-size: 0.92rem;
  line-height: 1.25;
  overflow-wrap: anywhere;
}

.card-meta {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 5px;
}

.buy-btn {
  background: #6d4aff;
  color: #fff;
  padding: 4px 8px;
  font-size: 0.76rem;
}

.buy-btn.added {
  background: #1b8f5a;
}

.rec-badge {
  position: absolute;
  top: 8px;
  left: 8px;
  z-index: 2;
  background: #6d4aff;
}

.comment-summary-bar,
.comment-list-header,
.comment-card,
.comment-card-top,
.comment-meta-left,
.comment-stars,
.star-picker {
  max-width: 100%;
  min-width: 0;
}

.comment-summary-bar,
.comment-list-header {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  margin: 18px 0 12px;
}

.comment-list-header .sort-select {
  width: auto;
  flex: 1 1 180px;
}

.rating-summary-box {
  display: flex;
  align-items: center;
  gap: 8px;
  background: #151924;
  padding: 8px 12px;
  border-radius: 10px;
}

.comment-form,
.comment-card {
  background: #151924;
  border: 1px solid #252c3e;
  border-radius: 12px;
  padding: 16px;
  margin-bottom: 12px;
}

.comment-form-grid {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(210px, 1fr));
  gap: 12px;
  margin-bottom: 12px;
}

.field-group {
  display: flex;
  flex-direction: column;
  gap: 6px;
  margin-bottom: 12px;
  min-width: 0;
}

.star-picker {
  display: flex;
  align-items: center;
  gap: 6px;
  flex-wrap: wrap;
}

.star-btn {
  background: #202638;
  color: #8892ab;
  padding: 6px 10px;
}

.star-btn.active {
  color: #ffc83d;
}

.comment-list {
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.comment-card-top {
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  gap: 8px;
}

.comment-meta-left {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 8px;
}

.comment-stars {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 4px;
  font-size: 0.85rem;
}

.comment-body {
  margin: 10px 0 6px;
  overflow-wrap: anywhere;
}

.comment-date,
.empty-state {
  color: #9ba5bc;
  font-size: 0.85rem;
}

.cart-backdrop {
  position: fixed;
  inset: 0;
  z-index: 50;
  background: rgba(0, 0, 0, 0.72);
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 14px;
}

.cart-modal {
  width: 100%;
  max-width: 520px;
  max-height: 90vh;
  overflow-y: auto;
  overflow-x: hidden;
  background: #141925;
  border: 1px solid #2b3348;
  border-radius: 14px;
  padding: 18px;
}

.cart-modal-header,
.cart-row,
.cart-modal-footer,
.cart-total {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
}

.cart-row {
  flex-wrap: wrap;
  padding: 10px 0;
  border-bottom: 1px solid #22293b;
}

.cart-thumb {
  width: 48px;
  height: 64px;
  object-fit: cover;
  border-radius: 6px;
}

.cart-row-info {
  flex: 1 1 140px;
  min-width: 0;
}

.cart-row-actions {
  display: flex;
  align-items: center;
  gap: 6px;
}

.qty-btn,
.del-btn,
.cart-close {
  background: #232a3e;
  color: #fff;
  padding: 6px 10px;
}

.shipping-form {
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.cart-modal-footer {
  flex-wrap: wrap;
  margin-top: 14px;
}

.order-success {
  color: #4ce09b;
  margin: 8px 0;
}

.order-error {
  color: #ff6b7a;
  margin: 8px 0;
}

@media (max-width: 640px) {
  .home {
    padding: 12px;
  }

  .navbar img,
  header img,
  nav img {
    max-width: 132px;
    max-height: 36px;
    width: auto;
    height: auto;
  }

  .hero-banner {
    min-height: 260px;
  }

  .hero-content {
    padding: 18px 18px 54px 18px;
  }

  .slider-arrow {
    top: auto;
    bottom: 10px;
    transform: none;
    width: 30px;
    height: 30px;
  }

  .slider-arrow.prev {
    left: 12px;
  }

  .slider-arrow.next {
    right: 12px;
  }

  .trending-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
    gap: 10px;
  }

  .top-utility .search-input {
    max-width: 100%;
  }

  .comment-form {
    padding: 12px;
  }

  .comment-form-grid {
    grid-template-columns: minmax(0, 1fr);
  }

  .comment-summary-bar {
    width: 100%;
    justify-content: space-between;
  }

  .comment-list-header {
    flex-direction: column;
    align-items: stretch;
  }

  .comment-list-header .sort-select {
    width: 100%;
  }

  .star-btn {
    padding: 6px 8px;
    font-size: 0.9rem;
  }
}
</style>