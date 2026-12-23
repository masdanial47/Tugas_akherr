<script setup>
import { ref } from 'vue'

const emit = defineEmits(['login-success'])

const USERS_API = 'https://dns-komik-api.toko-komik-kalcer.workers.dev/api/users'

// 'choose' | 'existing' | 'register'
const step = ref('choose')

const existingUsers = ref([])
const selectedUserId = ref('')
const isLoadingUsers = ref(false)

const name = ref('')
const email = ref('')
const phone = ref('')

const isSubmitting = ref(false)
const errorMsg = ref('')

const loadExistingUsers = async () => {
  isLoadingUsers.value = true
  errorMsg.value = ''
  try {
    const res = await fetch(USERS_API)
    if (!res.ok) throw new Error('Gagal memuat daftar akun dari Cloudflare.')
    const data = await res.json()
    existingUsers.value = Array.isArray(data) ? data : []
    if (existingUsers.value.length > 0) {
      selectedUserId.value = existingUsers.value[0].id
    }
  } catch (err) {
    errorMsg.value = err instanceof Error ? err.message : 'Terjadi kesalahan.'
  } finally {
    isLoadingUsers.value = false
  }
}

const openExistingMode = () => {
  step.value = 'existing'
  loadExistingUsers()
}

const handleExistingLogin = async () => {
  const chosenUser = existingUsers.value.find((u) => u.id === selectedUserId.value)
  if (!chosenUser) {
    errorMsg.value = 'Pilih salah satu akun terlebih dahulu.'
    return
  }

  isSubmitting.value = true
  errorMsg.value = ''
  try {
    const res = await fetch(USERS_API, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        name: chosenUser.name,
        email: chosenUser.email,
        phone: chosenUser.phone
      })
    })
    if (!res.ok) throw new Error('Gagal mengirim data akun ke Cloudflare.')

    localStorage.setItem('komik_logged_in', 'true')
    localStorage.setItem('komik_user', JSON.stringify(chosenUser))
    emit('login-success', chosenUser)
  } catch (err) {
    errorMsg.value = err instanceof Error ? err.message : 'Gagal masuk.'
  } finally {
    isSubmitting.value = false
  }
}

const handleRegisterSubmit = async () => {
  isSubmitting.value = true
  errorMsg.value = ''

  const payload = {
    name: name.value.trim(),
    email: email.value.trim(),
    phone: phone.value.trim()
  }

  try {
    const res = await fetch(USERS_API, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload)
    })
    if (!res.ok) throw new Error('Gagal menyimpan akun baru ke Cloudflare.')

    localStorage.setItem('komik_logged_in', 'true')
    localStorage.setItem('komik_user', JSON.stringify(payload))
    emit('login-success', payload)
  } catch (err) {
    errorMsg.value = err instanceof Error ? err.message : 'Gagal mendaftar.'
  } finally {
    isSubmitting.value = false
  }
}
</script>

<template>
  <div class="login-wrapper">
    <div class="login-stack">
      <div class="above-card-logo">
        <img src="/logo.png" alt="Logo" class="brand-logo" />
      </div>

      <div class="login-card">
        <h2>Toko Komik</h2>

        <div v-if="step === 'choose'" class="choice-box">
          <p class="subtitle">Apakah kamu sudah punya akun?</p>
          <button type="button" class="primary-btn" @click="openExistingMode">
            Sudah punya akun
          </button>
          <button type="button" class="secondary-btn" @click="step = 'register'">
            Belum punya akun
          </button>
        </div>

        <form v-else-if="step === 'existing'" @submit.prevent="handleExistingLogin">
          <p class="subtitle">Pilih akun yang sudah ada:</p>

          <p v-if="isLoadingUsers" class="info-text">Memuat daftar akun...</p>

          <div v-else-if="existingUsers.length > 0" class="user-list">
            <label v-for="user in existingUsers" :key="user.id" class="user-item">
              <input type="radio" :value="user.id" v-model="selectedUserId" />
              <div>
                <strong>{{ user.name }}</strong>
                <small>{{ user.email }} • {{ user.phone }}</small>
              </div>
            </label>
          </div>

          <p v-else class="info-text">Belum ada akun di database.</p>

          <p v-if="errorMsg" class="error-text">{{ errorMsg }}</p>

          <button
            type="submit"
            class="primary-btn"
            :disabled="isSubmitting || existingUsers.length === 0"
          >
            {{ isSubmitting ? 'Mengirim ke Cloudflare...' : 'Masuk' }}
          </button>

          <button type="button" class="link-btn" @click="step = 'choose'">
            Kembali
          </button>
        </form>

        <form v-else @submit.prevent="handleRegisterSubmit">
          <p class="subtitle">Buat akun baru:</p>

          <div class="field">
            <label for="name">Nama</label>
            <input id="name" v-model="name" type="text" placeholder="Nama lengkap" required />
          </div>

          <div class="field">
            <label for="email">Email</label>
            <input id="email" v-model="email" type="email" placeholder="nama@email.com" required />
          </div>

          <div class="field">
            <label for="phone">No HP</label>
            <input id="phone" v-model="phone" type="tel" placeholder="08xxxxxxxxxx" required />
          </div>

          <p v-if="errorMsg" class="error-text">{{ errorMsg }}</p>

          <button type="submit" class="primary-btn" :disabled="isSubmitting">
            {{ isSubmitting ? 'Mengirim ke Cloudflare...' : 'Simpan & Masuk' }}
          </button>

          <button type="button" class="link-btn" @click="step = 'choose'">
            Kembali
          </button>
        </form>
      </div>
    </div>
  </div>
