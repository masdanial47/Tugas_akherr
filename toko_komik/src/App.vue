
<script setup>
import Navbar from './components/navbar.vue'

const comics = [
  {
  id: 1,
  title: 'One Piece',
  genre: 'Petualangan',
  price: 'Rp35.000',
  image: 'https://i.pinimg.com/1200x/49/6e/a5/496ea51f94033194fd2dd53ce74b44bb.jpg'
},
  {
    id: 2,
    title: 'Naruto',
    genre: 'Action',
    price: 'Rp32.000',
    image: 'https://i.pinimg.com/1200x/43/9d/88/439d8808563f82a7be5efadcc0e5a874.jpg'
  },
  {
    id: 3,
    title: 'Demon Slayer',
    genre: 'Fantasy',
    price: 'Rp38.000',
    image: 'https://i.pinimg.com/736x/3d/c9/51/3dc951374e25f99dff8b924b36994fe0.jpg'
  },
  {
    id: 4,
    title: 'Jujutsu Kaisen',
    genre: 'Action',
    price: 'Rp35.000',
    image: 'https://i.pinimg.com/736x/6f/37/e0/6f37e01602834ccc23eec714d32978b1.jpg'
  }
]
</script>

<template>
  <Navbar />

  <main class="home">
    <section class="welcome">
      <h1>Selamat Datang di DNS Komik</h1>
      <p>Temukan komik favoritmu di sini.</p>
    </section>

    <section class="recommendations">
      <div class="section-heading">
        <div>
          <h2>Rekomendasi Komik Terpopuler</h2>
          <p>Pilihan komik terbaik untuk kamu!</p>
        </div>
      </div>

      <div class="comic-grid">
        <article
          class="comic-card"
          v-for="comic in comics"
          :key="comic.id"
        >
          <img :src="comic.image" :alt="comic.title" />

          <div class="comic-info">
            <h3>{{ comic.title }}</h3>
            <p>{{ comic.genre }}</p>
            <strong>{{ comic.price }}</strong>
            <button>Lihat Komik</button>
          </div>
        </article>
      </div>
    </section>
  </main>
</template>

<style scoped>
.home {
  max-width: 1200px;
  margin: 0 auto;
  padding: 60px 24px;
}

.welcome {
  margin-bottom: 55px;
}

.welcome h1 {
  color: var(--primary);
  font-size: 34px;
  margin-bottom: 12px;
}

.welcome p {
  color: #666;
}

.section-heading {
  margin-bottom: 25px;
}

.section-heading h2 {
  font-size: 26px;
  margin-bottom: 8px;
}

.section-heading p {
  color: #777;
}

.comic-grid {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 24px;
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
  width: 100%;
  height: 260px;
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

@media (max-width: 768px) {
  .comic-grid {
    grid-template-columns: repeat(2, 1fr);
    gap: 14px;
  }

  .comic-card img {
    height: 210px;
  }

  .welcome h1 {
    font-size: 26px;
  }
}
</style>
