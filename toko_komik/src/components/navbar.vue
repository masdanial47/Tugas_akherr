<script setup>
defineProps({
  activeSection: {
    type: String,
    default: 'beranda'
  },
  cartCount: {
    type: Number,
    default: 0
  }
})

const emit = defineEmits(['change-section', 'open-cart'])
</script>

<template>
  <nav class="navbar">
    <div class="container navbar-content">
      <div class="nav-top">
        <a
          href="#beranda"
          class="logo"
          @click.prevent="emit('change-section', 'beranda')"
        >
          <img
            src="/logo.png"
            alt="Danskomik"
            class="logo-img"
          />
        </a>

        <div class="nav-actions">
          <button
            type="button"
            class="cart-button"
            @click="emit('open-cart')"
          >
            🛒 Keranjang<span v-if="cartCount > 0"> ({{ cartCount }})</span>
          </button>
        </div>
      </div>

      <div class="nav-menu">
        <a
          href="#beranda"
          :class="{ active: activeSection === 'beranda' }"
          @click.prevent="emit('change-section', 'beranda')"
        >
          Beranda
        </a>
        <a
          href="#katalog"
          :class="{ active: activeSection === 'katalog' }"
          @click.prevent="emit('change-section', 'katalog')"
        >
          Katalog
        </a>
        <a
          href="#rekomendasi"
          :class="{ active: activeSection === 'rekomendasi' }"
          @click.prevent="emit('change-section', 'rekomendasi')"
        >
          Rekomendasi
        </a>
        <a
          href="#komentar"
          :class="{ active: activeSection === 'komentar' }"
          @click.prevent="emit('change-section', 'komentar')"
        >
          Komentar
        </a>
      </div>
    </div>
  </nav>
</template>

<style scoped>
.navbar {
  width: 100%;
  max-width: 100%;
  background: #14161b;
  padding: 10px 0;
  border-bottom: 1px solid rgba(255, 255, 255, 0.08);
  box-sizing: border-box;
}

.container {
  width: 100%;
  max-width: 1280px;
  margin: 0 auto;
  padding: 0 16px;
  box-sizing: border-box;
}

.navbar-content {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 12px 18px;
  min-width: 0;
}

.nav-top {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  flex: 1 1 auto;
  min-width: 0;
}

.logo {
  display: inline-flex;
  align-items: center;
  text-decoration: none;
  flex-shrink: 0;
  min-width: 0;
}

.logo-img {
  height: 44px;
  width: auto;
  max-width: 150px;
  border-radius: 8px;
  object-fit: contain;
  display: block;
}

.nav-menu {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 8px 18px;
  min-width: 0;
}

.nav-menu a {
  color: #d1d5db;
  font-size: 16px;
  font-weight: 500;
  text-decoration: none;
  white-space: nowrap;
  transition: color 0.2s ease;
}

.nav-menu a:hover,
.nav-menu a.active {
  color: #ffffff;
  font-weight: 600;
}

.nav-actions {
  display: flex;
  align-items: center;
  flex-shrink: 0;
}

.cart-button {
  background: #6d28d9;
  color: #ffffff;
  padding: 9px 14px;
  border: none;
  border-radius: 8px;
  font-size: 14px;
  font-weight: 600;
  white-space: nowrap;
  cursor: pointer;
}

.cart-button:hover {
  background: #5b21b6;
}

@media (max-width: 640px) {
  .container {
    padding: 0 12px;
  }

  .navbar-content {
    flex-direction: column;
    align-items: stretch;
    gap: 10px;
  }

  .nav-top {
    width: 100%;
  }

  .logo-img {
    height: 36px;
    max-width: 132px;
  }

  .cart-button {
    padding: 7px 11px;
    font-size: 13px;
  }

  .nav-menu {
    width: 100%;
    flex-wrap: nowrap;
    overflow-x: auto;
    -webkit-overflow-scrolling: touch;
    scrollbar-width: none;
    gap: 6px;
    padding-bottom: 2px;
  }

  .nav-menu::-webkit-scrollbar {
    display: none;
  }

  .nav-menu a {
    font-size: 13px;
    padding: 6px 10px;
    border-radius: 999px;
    background: rgba(255, 255, 255, 0.06);
  }

  .nav-menu a.active {
    background: #6d28d9;
  }
}
</style>