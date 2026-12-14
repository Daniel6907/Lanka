<script setup lang="ts">
const props = withDefaults(defineProps<{ name?: string, src?: string | null, size?: number }>(), { name: '?', src: null, size: 38 })
const initials = computed(() => props.name.split(/\s+/).map(w => w[0]).join('').slice(0, 2).toUpperCase())
</script>

<template>
  <img v-if="src" :src="src" :alt="name" class="ava" :style="{ width: size + 'px', height: size + 'px' }" referrerpolicy="no-referrer">
  <span v-else class="ava fallback" :style="{ width: size + 'px', height: size + 'px', fontSize: size / 2.6 + 'px' }" aria-hidden="true">{{ initials }}</span>
</template>

<style scoped>
.ava { border-radius: 50%; flex-shrink: 0; object-fit: cover; }
.fallback { background: #fde8e9; color: var(--red-dark); display: inline-grid; place-items: center; font-weight: 700; }
</style>
