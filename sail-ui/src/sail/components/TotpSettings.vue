<script setup lang="ts">
import { QRCode } from 'ant-design-vue'
import { onDeactivated, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'

import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { request } from '@/lib/api-client'
import { errorMessage, message } from '@/lib/message'
import { useAuthStore } from '@/stores/auth'

import SailForm from './SailForm.vue'

const auth = useAuthStore()
const router = useRouter()
const enabled = ref<boolean>()
const busy = ref(false)
const password = ref('')
const code = ref('')
const secret = ref('')
const uri = ref('')
const editing = ref(false)
/** 绑定状态从服务端读取，失败不显示为未绑定。 */
async function load() {
  try {
    enabled.value = (await request<{ enabled: boolean }>('/system/auth/totp')).enabled
  }
  catch (error) { message.error(errorMessage(error, '验证器状态加载失败')) }
}
/** 离开或取消立即清除本地密码与密钥，待绑定密钥在服务端五分钟过期。 */
function clear() {
  password.value = code.value = secret.value = uri.value = ''
  editing.value = false
}
/** 申请密钥、确认绑定、双重验证解绑分别调用明确的后端接口。 */
async function submit() {
  if (busy.value)
    return
  busy.value = true
  try {
    if (enabled.value) {
      await request('/system/auth/totp', 'DELETE', { password: password.value, code: code.value })
      clear()
      auth.reset()
      message.success('验证器已解绑，请重新登录')
      await router.replace('/auth/sign-in')
    }
    else if (secret.value) {
      await request('/system/auth/totp/bind', 'POST', { password: password.value, code: code.value })
      clear()
      await load()
      message.success('验证器已绑定，下次登录需要验证码')
    }
    else {
      const result = await request<{ secret: string, otpauthUri: string }>('/system/auth/totp/setup', 'POST', { password: password.value })
      secret.value = result.secret
      uri.value = result.otpauthUri
    }
  }
  catch (error) { message.error(errorMessage(error, '验证器设置失败')) }
  finally { busy.value = false }
}
onMounted(load)
onDeactivated(clear)
</script>

<template>
  <section class="rounded-xl border bg-background p-5 sm:p-6">
    <div class="flex items-center justify-between gap-3">
      <h2 class="font-semibold">
        TOTP 验证器
      </h2>
      <span v-if="enabled !== undefined" class="text-sm text-muted-foreground">{{ enabled ? '已绑定' : '未绑定' }}</span>
    </div>
    <Button v-if="enabled === undefined" class="mt-4" variant="outline" @click="load">
      重新加载
    </Button>
    <Button v-else-if="!editing" class="mt-4" variant="outline" @click="editing = true">
      {{ enabled ? '解绑验证器' : '绑定验证器' }}
    </Button>
    <SailForm v-else class="mt-5 space-y-4" @submit.prevent="submit">
      <div class="space-y-2">
        <Label for="totp-password">当前密码</Label>
        <Input id="totp-password" v-model="password" type="password" required autocomplete="current-password" :disabled="busy || !!secret" />
      </div>
      <div v-if="secret" class="flex flex-wrap items-center gap-5 rounded-lg border p-4">
        <QRCode :value="uri" :size="176" :bordered="false" color="#111111" bg-color="#ffffff" />
        <div class="min-w-0 flex-1 space-y-2">
          <p class="text-sm">
            使用验证器扫描二维码，或手动输入密钥。
          </p>
          <code class="block select-all break-all rounded bg-muted p-3">{{ secret }}</code>
          <p class="text-xs text-muted-foreground">
            请在五分钟内完成绑定。
          </p>
        </div>
      </div>
      <div v-if="enabled || secret" class="space-y-2">
        <Label for="totp-confirm">验证器验证码</Label>
        <Input id="totp-confirm" v-model="code" required pattern="[0-9]{6}" maxlength="6" inputmode="numeric" autocomplete="one-time-code" :disabled="busy" />
      </div>
      <div class="flex gap-2">
        <Button type="submit" :disabled="busy">
          {{ enabled ? '确认解绑并退出' : secret ? '确认绑定' : '生成绑定二维码' }}
        </Button>
        <Button type="button" variant="outline" :disabled="busy" @click="clear">
          取消
        </Button>
      </div>
    </SailForm>
  </section>
</template>
