<script setup lang="ts">
import { Search, Users, X } from '@lucide/vue'
import { Checkbox as ACheckbox, Input as AInput, Select as ASelect, Modal, TreeSelect } from 'ant-design-vue'
import { computed, reactive, ref, watch } from 'vue'

import type { AudienceOptions, MessageAudience, MessagePerson } from '@/sail/message-center'
import type { Identifier, PageResult } from '@/services/types/sail'

import { Button } from '@/components/ui/button'
import { useMessageError } from '@/composables/use-message-error'
import { request } from '@/lib/api-client'
import { errorMessage } from '@/lib/message'
import ListState from '@/sail/components/ListState.vue'
import { cloneAudience } from '@/sail/message-center'
import { useAuthStore } from '@/stores/auth'

import ListPagination from './ListPagination.vue'

const props = defineProps<{ disabled?: boolean }>()
const model = defineModel<MessageAudience>({ required: true })
interface DepartmentNode { value: Identifier, title: string, children: DepartmentNode[] }
const auth = useAuthStore()
const open = ref(false)
const target = ref<'userIds' | 'excludedIds'>('userIds')
const page = ref(1)
const size = ref(10)
const total = ref(0)
const keyword = ref('')
const applied = ref('')
const dept = ref<Identifier>()
const loading = ref(false)
const initializing = ref(false)
const error = useMessageError()
const rows = ref<MessagePerson[]>([])
const options = ref<AudienceOptions>({ departments: [], roles: [] })
const people = reactive(new Map<Identifier, MessagePerson>())
const local = ref<MessageAudience>(cloneAudience(model.value))
let revision = 0
let openingVersion = 0
const pageSelected = computed(() => rows.value.length > 0 && rows.value.every(person => local.value[target.value].includes(person.id)))
const tree = computed(() => {
  // 部门树仅使用接口给出的真实父子关系，孤立节点以根节点保留。
  const map = new Map<Identifier, DepartmentNode>(options.value.departments.map(item => [item.id, { value: item.id, title: item.name, children: [] }]))
  const roots: DepartmentNode[] = []
  options.value.departments.forEach((item) => {
    const node = map.get(item.id)!
    if (item.parentId && item.parentId !== item.id && map.has(item.parentId))
      map.get(item.parentId)!.children.push(node); else
      roots.push(node)
  })
  return roots
})
const summary = computed(() => {
  const value = model.value
  const names: string[] = []
  if (value.all)
    names.push('全体用户')
  if (value.userIds.length)
    names.push(`${value.userIds.length} 名指定用户`)
  if (value.deptIds.length)
    names.push(`${value.deptIds.length} 个部门${value.includeChildren ? '（含下级）' : ''}`)
  if (value.roleIds.length)
    names.push(`${value.roleIds.length} 个角色`)
  return names.length ? `${names.join('、')}${value.excludedIds.length ? `，排除 ${value.excludedIds.length} 人` : ''}` : '尚未选择接收范围'
})
/** 打开后独立编辑，取消不污染发布表单中的范围。 */
async function begin() {
  const current = ++openingVersion
  local.value = cloneAudience(model.value)
  open.value = true
  target.value = local.value.all ? 'excludedIds' : 'userIds'
  initializing.value = true
  rows.value = []
  people.clear()
  dept.value = undefined
  error.value = ''
  page.value = 1
  keyword.value = ''
  applied.value = ''
  try {
    const selectedIds = [...new Set([...local.value.userIds, ...local.value.excludedIds])]
    const [organization, selected] = await Promise.all([request<AudienceOptions>('/messages/audience/options'), selectedIds.length ? request<MessagePerson[]>('/messages/audience/selected', 'POST', selectedIds) : Promise.resolve([])])
    if (current !== openingVersion || !open.value)
      return
    options.value = organization
    selected.forEach(person => people.set(person.id, person))
    await load()
  }
  catch (failure) {
    if (current === openingVersion)
      error.value = errorMessage(failure, '接收范围加载失败')
  }
  finally {
    if (current === openingVersion)
      initializing.value = false
  }
}
/** 查询在后端分页过滤，异步响应只保留最近一次。 */
async function load() {
  const current = ++revision
  error.value = ''
  loading.value = true
  try {
    const result = await request<PageResult<MessagePerson>>('/messages/audience/users', 'GET', undefined, { keyword: applied.value, page: page.value, size: size.value, ...(dept.value ? { deptId: dept.value } : {}) })
    if (current !== revision)
      return
    rows.value = result.records
    total.value = Number(result.total)
    rows.value.forEach(person => people.set(person.id, person))
  }
  catch (failure) {
    if (current === revision)
      error.value = errorMessage(failure, '人员加载失败')
  }
  finally {
    if (current === revision)
      loading.value = false
  }
}
/** 选择与排除分别维护；最终合并去重和人数由服务端确认。 */
function select(id: Identifier, checked: boolean) {
  if (checked) {
    // 指定和排除保持互斥，避免同一人员被同时选中又排除。
    const opposite = target.value === 'userIds' ? 'excludedIds' : 'userIds'
    local.value[opposite] = local.value[opposite].filter(value => value !== id)
  }
  const values = local.value[target.value]
  local.value[target.value] = checked ? [...new Set([...values, id])] : values.filter(value => value !== id)
}
/** 当前页批量选择不影响其他页，指定与排除仍然互斥。 */
function selectPage(checked: boolean) {
  const ids = new Set(rows.value.map(person => person.id))
  local.value[target.value] = checked ? [...new Set([...local.value[target.value], ...ids])] : local.value[target.value].filter(id => !ids.has(id))
  if (checked) {
    const opposite = target.value === 'userIds' ? 'excludedIds' : 'userIds'
    local.value[opposite] = local.value[opposite].filter(id => !ids.has(id))
  }
}
/** 确认后复制接收规则，取消对话框不会修改原表单。 */
function save() {
  if (initializing.value || error.value)
    return
  model.value = cloneAudience(local.value)
  if (model.value.all) {
    model.value.userIds = []
    model.value.deptIds = []
    model.value.roleIds = []
  }
  open.value = false
}
/** 人员查询从第一页开始，关键字交给后端处理。 */
function search() {
  page.value = 1
  applied.value = keyword.value.trim()
  void load()
}
watch(open, (value) => {
  if (!value) {
    openingVersion++
    revision++
  }
})
watch(dept, () => {
  if (open.value && !initializing.value)
    search()
})
watch(() => local.value.all, (all) => {
  if (all)
    target.value = 'excludedIds'
})
</script>

