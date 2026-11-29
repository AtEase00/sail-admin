import { defineStore } from 'pinia'

import type { ContentLayout, Theme } from '@/constants/themes'

import { DEFAULT_BRAND_COLOR } from '@/sail/theme-palette'

export const useThemeStore = defineStore('system-config', () => {
  // 导航栏显隐与主题一起持久化，隐藏时保留已打开页面和缓存。
  const showWorkspaceTabs = shallowRef(true)
  const stripedTables = shallowRef(false)
  const brandColor = shallowRef(DEFAULT_BRAND_COLOR)
  /** 只接受完整十六进制色值，输入错误时保留当前已选主题。 */
  function setBrandColor(color: string) {
    if (!/^#[a-f\d]{6}$/i.test(color))
      return false
    brandColor.value = color.toLowerCase()
    return true
  }
  const radius = shallowRef(0.5)
  /** 圆角以 rem 持久化，限制为 0 至 24 像素，允许直角主题。 */
  function setRadius(newRadius: number) {
    if (!Number.isFinite(newRadius))
      return
    radius.value = Math.max(0, Math.min(1.5, newRadius))
  }
  const theme = shallowRef<Theme>('zinc')
  function setTheme(newTheme: Theme) {
    theme.value = newTheme
  }

  const contentLayout = shallowRef<ContentLayout>('centered')
  function setContentLayout(newContentLayout: ContentLayout) {
    contentLayout.value = newContentLayout
  }
  return {
    showWorkspaceTabs,
    stripedTables,
    brandColor,
    setBrandColor,
    radius,
    setRadius,

    theme,
    setTheme,

    contentLayout,
    setContentLayout,
  }
}, {
  persist: {
    storage: typeof localStorage !== 'undefined' ? localStorage : undefined,
  },
})
