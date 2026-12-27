<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import type { FormInstance, FormRules } from 'element-plus'
import { ElMessage } from 'element-plus'
import { authApi } from '@/api/modules'
import { useAuthStore } from '@/stores/auth'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const showMenu = ref(false)
const showPassword = ref(false)
const savingPassword = ref(false)
const passwordRef = ref<FormInstance>()
const passwordForm = reactive({ currentPassword: '', newPassword: '' })
const passwordRules: FormRules = {
  currentPassword: [{ required: true, message: '请输入当前密码', trigger: 'blur' }],
  newPassword: [{ required: true, message: '请输入新密码', trigger: 'blur' }, { min: 3, message: '新密码至少 3 位', trigger: 'blur' }],
}
const tabs = [
  { to: '/dashboard', title: '首页', mark: '家' },
  { to: '/transactions', title: '账目', mark: '账' },
  { to: '/daily-tasks', title: '任务', mark: '事' },
  { to: '/quick-notes', title: '随身记', mark: '记' },
]
const userName = computed(() => auth.isSuperAdmin ? '超级管理员' : auth.user?.displayName ?? '')
function logout(): void {
  showMenu.value = false
  auth.logout()
  void router.replace('/login')
}
async function savePassword(): Promise<void> {
  if (savingPassword.value || !await passwordRef.value?.validate().catch(() => false)) return
  savingPassword.value = true
  try {
    await authApi.changePassword(passwordForm)
    showPassword.value = false
    ElMessage.success('密码已修改，请重新登录')
    logout()
  } finally { savingPassword.value = false }
}
onMounted(async () => {
  if (auth.isSuperAdmin && !auth.familiesLoaded) await auth.refreshFamilies()
})
</script>

<template>
  <div class="app-shell mobile-shell">
    <header class="mobile-header">
      <div><small>家庭管理</small><h1>{{ route.meta.title }}</h1></div>
      <button class="mobile-account" type="button" aria-label="打开账户和更多功能" @click="showMenu = true">{{ userName.slice(0, 1) || '家' }}</button>
    </header>
    <main class="mobile-content"><router-view /></main>
    <nav class="mobile-tabs" aria-label="全局导航">
      <router-link v-for="tab in tabs" :key="tab.to" :to="tab.to"><span>{{ tab.mark }}</span>{{ tab.title }}</router-link>
      <button type="button" @click="showMenu = true"><span>···</span>更多</button>
    </nav>
    <el-drawer v-model="showMenu" title="账户与更多功能" direction="btt" size="auto">
      <div class="mobile-menu">
        <p>{{ userName }}</p>
        <el-select v-if="auth.isSuperAdmin" :model-value="auth.selectedFamilyId" placeholder="选择家庭" @change="auth.selectFamily">
          <el-option v-for="family in auth.familiesData" :key="family.id" :label="family.name" :value="family.id" :disabled="family.status !== 'ACTIVE'" />
        </el-select>
        <router-link to="/passbooks" @click="showMenu = false">存折</router-link>
        <router-link to="/courses" @click="showMenu = false">课程表</router-link>
        <template v-if="auth.isSuperAdmin">
          <router-link to="/families" @click="showMenu = false">家庭管理</router-link>
          <router-link to="/audit" @click="showMenu = false">审计日志</router-link>
        </template>
        <button type="button" @click="showMenu = false; showPassword = true">修改密码</button>
        <button type="button" @click="logout">退出登录</button>
      </div>
    </el-drawer>
    <el-dialog v-model="showPassword" title="修改密码" width="440px" destroy-on-close>
      <el-form ref="passwordRef" :model="passwordForm" :rules="passwordRules" label-position="top">
        <el-form-item label="当前密码" prop="currentPassword"><el-input v-model="passwordForm.currentPassword" type="password" show-password /></el-form-item>
        <el-form-item label="新密码" prop="newPassword"><el-input v-model="passwordForm.newPassword" type="password" show-password /></el-form-item>
      </el-form>
      <template #footer><el-button @click="showPassword = false">取消</el-button><el-button type="primary" :loading="savingPassword" @click="savePassword">确认修改</el-button></template>
    </el-dialog>
  </div>
</template>
