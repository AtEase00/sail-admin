<script setup lang="ts">
import type { HTMLAttributes } from 'vue'
import { Eye, EyeOff } from '@lucide/vue'
import { useVModel } from '@vueuse/core'
import { computed, ref, useAttrs, useId } from 'vue'
import { cn } from '@/lib/utils'

defineOptions({ inheritAttrs: false })

const props = withDefaults(defineProps<{
  id?: string
  label: string
  modelValue?: string | number
  defaultValue?: string | number
  type?: string
  class?: HTMLAttributes['class']
}>(), { type: 'text' })
const emits = defineEmits<{ (e: 'update:modelValue', value: string | number): void }>()
const attrs = useAttrs()
const generatedId = useId()
const inputId = computed(() => props.id ?? generatedId)
const visible = ref(false)
const disabled = computed(() => attrs.disabled !== undefined && attrs.disabled !== false)
const model = useVModel(props, 'modelValue', emits, { passive: true, defaultValue: props.defaultValue })
</script>

<template>
  <div
    data-slot="floating-input"
    :data-filled="model !== undefined && model !== null && String(model).length > 0"
    :data-disabled="disabled"
    :class="cn('floating-input sail-form-field', props.class)"
  >
    <input
      :id="inputId"
      v-bind="attrs"
      v-model="model"
      :type="type === 'password' && visible ? 'text' : type"
      placeholder=" "
      :class="{ 'has-toggle': type === 'password' }"
    >
    <label :for="inputId">{{ label }}</label>
    <fieldset aria-hidden="true">
      <legend><span>{{ label }}</span></legend>
    </fieldset>
    <button
      v-if="type === 'password'"
      type="button"
      :disabled="disabled"
      :aria-label="visible ? '隐藏密码' : '显示密码'"
      :aria-pressed="visible"
      class="password-toggle"
      @click="visible = !visible"
    >
      <component :is="visible ? EyeOff : Eye" aria-hidden="true" class="size-4" />
    </button>
  </div>
</template>

<style scoped>
.floating-input {
  position: relative;
  width: 100%;
  height: 56px;
  color: var(--foreground);
}
.floating-input input {
  width: 100%;
  height: 100%;
  min-width: 0;
  border: 0;
  border-radius: 8px;
  outline: none;
  background: transparent;
  padding: 0 14px;
  color: inherit;
  font: inherit;
  font-size: 14px;
  box-shadow: none;
}
.floating-input input.has-toggle {
  padding-right: 46px;
}
.floating-input label {
  position: absolute;
  top: 50%;
  left: 14px;
  max-width: calc(100% - 28px);
  overflow: hidden;
  color: var(--control-placeholder);
  font-size: 14px;
  line-height: 18px;
  text-overflow: ellipsis;
  white-space: nowrap;
  transform: translateY(-50%);
  transform-origin: left center;
  pointer-events: none;
  transition: top 180ms ease, transform 180ms ease, color 180ms ease;
}
.floating-input:has(.has-toggle) label {
  max-width: calc(100% - 60px);
}
.floating-input fieldset {
  position: absolute;
  inset: -9px 0 0;
  min-width: 0;
  margin: 0;
  border: 1px solid var(--control-border);
  border-radius: 8px;
  padding: 0 10px;
  pointer-events: none;
  transition: border-color 180ms ease, border-width 180ms ease;
}
.floating-input legend {
  width: auto;
  max-width: 0.01px;
  height: 18px;
  overflow: hidden;
  padding: 0;
  font-size: 12px;
  line-height: 18px;
  white-space: nowrap;
  visibility: hidden;
  transition: max-width 180ms ease;
}
.floating-input legend span {
  display: inline-block;
  padding: 0 4px;
}
.floating-input:is(:focus-within, [data-filled='true'], :has(input:not(:placeholder-shown))) label {
  top: 0;
  color: var(--foreground);
  transform: translateY(-50%) scale(0.857143);
}
.floating-input:is(:focus-within, [data-filled='true'], :has(input:not(:placeholder-shown))) legend {
  max-width: 100%;
}
.floating-input:is(:focus-within, [data-filled='true'], :has(input:not(:placeholder-shown))) fieldset {
  border-color: var(--foreground);
}
.floating-input:focus-within fieldset {
  border-width: 2px;
}
.floating-input:has(input[aria-invalid='true']) fieldset {
  border-color: var(--destructive);
}
.floating-input[data-disabled='true'] {
  opacity: 0.5;
}
.floating-input[data-disabled='true'] input {
  cursor: not-allowed;
}
.password-toggle {
  position: absolute;
  top: 50%;
  right: 10px;
  display: grid;
  place-items: center;
  width: 28px;
  height: 28px;
  border-radius: 4px;
  color: var(--muted-foreground);
  transform: translateY(-50%);
}
.password-toggle:hover {
  color: var(--foreground);
}
.password-toggle:focus-visible {
  outline: 2px solid var(--foreground);
  outline-offset: 2px;
}
@media (prefers-reduced-motion: reduce) {
  .floating-input :is(label, legend, fieldset) {
    transition: none;
  }
}
</style>
