
<template>
  <nav class="navbar">
    <div class="container navbar-content">
      <a href="/" class="logo">
        Dans<span>komik.</span>
      </a>

      <div class="nav-menu">
        <a href="/">Beranda</a>
        <a href="#">Katalog</a>
        <a href="#">Rekomendasi</a>
      </div>

      <div class="nav-actions">
        <button class="cart-button">
          🛒 Keranjang
        </button>
      </div>
    </div>
  </nav>
</template>

<style scoped>
.navbar {
  background: var(--white);
  padding: 18px 0;
  border-bottom: 1px solid #eee;
}

.container {
  max-width: 1200px;
  margin: auto;
  padding: 0 24px;
}

.navbar-content {
  display: flex;
  align-items: center;
  justify-content: space-between;
}

.logo {
  font-size: 24px;
  font-weight: bold;
  color: var(--text);
}

.logo span {
  color: var(--primary);
}

.nav-menu {
  display: flex;
  gap: 30px;
}

.nav-menu a {
  color: var(--text);
  font-size: 14px;
}

.nav-menu a:hover {
  color: var(--primary);
}

.cart-button {
  background: var(--primary);
  color: white;
  padding: 10px 18px;
  border-radius: 8px;
}
</style>

Navbar.vue itu untuk membuat menu navigasi di bagian atas website KomikStore.