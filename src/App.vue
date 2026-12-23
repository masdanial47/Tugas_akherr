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
          />
          <input
            v-model="shippingForm.no_telepon"
            type="tel"
            class="shipping-input"
            placeholder="No. telepon"
          />
          <input
            v-model="shippingForm.provinsi"
            type="text"
            class="shipping-input"
            placeholder="Provinsi"
          />
          <input
            v-model="shippingForm.kabupaten_kota"
            type="text"
            class="shipping-input"
            placeholder="Kabupaten / Kota"
          />
          <input
            v-model="shippingForm.desa"
            type="text"
            class="shipping-input"
            placeholder="Desa / Kelurahan"
          />
          <textarea
            v-model="shippingForm.alamat_lengkap"
            rows="2"
            class="shipping-input"
            placeholder="Alamat lengkap"
          />

          <p v-if="orderErrorMsg" class="order-error">{{ orderErrorMsg }}</p>

          <div class="cart-modal-footer">
            <button
              type="button"
              class="btn-secondary"
              :disabled="isSubmittingOrder"
              @click="checkoutStep = 'cart'"
            >
              Kembali
            </button>
            <button
              type="submit"
              class="btn-primary"
              :disabled="isSubmittingOrder"
            >
              {{ isSubmittingOrder ? 'Mengirim...' : `Kirim Pesanan (Rp${cartTotal.toLocaleString('id-ID')})` }}
            </button>
          </div>
        </form>
      </div>
    </div>
  </div>
</template>

<style scoped>
.dark-page {
  min-height: 100vh;
  background: #121316;
  color: #ffffff;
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

.btn-primary:disabled {
  opacity: 0.45;
  cursor: not-allowed;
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
    rgba(0, 0, 0, 0.28) 62%,
    transparent 100%
  );
}

.card-body {
  position: absolute;
  left: 0;
  right: 0;
  bottom: 0;
  z-index: 2;
  padding: 12px 12px;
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
  gap: 5px;
  flex-wrap: wrap;
}

.type-tag,
.price-tag {
  font-size: 10px;
  padding: 3px 7px;
  border-radius: 5px;
  background: rgba(255, 255, 255, 0.16);
  color: #f3f4f6;
  white-space: nowrap;
}

.buy-btn {
  margin-left: auto;
  padding: 6px 12px;
  border-radius: 7px;
  border: none;
  background: #6d28d9;
  color: #ffffff;
  font-size: 12px;
  font-weight: 700;
  cursor: pointer;
  white-space: nowrap;
  transition: background 0.15s ease, transform 0.1s ease;
}

.buy-btn:hover {
  background: #5b21b6;
}

.buy-btn:active {
  transform: scale(0.95);
}

.buy-btn.added {
  background: #16a34a;
}

/* Komentar & Rating */
.comment-summary-bar {
  display: flex;
  align-items: center;
  gap: 10px;
}

.rating-summary-box {
  display: flex;
  flex-direction: column;
  padding: 6px 12px;
  border-radius: 8px;
  background: #1a1c22;
  border: 1px solid rgba(255, 255, 255, 0.1);
  font-size: 12px;
}

.rating-summary-box strong {
  color: #fbbf24;
  font-size: 14px;
}

.comment-form {
  display: flex;
  flex-direction: column;
  gap: 14px;
  padding: 20px;
  border-radius: 14px;
  background: #1a1c22;
  border: 1px solid rgba(255, 255, 255, 0.1);
  margin-bottom: 24px;
}

.comment-form-grid {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 12px;
}

.field-group {
  display: flex;
  flex-direction: column;
  gap: 6px;
}

.field-group label {
  font-size: 12px;
  color: #9ca3af;
}

.star-picker {
  display: flex;
  align-items: center;
  gap: 4px;
  min-height: 38px;
}

.star-btn {
  background: transparent;
  border: none;
  color: #4b5563;
  font-size: 22px;
  cursor: pointer;
  padding: 0 2px;
  line-height: 1;
}

.star-btn.active {
  color: #fbbf24;
}

.star-label {
  margin-left: 6px;
  font-size: 13px;
  color: #d1d5db;
}

.comment-list-header {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  margin-bottom: 14px;
}

.comment-list-header h3 {
  margin: 0;
  font-size: 18px;
}

