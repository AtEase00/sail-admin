<script setup lang="ts">
import { useId } from 'vue'

import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select'
import ListState from '@/sail/components/ListState.vue'

const props = withDefaults(defineProps<{ id?: string, ariaLabel?: string, modelValue?: string, options: { value: string, label: string }[], placeholder?: string, disabled?: boolean, required?: boolean, name?: string }>(), { placeholder: '请选择' })
const emit = defineEmits<{ 'update:modelValue': [value: string] }>()
// Reka 仅为具名字段生成原生选择器；稳定组件标识使必选校验无需业务补写 name。
const fieldName = useId()
/** 空值使用独立选项标识，避免选择器保留值限制；业务层仍收到空字符串。 */
function change(value: unknown) {
  emit('update:modelValue', value === undefined || value === '__sail_empty__' ? '' : String(value))
}
</script>

<template>
  <Select :model-value="modelValue || (required ? undefined : '__sail_empty__')" :disabled="disabled" :required="required" :name="name ?? id ?? fieldName" @update:model-value="change">
    <SelectTrigger :id="id" :aria-label="ariaLabel" :aria-required="required" class="w-full">
      <SelectValue :placeholder="placeholder">
        {{ options.find(option => option.value === modelValue)?.label ?? placeholder }}
      </SelectValue>
    </SelectTrigger>
    <SelectContent>
      <SelectItem v-if="!required" value="__sail_empty__">
        {{ props.placeholder }}
      </SelectItem><SelectItem v-for="option in options" :key="option.value" :value="option.value">
        {{ option.label }}
      </SelectItem><ListState v-if="!options.length" label="暂无可选项" />
    </SelectContent>
  </Select>
</template>
