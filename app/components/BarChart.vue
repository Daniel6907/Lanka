<script setup lang="ts">
/** Small dependency-free vertical bar chart: one bar per label. */
const props = defineProps<{ data: { label: string, value: number }[], title: string, unit?: string }>()
const max = computed(() => Math.max(1, ...props.data.map(d => d.value)))
const total = computed(() => props.data.reduce((s, d) => s + d.value, 0))
</script>

<template>
  <figure class="chart">
    <figcaption><b>{{ title }}</b> <span class="muted">· разом {{ total }}{{ unit ? ' ' + unit : '' }}</span></figcaption>
    <div class="bars" role="img" :aria-label="`${title}: ${data.map(d => `${d.label} ${d.value}`).join(', ')}`">
      <div v-for="d in data" :key="d.label" class="col" :title="`${d.label}: ${d.value}`">
        <span v-if="d.value" class="v">{{ d.value }}</span>
        <div class="bar" :style="{ height: (d.value / max * 100) + '%' }" />
        <span class="l">{{ d.label }}</span>
      </div>
    </div>
  </figure>
</template>

<style scoped>
.chart { margin: 0; }
figcaption { font-size: 14px; margin-bottom: 8px; }
.bars { display: flex; align-items: flex-end; gap: 4px; height: 160px; padding-bottom: 20px; border-bottom: 1px solid var(--line); }
.col { flex: 1; display: flex; flex-direction: column; justify-content: flex-end; align-items: center; height: 100%; position: relative; }
.bar { width: 100%; max-width: 28px; background: var(--red); border-radius: 4px 4px 0 0; min-height: 2px; }
.v { font-size: 11px; color: var(--muted); }
.l { position: absolute; bottom: -20px; font-size: 10px; color: var(--muted); white-space: nowrap; }
</style>
