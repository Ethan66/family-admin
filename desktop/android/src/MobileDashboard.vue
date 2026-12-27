<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue'
import { dashboardApi } from '@/api/modules'
import { useAuthStore } from '@/stores/auth'
import type { DashboardOverview } from '@/types/api'

const auth = useAuthStore()
const overview = ref<DashboardOverview | null>(null)
const loading = ref(false)
const failed = ref(false)
const familyId = computed(() => auth.isSuperAdmin ? auth.selectedFamilyId : auth.user?.familyId)
const money = (value: number | undefined) => value === undefined ? '—' : new Intl.NumberFormat('zh-CN', { style: 'currency', currency: 'CNY' }).format(value)
let loadVersion = 0
async function load(): Promise<void> {
  const version = ++loadVersion
  overview.value = null
  failed.value = false
  loading.value = false
  if (!familyId.value) return
  loading.value = true
  try {
    const data = await dashboardApi.overview()
    if (version === loadVersion) overview.value = data
  } catch {
    if (version === loadVersion) failed.value = true
  } finally {
    if (version === loadVersion) loading.value = false
  }
}
watch(familyId, load)
onMounted(load)
</script>

<template>
  <section v-loading="loading" class="mobile-dashboard page-stack">
    <div class="mobile-welcome"><p>把生活的小事，安排妥当。</p><h2>你好，{{ auth.isSuperAdmin ? '超级管理员' : auth.user?.displayName }}</h2></div>
    <el-alert v-if="!familyId" title="请在右上角账户菜单中选择家庭" type="info" :closable="false" />
    <el-alert v-if="failed" title="加载失败，请重试" type="error" :closable="false"><el-button @click="load">重新加载</el-button></el-alert>
    <div class="mobile-money surface">
      <span>本月结余</span><strong>{{ money(overview?.balance) }}</strong>
      <div><p>收入 <b class="money-income">{{ money(overview?.income) }}</b></p><p>支出 <b class="money-expense">{{ money(overview?.expense) }}</b></p></div>
    </div>
    <div class="mobile-shortcuts">
      <router-link to="/transactions">收入支出<small>记录每一笔账目</small></router-link>
      <router-link to="/daily-tasks">每日任务<small>安排今天的生活</small></router-link>
      <router-link to="/courses">课程表<small>课程与上课记录</small></router-link>
      <router-link to="/quick-notes">随身记<small>保存灵感与待办</small></router-link>
      <router-link to="/passbooks">存折<small>查看家庭存款</small></router-link>
    </div>
  </section>
</template>
