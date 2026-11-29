<script setup lang="ts">
import type { HTMLAttributes } from "vue"
import { cn } from "@/lib/utils"

defineOptions({ inheritAttrs: false })

const props = withDefaults(defineProps<{
  /** 未指定时继承系统的斑马纹设置。 */
  striped?: boolean
  class?: HTMLAttributes["class"]
}>(), { striped: undefined })
</script>

<template>
  <div data-slot="table-container" class="relative w-full overflow-auto">
    <table v-bind="$attrs" data-slot="table" :data-striped="props.striped" :class="cn('w-full caption-bottom text-sm', props.class)">
      <slot />
    </table>
  </div>
</template>
