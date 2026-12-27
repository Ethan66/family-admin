import { createApp } from 'vue'
import '@unocss/reset/tailwind.css'
import 'uno.css'
import 'element-plus/es/components/message/style/css'
import 'element-plus/es/components/message-box/style/css'
import { ElMessage } from 'element-plus'
import App from '@/App.vue'
import { setAuthFailureHandler, setTokenRenewalHandler } from '@/api/client'
import { pinia } from '@/stores'
import { useAuthStore } from '@/stores/auth'
import router from './router'
import '@/styles.css'
import '@/prototype.css'
import './mobile.css'

setTokenRenewalHandler((token) => useAuthStore(pinia).renewSession(token))
setAuthFailureHandler(() => {
  const auth = useAuthStore(pinia)
  if (!auth.token) return
  auth.logout()
  ElMessage.warning('登录已失效，请重新登录')
  void router.replace('/login')
})
createApp(App).use(pinia).use(router).mount('#app')