</template>

<style scoped>
.login-wrapper {
  min-height: 100vh;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 24px 20px;
  background: #121316;
  color: #ffffff;
  box-sizing: border-box;
}

.login-stack {
  width: 100%;
  max-width: 400px;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 16px;
}

.above-card-logo {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 100%;
}

.brand-logo {
  width: auto !important;
  max-width: 300px !important;
  max-height: 150px !important;
  height: auto !important;
  object-fit: contain;
  display: block;
}

.login-card {
  width: 100%;
  background: #1a1c22;
  border: 1px solid rgba(255, 255, 255, 0.08);
  padding: 28px 24px;
  border-radius: 14px;
  box-shadow: 0 12px 32px rgba(0, 0, 0, 0.45);
  box-sizing: border-box;
}

h2 {
  margin: 0 0 6px;
  font-size: 22px;
  font-weight: 800;
  color: #ffffff;
}

.subtitle {
  color: #9ca3af;
  font-size: 14px;
  margin: 0 0 18px;
}

.choice-box {
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.user-list {
  display: flex;
  flex-direction: column;
  gap: 8px;
  margin-bottom: 16px;
}

.user-item {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 10px 12px;
  border: 1px solid rgba(255, 255, 255, 0.12);
  background: #121316;
  border-radius: 8px;
  cursor: pointer;
}

.user-item:hover {
  border-color: rgba(79, 70, 229, 0.65);
}

.user-item strong {
  display: block;
  font-size: 14px;
  color: #ffffff;
}

.user-item small {
  color: #9ca3af;
  font-size: 12px;
}

.field {
  margin-bottom: 14px;
}

.field label {
  display: block;
  font-size: 13px;
  margin-bottom: 6px;
  color: #d1d5db;
}

.field input {
  width: 100%;
  padding: 10px 12px;
  border: 1px solid rgba(255, 255, 255, 0.14);
  background: #121316;
  color: #ffffff;
  border-radius: 8px;
  font-size: 14px;
  box-sizing: border-box;
}

.field input::placeholder {
  color: #6b7280;
}

.primary-btn {
  width: 100%;
  padding: 11px;
  border: none;
  border-radius: 8px;
  background: #4f46e5;
  color: #ffffff;
  font-size: 14px;
  font-weight: 700;
  cursor: pointer;
}

.primary-btn:hover:not(:disabled) {
  background: #4338ca;
}

.primary-btn:disabled {
  opacity: 0.6;
  cursor: not-allowed;
}

.secondary-btn {
  width: 100%;
  padding: 11px;
  border: 1px solid rgba(139, 92, 246, 0.65);
  border-radius: 8px;
  background: transparent;
  color: #c4b5fd;
  font-size: 14px;
  font-weight: 600;
  cursor: pointer;
}

.secondary-btn:hover {
  background: rgba(79, 70, 229, 0.14);
}

.link-btn {
  width: 100%;
  margin-top: 10px;
  padding: 8px;
  border: none;
  background: transparent;
  color: #9ca3af;
  font-size: 13px;
  cursor: pointer;
}

.link-btn:hover {
  color: #ffffff;
}

.info-text {
  color: #9ca3af;
  font-size: 13px;
  margin-bottom: 14px;
}

.error-text {
  color: #fca5a5;
  font-size: 13px;
  margin-bottom: 12px;
}
</style>