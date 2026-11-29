<script setup lang="ts">
import { ChevronDown, RotateCcw, Search } from '@lucide/vue'
import { useResizeObserver } from '@vueuse/core'
import { computed, ref } from 'vue'

import type { QueryField } from '@/sail/list-models'

import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'

import DateRangePicker from './DateRangePicker.vue'
import FormSelect from './FormSelect.vue'

const props = withDefaults(defineProps<{ keyword: string, status: string, createdFrom?: string, createdTo?: string, dates?: boolean, placeholder?: string, label?: string, statuses?: { value: string, label: string }[], busy?: boolean, scope?: string, fields?: QueryField[] }>(), { label: '关键词', placeholder: '请输入关键词', fields: () => [] })
const emit = defineEmits<{ 'update:createdFrom': [value: string], 'update:createdTo': [value: string], 'update:keyword': [value: string], 'update:status': [value: string], 'search': [], 'reset': [] }>()
const values = defineModel<Record<string, string>>('values', { default: () => ({}) })
const expanded = ref(true)
const fieldContainer = ref<HTMLElement>()
const width = ref(0)
const layout = ref<HTMLElement>()
const layoutWidth = ref(0)
const toggleContainer = ref<HTMLElement>()
const toggleWidth = ref(0)
// 用实际容器宽度计算每行容量，折叠只隐藏第二行之后的字段。
useResizeObserver(fieldContainer, ([entry]) => {
  width.value = entry?.contentRect.width ?? 0
})
useResizeObserver(layout, ([entry]) => {
  layoutWidth.value = entry?.contentRect.width ?? 0
})
useResizeObserver(toggleContainer, ([entry]) => {
  toggleWidth.value = entry?.contentRect.width ?? 0
})
// 判断是否需要展开时扣除按钮自身的影响，避免临界宽度被按钮挤成两行。
const naturalWidth = computed(() => width.value + (width.value < layoutWidth.value - 1 && toggleContainer.value ? toggleWidth.value + 8 : 0))
const capacity = computed(() => Math.max(1, Math.floor((width.value + 16) / 276)))
const count = computed(() => 1 + props.fields.length + (props.statuses?.length ? 1 : 0) + (props.dates ? 1 : 0))
const overflow = computed(() => width.value > 0 && count.value > Math.max(1, Math.floor((naturalWidth.value + 16) / 276)))
const visible = (index: number) => expanded.value || !overflow.value || index < capacity.value
</script>

<template>
  <form class="rounded-lg border bg-background px-4 py-4" role="search" @submit.prevent="emit('search')">
    <div ref="layout" class="sail-query-layout">
      <div ref="fieldContainer" class="sail-query-fields">
        <label class="flex min-w-0 items-center gap-2"><span class="w-14 shrink-0 text-right text-xs">{{ label }}</span><Input :model-value="keyword" :placeholder="placeholder" class="h-8 min-w-0 text-xs" @update:model-value="emit('update:keyword', String($event))" /></label>
        <template v-for="(field, index) in fields" :key="field.key">
          <label v-if="visible(index + 1)" class="flex min-w-0 items-center gap-2"><span class="w-14 shrink-0 text-right text-xs">{{ field.label }}</span><FormSelect v-if="field.options" v-model="values[field.key]" :options="field.options" :placeholder="`全部${field.label}`" /><Input v-else v-model="values[field.key]" :type="field.numeric ? 'number' : 'text'" :min="field.numeric ? 1 : undefined" :placeholder="field.placeholder ?? `请输入${field.label}`" class="h-8 min-w-0 text-xs" /></label>
        </template>
        <label v-if="statuses?.length && visible(fields.length + 1)" class="flex min-w-0 items-center gap-2"><span class="w-14 shrink-0 text-right text-xs">状态</span><FormSelect :model-value="status" :options="statuses" placeholder="全部状态" @update:model-value="emit('update:status', $event)" /></label>
        <div v-if="dates && visible(count - 1)" class="sail-query-dates flex min-w-0 items-center gap-2">
          <!-- 日期范围统一转换为整日边界，避免遗漏截止日期的数据。 -->
          <span class="w-14 shrink-0 text-right text-xs">创建时间</span><DateRangePicker mode="date" :from="createdFrom" :to="createdTo" @update:from="emit('update:createdFrom', $event)" @update:to="emit('update:createdTo', $event)" />
        </div>
      </div>
      <div class="sail-query-actions flex flex-wrap items-center justify-end gap-2">
        <span v-if="scope" class="mr-auto text-xs text-muted-foreground">{{ scope }}</span><Button type="button" variant="outline" class="h-8 px-3 text-xs" :disabled="busy" @click="emit('reset')">
          <RotateCcw class="size-3.5" />重置
        </Button><Button type="submit" class="h-8 px-3 text-xs" :disabled="busy">
          <Search class="size-3.5" />查询
        </Button><span v-if="overflow" ref="toggleContainer"><Button type="button" variant="ghost" class="h-8 px-2 text-xs" :aria-expanded="expanded" @click="expanded = !expanded">
          {{ expanded ? '收起' : '展开' }}<ChevronDown class="size-3.5" :class="{ 'rotate-180': expanded }" />
        </Button></span>
      </div>
    </div>
  </form>
</template>

<style scoped>
/* 条件区域按容器自适应列数，操作区始终可见，宽屏不固定四列。 */
.sail-query-layout {
  display: flex;
  flex-wrap: wrap;
  gap: 16px;
  align-items: flex-start;
}
.sail-query-fields {
  display: grid;
  flex: 1;
  min-width: min(100%, 260px);
  grid-template-columns: repeat(auto-fit, minmax(min(100%, 260px), 1fr));
  gap: 16px;
}
.sail-query-fields > * {
  max-width: 420px;
}
.sail-query-actions {
  flex-shrink: 0;
  margin-left: auto;
}
@media (max-width: 639px) {
  .sail-query-fields {
    flex-basis: 100%;
  }
  .sail-query-fields > * {
    max-width: none;
  }
}
</style>