.comment-list {
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.comment-card {
  padding: 16px;
  border-radius: 12px;
  background: #1a1c22;
  border: 1px solid rgba(255, 255, 255, 0.08);
}

.comment-card-top {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
}

.comment-meta-left {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 8px;
}

.comment-comic-tag {
  font-size: 11px;
  padding: 3px 9px;
  border-radius: 999px;
  background: rgba(109, 40, 217, 0.25);
  color: #c4b5fd;
}

.comment-stars {
  color: #fbbf24;
  font-size: 14px;
}

.comment-stars span {
  color: #9ca3af;
  font-size: 12px;
  margin-left: 4px;
}

.comment-body {
  margin: 10px 0 6px;
  font-size: 14px;
  color: #e5e7eb;
  line-height: 1.5;
}

.comment-date {
  font-size: 11px;
  color: #6b7280;
}

.cart-backdrop {
  position: fixed;
  inset: 0;
  z-index: 50;
  background: rgba(0, 0, 0, 0.72);
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 16px;
}

.cart-modal {
  width: 100%;
  max-width: 460px;
  background: #1a1c22;
  border: 1px solid rgba(255, 255, 255, 0.12);
  border-radius: 14px;
  padding: 20px;
  color: #ffffff;
}

.cart-modal-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 14px;
}

.cart-modal-header h3 {
  margin: 0;
  font-size: 17px;
}

.cart-close {
  background: transparent;
  border: none;
  color: #9ca3af;
  font-size: 18px;
  cursor: pointer;
}

.cart-empty {
  color: #9ca3af;
  font-size: 13px;
  padding: 18px 0;
}

.cart-items {
  display: flex;
  flex-direction: column;
  gap: 10px;
  max-height: 280px;
  overflow-y: auto;
  margin-bottom: 14px;
}

.cart-row {
  display: flex;
  align-items: center;
  gap: 10px;
  background: #121316;
  border: 1px solid rgba(255, 255, 255, 0.06);
  border-radius: 10px;
  padding: 8px;
}

.cart-thumb {
  width: 42px;
  height: 58px;
  object-fit: cover;
  border-radius: 6px;
}

.cart-row-info {
  flex: 1;
  min-width: 0;
}

.cart-row-title {
  font-size: 13px;
  font-weight: 700;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.cart-row-price {
  font-size: 12px;
  color: #a78bfa;
}

.cart-row-actions {
  display: flex;
  align-items: center;
  gap: 5px;
}

.qty-btn,
.del-btn {
  border: none;
  border-radius: 6px;
  cursor: pointer;
  font-size: 12px;
  font-weight: 700;
}

.qty-btn {
  width: 24px;
  height: 24px;
  background: #272a34;
  color: #ffffff;
}

.qty-num {
  min-width: 18px;
  text-align: center;
  font-size: 12px;
}

.del-btn {
  padding: 4px 8px;
  background: rgba(239, 68, 68, 0.2);
  color: #fca5a5;
}

.cart-modal-footer {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  border-top: 1px solid rgba(255, 255, 255, 0.08);
  padding-top: 14px;
}

.cart-total {
  display: flex;
  flex-direction: column;
  font-size: 12px;
  color: #9ca3af;
}

.cart-total strong {
  font-size: 16px;
  color: #ffffff;
}

.shipping-form {
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.shipping-input {
  width: 100%;
  box-sizing: border-box;
  padding: 9px 12px;
  border-radius: 8px;
  border: 1px solid rgba(255, 255, 255, 0.14);
  background: #121316;
  color: #ffffff;
  font-size: 13px;
}

.order-success {
  color: #86efac;
  background: rgba(22, 163, 74, 0.16);
  border: 1px solid rgba(34, 197, 94, 0.35);
  border-radius: 8px;
  padding: 8px 12px;
  font-size: 12px;
  margin-bottom: 10px;
}

.order-error {
  color: #fca5a5;
  background: rgba(239, 68, 68, 0.16);
  border: 1px solid rgba(239, 68, 68, 0.35);
  border-radius: 8px;
  padding: 8px 12px;
  font-size: 12px;
}

.empty-state {
  color: #9ca3af;
  text-align: center;
  padding: 40px 0;
}

@media (max-width: 1024px) {
  .trending-grid {
    grid-template-columns: repeat(3, 1fr);
  }
  .comment-form-grid {
    grid-template-columns: 1fr;
  }
}

@media (max-width: 640px) {
  .trending-grid {
    grid-template-columns: repeat(2, 1fr);
  }
  .hero-content {
    padding: 24px 20px;
  }
}
</style>