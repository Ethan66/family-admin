import { fileURLToPath, URL } from 'node:url'
import vue from '@vitejs/plugin-vue'
import UnoCSS from 'unocss/vite'
import AutoImport from 'unplugin-auto-import/vite'
import Components from 'unplugin-vue-components/vite'
import { ElementPlusResolver } from 'unplugin-vue-components/resolvers'
import { loadEnv } from 'vite'
import { defineConfig } from 'vitest/config'

const desktopRoot = fileURLToPath(new URL('../', import.meta.url))

export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, desktopRoot, 'VITE_')
  if (mode === 'server' && !/^https?:\/\//.test(env.VITE_API_BASE_URL ?? '')) {
    throw new Error('请在 desktop/.env.server 配置手机可访问的 VITE_API_BASE_URL')
  }
  const resolver = ElementPlusResolver({ importStyle: process.env.VITEST === 'true' ? false : 'css' })
  return {
    envDir: desktopRoot,
    plugins: [
      vue(),
      UnoCSS({ configFile: fileURLToPath(new URL('../uno.config.ts', import.meta.url)) }),
      AutoImport({ resolvers: [resolver], dts: false }),
      Components({ resolvers: [resolver], dts: false }),
    ],
    resolve: { alias: { '@': fileURLToPath(new URL('../src', import.meta.url)) } },
    server: {
      port: 1421,
      strictPort: true,
      host: process.env.TAURI_DEV_HOST || '127.0.0.1',
      fs: { allow: [desktopRoot] },
    },
    clearScreen: false,
    build: { target: 'chrome105', sourcemap: false },
    test: { environment: 'jsdom', include: ['../src/test/android-*.spec.ts'], clearMocks: true },
  }
})
