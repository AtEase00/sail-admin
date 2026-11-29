<script setup lang="ts">
/** 富文本等自定义控件的字段反馈，统一文字样式与读屏通知。 */
defineProps<{ id: string, message?: string }>()
</script>

<template>
  <span v-if="message" :id="id" class="sail-field-error" aria-live="polite">{{ message }}</span>
</template>

<style src="./field-error.css" />
