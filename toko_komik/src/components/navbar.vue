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
      <a
        href="#beranda"
        class="logo"
        @click.prevent="emit('change-section', 'beranda')"
      >
        <img
          src="/logo.png"
          alt="Danskomik"
          class="logo-img"
          style="height: 120px; width: auto; max-height: 120px; object-fit: contain; display: block;"
        />
      </a>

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
  </nav>
</template>

<style scoped>
.navbar {
  background: #14161b;
  padding: 12px 0;
  border-bottom: 1px solid rgba(255, 255, 255, 0.08);
}

.container {
  max-width: 1280px;
  margin: 0 auto;
  padding: 0 24px;
}

.navbar-content {
  display: flex;
  align-items: center;
  gap: 28px;
}

.logo {
  display: inline-flex;
  align-items: center;
  text-decoration: none;
  flex-shrink: 0;
}

.logo-img {
  height: 44px;
  width: auto;
  max-height: 44px;
  border-radius: 8px;
  object-fit: contain;
  display: block;
}

.nav-menu {
  display: flex;
  align-items: center;
  gap: 24px;
  margin-left: auto;
}

.nav-menu a {
  color: #d1d5db;
  font-size: 25px;
  font-weight: 500;
  text-decoration: none;
  transition: color 0.2s ease;
}

.nav-menu a:hover,
.nav-menu a.active {
  color: #ffffff;
  font-weight: 600;
}

.nav-actions {
  margin-left: auto;
}

.cart-button {
  background: #6d28d9;
  color: #ffffff;
  padding: 15px 25px;
  border: none;
  border-radius: 8px;
  font-size: 19px;
  font-weight: 600;
  cursor: pointer;
}

.cart-button:hover {
  background: #5b21b6;
}
</style>