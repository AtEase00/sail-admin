<script setup lang="ts">
import { ArrowLeft, ArrowRight } from '@lucide/vue'
import { QRCode } from 'ant-design-vue'
import { nextTick, reactive, ref } from 'vue'
import { useRoute } from 'vue-router'

import type { LoginEnrollmentResult } from '@/services/types/sail'

import { Button } from '@/components/ui/button'
import { FloatingInput } from '@/components/ui/floating-input'
import { InputOTP, InputOTPGroup, InputOTPSlot } from '@/components/ui/input-otp'
import { useAuth } from '@/composables/use-auth'
import { useMessageError } from '@/composables/use-message-error'
import { ApiError } from '@/lib/api-client'
import { errorMessage, message } from '@/lib/message'
import SailForm from '@/sail/components/SailForm.vue'

const { login, completeEnrollment, loading } = useAuth()
const route = useRoute()
watch(() => route.query.expired, (expired) => {
  if (expired)
    message.warning('登录已失效，请重新登录')
}, { immediate: true })
const form = reactive({ username: '', password: '' })
const totpRequired = ref(false)
const totpCode = ref('')
const enrollment = ref<LoginEnrollmentResult | null>(null)
const otpContainer = ref<HTMLElement>()
const error = useMessageError()
/** 返回凭据步骤时丢弃当前验证码及首次绑定材料。 */
function restartLogin() {
  enrollment.value = null
  totpRequired.value = false
  form.password = ''
  totpCode.value = ''
  error.value = ''
}
async function focusOtp() {
  await nextTick()
  otpContainer.value?.querySelector('input')?.focus()
}
/** 只提交明确输入的真实凭据，不预填通用密码。 */
async function submit() {
  if (loading.value || totpRequired.value || enrollment.value)
    return
  error.value = ''
  try {
    const result = await login({ ...form })
    if (result?.requiresTotpEnrollment) {
      enrollment.value = result
      form.password = ''
      totpRequired.value = false
      totpCode.value = ''
      await focusOtp()
    }
  }
  catch (failure) {
    if (failure instanceof ApiError && failure.status === 428) {
      totpRequired.value = true
      totpCode.value = ''
      await focusOtp()
      return
    }
    error.value = errorMessage(failure, '登录失败')
  }
}
/** 六位填满后只提交一次，错误时清空并回到首格。 */
async function verifyCode(code: string) {
  if (loading.value || !/^\d{6}$/.test(code) || (!totpRequired.value && !enrollment.value))
    return
  error.value = ''
  try {
    if (enrollment.value) {
      await completeEnrollment(enrollment.value.enrollmentToken, code)
      enrollment.value = null
    }
    else {
      const result = await login({ ...form, totpCode: code })
      // 管理员可能在两个步骤之间重置验证器，此时转入后端要求的绑定流程。
      if (result?.requiresTotpEnrollment) {
        enrollment.value = result
        totpRequired.value = false
        form.password = ''
        totpCode.value = ''
        await focusOtp()
      }
    }
  }
  catch (failure) {
    error.value = errorMessage(failure, '认证失败')
    totpCode.value = ''
    await focusOtp()
  }
}
</script>

<template>
  <section aria-labelledby="login-title" class="flex w-full flex-col gap-7">
    <header class="space-y-3">
      <div class="flex items-center gap-2.5">
        <img src="/logo-dark.svg" alt="Sail" class="size-7 shrink-0 object-contain">
        <p class="text-sm font-semibold tracking-wide">
          Sail Admin
        </p>
      </div>
      <h1 id="login-title" class="text-2xl font-semibold">
        {{ enrollment ? '绑定验证器' : totpRequired ? '验证器验证码' : '登录' }}
      </h1>
    </header>
    <SailForm v-if="!totpRequired && !enrollment" class="sail-form-vertical space-y-6" @submit.prevent="submit">
      <FloatingInput
        id="username"
        v-model="form.username"
        label="账号"
        name="username"
        :disabled="loading"
        required
        maxlength="64"
        autocomplete="username"
      />
      <FloatingInput
        id="password"
        v-model="form.password"
        label="密码"
        name="password"
        :disabled="loading"
        required
        type="password"
        autocomplete="current-password"
      />
      <Button class="group h-11 w-full gap-2" type="submit" :disabled="loading">
        {{ loading ? '正在登录…' : '登录' }}
        <ArrowRight v-if="!loading" aria-hidden="true" class="size-4 transition-transform duration-200 group-hover:translate-x-0.5 motion-reduce:transform-none motion-reduce:transition-none" />
      </Button>
    </SailForm>
    <div v-else class="space-y-6" :aria-busy="loading">
      <div v-if="enrollment" class="space-y-3 rounded-lg border p-4">
        <p class="text-sm font-medium">
          首次登录需要绑定验证器
        </p>
        <p class="text-sm text-muted-foreground">
          请立即扫码或打开验证器链接。二维码和链接仅在本次绑定流程显示；绑定后不会再次显示，请妥善保管验证器。
        </p>
        <div class="flex flex-wrap items-center gap-4">
          <QRCode :value="enrollment.otpauthUri" :size="176" :bordered="false" color="#111111" bg-color="#ffffff" />
          <div class="min-w-0 flex-1 space-y-2">
            <a class="break-all text-sm underline" :href="enrollment.otpauthUri">打开验证器链接</a>
            <code class="block select-all break-all rounded bg-muted p-3 text-xs">{{ enrollment.otpauthUri }}</code>
          </div>
        </div>
      </div>
      <div ref="otpContainer">
        <InputOTP
          id="totp-code"
          v-model="totpCode"
          :maxlength="6"
          :disabled="loading"
          pattern="^[0-9]*$"
          inputmode="numeric"
          autocomplete="one-time-code"
          aria-label="验证器六位验证码"
          class="justify-center"
          @complete="verifyCode"
        >
          <InputOTPGroup class="w-full justify-center gap-2 sm:gap-3">
            <InputOTPSlot v-for="index in 6" :key="index" :index="index - 1" class="login-otp-slot" />
          </InputOTPGroup>
        </InputOTP>
        <span class="sr-only" role="status">{{ loading ? '正在认证…' : '' }}</span>
      </div>
      <Button type="button" variant="ghost" size="sm" class="gap-2 text-muted-foreground" :disabled="loading" @click="restartLogin">
        <ArrowLeft aria-hidden="true" class="size-4" />
        返回登录
      </Button>
    </div>
    <p v-if="!totpRequired && !enrollment" class="text-center text-xs text-muted-foreground">
      忘记密码？请联系系统管理员
    </p>
  </section>
</template>

<style scoped>
.login-otp-slot {
  flex: 1;
  min-width: 0;
  max-width: 48px;
  width: 100%;
  height: 52px;
  border: 1px solid var(--control-border);
  border-radius: 8px;
  background: transparent;
  font-size: 22px;
  font-variant-numeric: tabular-nums;
  box-shadow: none;
}
.login-otp-slot[data-active='true'] {
  border: 2px solid var(--foreground);
  box-shadow: none;
}
</style>
