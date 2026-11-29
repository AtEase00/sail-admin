<script setup lang="ts">
import { CircleAlert, Inbox, LoaderCircle } from '@lucide/vue'

/** 公共列表状态：空数据仅显示图标，读取中与请求失败保持独立语义。 */
withDefaults(defineProps<{ loading?: boolean, error?: string, label?: string }>(), { label: '暂无数据' })
</script>

<template>
  <div data-list-state class="flex min-h-24 flex-col items-center justify-center gap-3 p-6 text-muted-foreground" role="status" :aria-label="loading ? '正在加载' : error || label">
    <LoaderCircle v-if="loading" aria-hidden="true" class="size-8 animate-spin motion-reduce:animate-none" />
    <template v-else-if="error">
      <CircleAlert aria-hidden="true" class="size-9 stroke-1" />
      <span class="text-sm">加载失败，请重试</span>
    </template>
    <Inbox v-else aria-hidden="true" class="size-12 stroke-1" />
  </div>
</template>
