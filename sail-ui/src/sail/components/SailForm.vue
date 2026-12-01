<script setup lang="ts">
import { nextTick, onBeforeUnmount, onDeactivated, ref, useId, watch } from 'vue'

/** 字段规则由业务提供，提示、聚焦和无障碍关联由公共表单统一管理。 */
const props = withDefaults(defineProps<{ errors?: Record<string, string> }>(), { errors: () => ({}) })
type Field = HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement
const form = ref<HTMLFormElement>()
const prefix = useId()
const invalidFields = new Map<Field, { control: HTMLElement, message: HTMLElement }>()
const customFields = new Set<Field>()
let reporting = false
let focusTimer: ReturnType<typeof setTimeout> | undefined
let sequence = 0

/** 原生选择器隐藏时，将错误和焦点关联到可见触发器。 */
function getControl(field: Field) {
  return field instanceof HTMLSelectElement ? field.parentElement?.querySelector<HTMLElement>('[role=combobox]') ?? field : field
}

/** 原生校验错误叠加在字段下方，不参与表单布局计算。 */
function showError(input: Field) {
  const control = getControl(input)
  let feedback = invalidFields.get(input)
  if (!feedback) {
    const message = document.createElement('span')
    message.id = `${prefix}-error-${++sequence}`
    message.className = 'sail-field-error-overlay'
    message.setAttribute('aria-live', 'polite')
    const anchor = control.closest('[data-password-input]') ?? control
    const field = anchor.closest('.sail-form-field') ?? anchor.parentElement
    field?.classList.add('sail-form-field')
    // 保持控件为原来的末尾元素，避免 space-y 因新增提示而增加字段高度。
    anchor.before(message)
    feedback = { control, message }
    invalidFields.set(input, feedback)
    control.setAttribute('aria-describedby', [control.getAttribute('aria-describedby'), message.id].filter(Boolean).join(' '))
  }
  control.setAttribute('aria-invalid', 'true')
  const state = input.validity
  const field = input as HTMLInputElement
  feedback.message.textContent = state.customError ? input.validationMessage : state.valueMissing ? '请填写或选择此项' : state.typeMismatch ? '格式不正确' : state.tooShort ? `至少 ${field.minLength} 个字符` : state.tooLong ? `最多 ${field.maxLength} 个字符` : state.rangeUnderflow ? `不能小于 ${field.min}` : state.rangeOverflow ? `不能大于 ${field.max}` : state.stepMismatch ? '请输入符合步长的数值' : '输入格式不正确'
  feedback.message.title = feedback.message.textContent
}

/** 取消浏览器气泡，全部错误就地展示，一轮校验只聚焦第一个错误。 */
function invalid(event: Event) {
  const input = event.target as Field
  event.preventDefault()
  showError(input)
  if (reporting)
    return
  reporting = true
  // 浏览器可能在各 invalid 事件之间刷新微任务，延迟到本轮约束检查结束再聚焦。
  focusTimer = setTimeout(() => {
    if (input.isConnected)
      getControl(input).focus()
    reporting = false
  }, 0)
}
/** 只移除当前错误关联，保留原有帮助文字。 */
function clear(input: Field) {
  const feedback = invalidFields.get(input)
  if (!feedback)
    return
  const descriptions = feedback.control.getAttribute('aria-describedby')?.split(/\s+/).filter(id => id !== feedback.message.id) ?? []
  if (descriptions.length)
    feedback.control.setAttribute('aria-describedby', descriptions.join(' '))
  else
    feedback.control.removeAttribute('aria-describedby')
  feedback.control.removeAttribute('aria-invalid')
  feedback.message.remove()
  invalidFields.delete(input)
}
/** 输入和跨字段规则更新完成后，同步清除或更新已显示的错误。 */
async function updated() {
  await nextTick()
  for (const input of invalidFields.keys()) {
    if (!input.isConnected || input.validity.valid)
      clear(input)
    else
      showError(input)
  }
}
/** 按字段 id 或 name 绑定业务错误，取消规则时释放原生校验状态。 */
watch([form, () => props.errors], () => {
  for (const field of customFields)
    field.setCustomValidity('')
  customFields.clear()
  for (const field of form.value?.querySelectorAll<Field>('input, select, textarea') ?? []) {
    const reason = props.errors[field.id] ?? props.errors[field.name]
    if (reason) {
      field.setCustomValidity(reason)
      customFields.add(field)
    }
  }
  void updated()
}, { deep: true, flush: 'post' })
/** 程序触发的提交同样进行校验，避免绕过原生约束。 */
function submit(event: Event) {
  if (!form.value?.checkValidity()) {
    event.preventDefault()
    event.stopImmediatePropagation()
  }
}
/** 重置及离开缓存页后清除反馈，避免重新进入时残留红色错误。 */
function reset() {
  clearTimeout(focusTimer)
  reporting = false
  for (const field of invalidFields.keys())
    clear(field)
}
onDeactivated(reset)
onBeforeUnmount(reset)
</script>

<template>
  <form ref="form" class="sail-form" @submit.capture="submit" @invalid.capture="invalid" @input="updated" @change="updated" @reset="reset">
    <slot />
  </form>
</template>

<style src="./field-error.css" />
