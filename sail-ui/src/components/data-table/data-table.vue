<script setup lang="ts" generic="T extends RowData">
import type { PaginationState, RowData, Updater } from '@tanstack/vue-table'
import type { CSSProperties } from 'vue'

import { FlexRender } from '@tanstack/vue-table'
import { toRef } from 'vue'

import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table'
import { DEFAULT_PAGE_SIZE } from '@/constants/app'
import ListState from '@/sail/components/ListState.vue'

import type { DataTableColumn, DataTableInstance, DataTableProps } from './table'

import { useDataTable } from './table'
import DataTableLoading from './table-loading.vue'
import DataTablePagination from './table-pagination.vue'

defineOptions({ inheritAttrs: false })

const props = withDefaults(defineProps<DataTableProps<T>>(), { striped: undefined })

defineSlots<{
  'bulk-actions': (props: { table: DataTableInstance<T> }) => any
  'empty': (props: { table: DataTableInstance<T> }) => any
  'toolbar': (props: { table: DataTableInstance<T> }) => any
}>()

const clientPagination = shallowRef<PaginationState>({
  pageIndex: 0,
  pageSize: DEFAULT_PAGE_SIZE,
})

const serverPaginationOptions = {
  manualPagination: computed(() => Boolean(props.serverPagination)),
  rowCount: computed(() => props.serverPagination?.rowCount),
  state: computed(() => ({
    pagination: props.serverPagination?.state ?? clientPagination.value,
  })),
  onPaginationChange: (updater: Updater<PaginationState>) => {
    if (props.serverPagination) {
      props.serverPagination.onChange(updater)
      return
    }

    clientPagination.value = typeof updater === 'function'
      ? updater(clientPagination.value)
      : updater
  },
}

const table = useDataTable<T>({
  columns: toRef(props, 'columns'),
  data: toRef(props, 'data'),
  ...serverPaginationOptions,
})

function getCommonPinningStyles(column: DataTableColumn<T>): CSSProperties {
  const isPinned = column.getIsPinned()
  return {
    left: isPinned === 'start' ? `${column.getStart('start')}px` : undefined,
    right: isPinned === 'end' ? `${column.getAfter('end')}px` : undefined,
    position: isPinned ? 'sticky' : 'relative',
    width: `${column.getSize()}px`,
    zIndex: isPinned ? 1 : 0,
  }
}
</script>

<template>
  <div class="sail-data-table flex min-h-0 flex-1 flex-col">
    <div class="flex min-h-60 flex-1 flex-col gap-4">
      <slot v-if="$slots.toolbar" name="toolbar" :table="table" />

      <div class="sail-data-table-content min-h-0 flex-1 overflow-auto rounded-md border" :class="{ 'is-loading': loading }">
        <Table v-bind="$attrs" :striped="props.striped" :aria-busy="loading || undefined">
          <TableHeader>
            <TableRow v-for="headerGroup in table.getHeaderGroups()" :key="headerGroup.id">
              <TableHead
                v-for="header in headerGroup.headers"
                :key="header.id"
                :style="getCommonPinningStyles(header.column)"
                :class="{ 'bg-background': header.column.getIsPinned() }"
              >
                <FlexRender v-if="!header.isPlaceholder" :header="header" />
              </TableHead>
            </TableRow>
          </TableHeader>
          <TableBody v-if="!loading">
            <template v-if="table.getRowModel().rows?.length">
              <TableRow
                v-for="row in table.getRowModel().rows"
                :key="row.id"
                :data-state="row.getIsSelected() && 'selected'"
              >
                <TableCell
                  v-for="cell in row.getVisibleCells()"
                  :key="cell.id"
                  :style="getCommonPinningStyles(cell.column)"
                  :class="{ 'bg-background': cell.column.getIsPinned() }"
                >
                  <FlexRender :cell="cell" />
                </TableCell>
              </TableRow>
            </template>

            <TableRow
              v-else
            >
              <TableCell
                :colspan="table.getVisibleLeafColumns().length"
                class="h-24 text-center"
              >
                <slot name="empty" :table="table">
                  <ListState />
                </slot>
              </TableCell>
            </TableRow>
          </TableBody>
        </Table>
        <DataTableLoading v-if="loading" />
      </div>

      <DataTablePagination class="mt-auto shrink-0" :table="table" :disabled="loading" />
    </div>

    <slot v-if="$slots['bulk-actions']" name="bulk-actions" :table="table" />
  </div>
</template>

<style scoped>
/* 通用表格同样由内容区承担滚动，空数据和加载期间均保留底部分页。 */
.sail-data-table-content:not(.is-loading) :deep([data-slot='table-container']) {
  height: 100%;
}
.sail-data-table-content :deep(table:has([data-list-state])) {
  height: 100%;
}
.sail-data-table-content :deep(thead) {
  position: sticky;
  top: 0;
  z-index: 2;
  height: 38px;
  background: var(--muted);
}
</style>
