<script setup>
import { ref, computed, onMounted } from 'vue'
import Navbar from './components/navbar.vue'

const API_URL = 'https://dns-komik-api.toko-komik-kalcer.workers.dev/api/comics'
const DEFAULT_TAB = 'Populer'

const comics = ref([])
const isLoading = ref(true)
const errorMessage = ref('')
const searchQuery = ref('')
const selectedGenre = ref(DEFAULT_TAB)

onMounted(async () => {
  try {
    const response = await fetch(API_URL)
    if (!response.ok) {
      throw new Error(`Gagal memuat data (${response.status})`)
    }
    const data = await response.json()
    comics.value = Array.isArray(data) ? data : []
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : 'Terjadi kesalahan saat mengambil data komik.'
  } finally {
    isLoading.value = false
  }
})

const genres = computed(() => {
  const uniqueGenres = [
    ...new Set(comics.value.map((comic) => (comic.genre || '').trim()).filter(Boolean))
  ]
  return [DEFAULT_TAB, ...uniqueGenres]
})

const filteredComics = computed(() => {
  const keyword = searchQuery.value.trim().toLowerCase()
  const isDefaultHome = selectedGenre.value === DEFAULT_TAB && !keyword

  return comics.value.filter((comic) => {
    const cleanGenre = (comic.genre || '').trim()

    if (isDefaultHome) {
      return Number(comic.is_popular) === 1
    }

    const matchGenre =
      selectedGenre.value === DEFAULT_TAB || cleanGenre === selectedGenre.value

    const matchSearch =
      !keyword ||
      (comic.title || '').toLowerCase().includes(keyword) ||
      cleanGenre.toLowerCase().includes(keyword)

    return matchGenre && matchSearch
  })
})
</script>

<template>
  <Navbar />

  <main class="home">
    <section class="recommendations">
      <div class="filter-bar">
        <input
          v-model="searchQuery"
          type="text"
          class="search-input"
          placeholder="Cari judul atau genre komik..."
        />

        <div class="genre-list">
          <button
            v-for="genre in genres"
            :key="genre"
            type="button"
            class="genre-btn"
            :class="{ active: selectedGenre === genre }"
            @click="selectedGenre = genre"
          >
            {{ genre }}
          </button>
        </div>
      </div>

      <p v-if="isLoading" class="empty-state">
        Memuat daftar komik dari database...
      </p>

      <p v-else-if="errorMessage" class="empty-state">
        {{ errorMessage }}
      </p>

      <div v-else-if="filteredComics.length > 0" class="comic-grid">
        <article
          class="comic-card"
          v-for="comic in filteredComics"
          :key="comic.id"
        >
          <img :src="comic.image" :alt="comic.title" />

          <div class="comic-info">
            <h3>{{ comic.title }}</h3>
            <p>{{ comic.genre }}</p>
            <strong>{{ comic.price }}</strong>
            <button type="button">Lihat Komik</button>
          </div>
        </article>
      </div>

      <p v-else class="empty-state">
        Komik tidak ditemukan untuk pencarian atau genre tersebut.
      </p>
    </section>
  </main>
</template>

<style scoped>
.home {
  max-width: 1200px;
  margin: 0 auto;
  padding: 36px 24px 60px;
}

.filter-bar {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 14px;
  margin-bottom: 24px;
}

.search-input {
  flex: 1 1 260px;
  max-width: 360px;
  padding: 10px 14px;
  border: 1px solid #d5d5d5;
  border-radius: 8px;
  font-size: 14px;
  background: white;
}

.genre-list {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

.genre-btn {
  padding: 8px 14px;
  border-radius: 999px;
  border: 1px solid #ddd;
  background: white;
  color: #444;
  font-size: 13px;
  cursor: pointer;
  transition: all 0.2s;
}

.genre-btn:hover {
  border-color: var(--primary);
  color: var(--primary);
}

.genre-btn.active {
  background: var(--primary);
  border-color: var(--primary);
  color: white;
}

.comic-grid {
  display: grid;
  grid-template-columns: repeat(5, 1fr);
  gap: 16px;
}

.comic-card {
  background: white;
  border-radius: 12px;
  overflow: hidden;
  box-shadow: 0 3px 15px rgba(0, 0, 0, 0.07);
  transition: transform 0.2s;
}

.comic-card:hover {
  transform: translateY(-5px);
}

.comic-card img {
  width: 78%;
  aspect-ratio: 2 / 3;
  height: auto;
  margin: 16px auto 0;
  border-radius: 6px;
  object-fit: cover;
  display: block;
}

.comic-info {
  padding: 16px;
}

.comic-info h3 {
  font-size: 17px;
  margin-bottom: 6px;
}

.comic-info p {
  color: #777;
  font-size: 13px;
  margin-bottom: 12px;
}

.comic-info strong {
  display: block;
  color: var(--primary);
  margin-bottom: 14px;
}

.comic-info button {
  width: 100%;
  background: var(--primary);
  color: white;
  padding: 11px;
  border-radius: 7px;
}

.empty-state {
  color: #777;
  padding: 24px 0;
}

@media (max-width: 768px) {
  .comic-grid {
    grid-template-columns: repeat(2, 1fr);
    gap: 14px;
  }

  .comic-card img {
    width: 85%;
    height: auto;
  }
}
</style>