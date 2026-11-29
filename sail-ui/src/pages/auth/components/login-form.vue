<script setup lang="ts">
import { ArrowRight } from '@lucide/vue'
import { QRCode } from 'ant-design-vue'
import { reactive, ref } from 'vue'
import { useRoute } from 'vue-router'

import type { LoginEnrollmentResult } from '@/services/types/sail'

import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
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
const error = useMessageError()
/** 放弃过期挑战后重新输入密码，由服务端签发新的限时绑定材料。 */
function restartEnrollment() {
  enrollment.value = null
  totpCode.value = ''
  error.value = ''
}
/** 只提交明确输入的真实凭据，不预填通用密码。 */
async function submit() {
  error.value = ''
  try {
    if (enrollment.value) {
      await completeEnrollment(enrollment.value.enrollmentToken, totpCode.value)
      enrollment.value = null
      return
    }
    const result = await login({ ...form, ...(totpRequired.value ? { totpCode: totpCode.value } : {}) })
    if (result?.requiresTotpEnrollment) {
      enrollment.value = result
      form.password = ''
      totpRequired.value = false
      totpCode.value = ''
    }
  }
  catch (failure) {
    if (failure instanceof ApiError && failure.status === 428) {
      totpRequired.value = true
      return
    }
    error.value = errorMessage(failure, '登录失败')
  }
}
</script>

<template>
  <section aria-labelledby="login-title" class="flex w-full flex-col gap-7">
    <h1 id="login-title" class="text-2xl font-semibold">
      登录
    </h1>
    <SailForm class="sail-form-vertical space-y-5" @submit.prevent="submit">
      <div v-if="!enrollment" class="space-y-2">
        <Label for="username">账号</Label>
        <Input
          id="username"
          v-model="form.username"
          class="h-11 bg-white dark:bg-white"
          required
          maxlength="64"
          autocomplete="username"
        />
      </div>
      <div v-if="!enrollment" class="space-y-2">
        <Label for="password">密码</Label>
        <Input
          id="password"
          v-model="form.password"
          class="h-11 bg-white dark:bg-white"
          required
          type="password"
          autocomplete="current-password"
        />
      </div>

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
      <div v-if="totpRequired || enrollment" class="space-y-2">
        <Label for="totp-code">{{ enrollment ? '输入验证器中的六位验证码以完成绑定' : '验证器验证码' }}</Label>
        <Input id="totp-code" v-model="totpCode" required pattern="[0-9]{6}" maxlength="6" inputmode="numeric" autocomplete="one-time-code" placeholder="六位验证码" />
      </div>
      <Button v-if="enrollment" type="button" variant="outline" :disabled="loading" @click="restartEnrollment">
        返回登录
      </Button>
      <Button class="group h-11 w-full gap-2" type="submit" :disabled="loading">
        {{ loading ? (enrollment ? '正在绑定…' : '正在登录…') : enrollment ? '确认并绑定验证器' : '登录' }}
        <ArrowRight v-if="!loading" aria-hidden="true" class="size-4 transition-transform duration-200 group-hover:translate-x-0.5 motion-reduce:transform-none motion-reduce:transition-none" />
      </Button>
    </SailForm>
  </section>
</template>
