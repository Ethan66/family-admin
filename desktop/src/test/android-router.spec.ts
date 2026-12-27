import { beforeEach, describe, expect, it, vi } from 'vitest'

const auth = vi.hoisted(() => ({ token: '', isSuperAdmin: false }))
vi.mock('@/stores/auth', () => ({ useAuthStore: () => auth }))
vi.mock('@/views/LoginView.vue', () => ({ default: { template: '<div />' } }))
vi.mock('@/views/TransactionsView.vue', () => ({ default: { template: '<div />' } }))
vi.mock('@/views/FamiliesView.vue', () => ({ default: { template: '<div />' } }))
vi.mock('@/views/AuditView.vue', () => ({ default: { template: '<div />' } }))
vi.mock('@/../android/src/MobileShell.vue', () => ({ default: { template: '<router-view />' } }))
vi.mock('@/../android/src/MobileDashboard.vue', () => ({ default: { template: '<div />' } }))
import router from '@/../android/src/router'

describe('Android shared account permissions', () => {
  beforeEach(async () => {
    auth.token = ''
    auth.isSuperAdmin = false
    await router.replace('/login')
  })

  it('requires login before opening business pages', async () => {
    await router.push('/transactions')
    expect(router.currentRoute.value.path).toBe('/login')
  })

  it('keeps normal members out of family administration and audit pages', async () => {
    auth.token = 'member-session'
    await router.push('/families')
    expect(router.currentRoute.value.path).toBe('/dashboard')
    await router.push('/audit')
    expect(router.currentRoute.value.path).toBe('/dashboard')
    await router.push('/transactions')
    expect(router.currentRoute.value.path).toBe('/transactions')
  })

  it('allows administrators to use administration pages', async () => {
    auth.token = 'admin-session'
    auth.isSuperAdmin = true
    await router.push('/families')
    expect(router.currentRoute.value.path).toBe('/families')
    await router.push('/audit')
    expect(router.currentRoute.value.path).toBe('/audit')
  })
})