<template>
  <div class="flex flex-wrap items-center justify-between gap-3">
    <span class="min-w-0 text-sm" :class="!model.all && !model.userIds.length && !model.deptIds.length && !model.roleIds.length ? 'text-muted-foreground' : ''">{{ summary }}</span>
    <Button type="button" variant="outline" :disabled="props.disabled" @click="begin">
      <Users class="size-4" />选择范围
    </Button>
  </div>
  <Modal v-model:open="open" title="选择接收范围" :width="1040" :z-index="70" ok-text="确认选择" cancel-text="取消" :mask-closable="false" :destroy-on-close="true" :ok-button-props="{ disabled: initializing || !!error }" @ok="save">
    <div class="space-y-4 pt-3">
      <div class="flex flex-wrap gap-2" role="group" aria-label="接收范围类型">
        <Button type="button" :variant="!local.all ? 'secondary' : 'outline'" :aria-pressed="!local.all" @click="local.all = false">
          指定范围
        </Button>
        <Button v-if="auth.can('message:send:all')" type="button" :variant="local.all ? 'secondary' : 'outline'" :aria-pressed="local.all" @click="local.all = true">
          全体用户
        </Button>
      </div>
      <div v-if="!local.all" class="grid gap-4 rounded-lg border bg-muted/20 p-4 sm:grid-cols-2">
        <div class="space-y-2">
          <span class="block text-sm font-medium">部门</span>
          <TreeSelect v-model:value="local.deptIds" class="w-full" :tree-data="tree" multiple :tree-checkable="false" placeholder="选择部门" allow-clear max-tag-count="responsive" :disabled="initializing" :dropdown-style="{ maxHeight: '280px' }" />
          <ACheckbox v-model:checked="local.includeChildren" :disabled="!local.deptIds.length">
            包含下级部门
          </ACheckbox>
        </div>
        <div class="space-y-2">
          <span class="block text-sm font-medium">角色</span><ASelect v-model:value="local.roleIds" class="w-full" mode="multiple" :options="options.roles.map(item => ({ value: item.id, label: item.name }))" placeholder="选择角色" max-tag-count="responsive" option-filter-prop="label" allow-clear :disabled="initializing" />
        </div>
        <p class="text-xs text-muted-foreground sm:col-span-2">
          部门、角色与指定用户合并去重，排除用户优先。
        </p>
      </div>
      <div class="grid overflow-hidden rounded-lg border md:grid-cols-[minmax(0,1fr)_240px]">
        <div class="flex min-h-[360px] min-w-0 flex-col p-4">
          <div class="mb-3 flex items-center gap-2" role="group" aria-label="人员选择方式">
            <Button v-if="!local.all" type="button" size="sm" :variant="target === 'userIds' ? 'secondary' : 'ghost'" @click="target = 'userIds'">
              指定用户 {{ local.userIds.length || '' }}
            </Button>
            <Button type="button" size="sm" :variant="target === 'excludedIds' ? 'secondary' : 'ghost'" @click="target = 'excludedIds'">
              排除用户 {{ local.excludedIds.length || '' }}
            </Button>
          </div>
          <form class="mb-3 flex flex-wrap gap-2" @submit.prevent="search">
            <AInput v-model:value="keyword" class="!w-auto min-w-32 flex-1" placeholder="姓名或账号" allow-clear :disabled="initializing" />
            <TreeSelect v-model:value="dept" class="min-w-32 flex-1" :tree-data="tree" placeholder="全部部门" allow-clear :disabled="initializing" />
            <Button type="submit" size="sm" :disabled="loading || initializing">
              <Search class="size-3.5" />查询
            </Button>
          </form>
          <div class="h-72 flex-1 overflow-auto rounded border" :aria-busy="loading || initializing">
            <table class="w-full text-left text-sm">
              <thead class="sticky top-0 z-10 bg-muted">
                <tr>
                  <th class="w-10 p-2">
                    <ACheckbox :checked="pageSelected" :indeterminate="!pageSelected && rows.some(person => local[target].includes(person.id))" :disabled="loading || initializing || !rows.length" aria-label="选择当前页全部用户" @change="selectPage($event.target.checked)" />
                  </th><th class="p-2 font-medium">
                    姓名 / 账号
                  </th><th class="p-2 font-medium">
                    部门
                  </th>
                </tr>
              </thead>
              <tbody>
                <tr v-for="person in rows" :key="person.id" class="border-t hover:bg-muted/25">
                  <td class="p-2">
                    <ACheckbox :checked="local[target].includes(person.id)" :disabled="loading || initializing" :aria-label="`选择${person.nickname || person.username}`" @change="select(person.id, $event.target.checked)" />
                  </td>
                  <td class="p-2">
                    <span class="block">{{ person.nickname }}</span><span class="text-xs text-muted-foreground">{{ person.username }}</span>
                  </td>
                  <td class="p-2 text-muted-foreground">
                    {{ person.deptName || '未分配部门' }}
                  </td>
                </tr>
                <tr v-if="!rows.length">
                  <td colspan="3" class="p-8">
                    <ListState :loading="loading || initializing" :error="error" />
                  </td>
                </tr>
              </tbody>
            </table>
          </div>
          <div class="mt-auto">
            <ListPagination v-model:size="size" :page="page" :total="total" :busy="loading || initializing" @change="page = $event; load()" />
          </div>
        </div>
        <aside class="min-w-0 border-t bg-muted/10 p-4 md:border-t-0 md:border-l">
          <div class="mb-3 flex items-center justify-between">
            <h3 class="text-sm font-medium">
              {{ target === 'userIds' ? '已选用户' : '已排除' }}（{{ local[target].length }}）
            </h3><Button type="button" variant="ghost" size="sm" :disabled="!local[target].length" @click="local[target] = []">
              清空
            </Button>
          </div>
          <div class="max-h-80 space-y-2 overflow-y-auto">
            <div v-for="id in local[target]" :key="id" class="flex items-center gap-2 rounded border bg-background px-2 py-1.5">
              <div class="min-w-0 flex-1">
                <span class="block truncate text-sm">{{ people.get(id)?.nickname || people.get(id)?.username || `用户 ${id}（不可用）` }}</span><span v-if="people.get(id)?.nickname" class="block truncate text-xs text-muted-foreground">{{ people.get(id)?.username }}</span>
              </div>
              <Button type="button" variant="ghost" size="icon" class="size-6" :aria-label="`移除用户 ${id}`" @click="select(id, false)">
                <X class="size-3" />
              </Button>
            </div>
            <ListState v-if="!local[target].length" label="尚未选择人员" />
          </div>
        </aside>
      </div>
    </div>
  </Modal>
</template>
