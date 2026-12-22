import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// Build straight into admin/public next to api.php. `npm run dev` proxies the API
// to the PHP server (php -S 127.0.0.1:8080 -t admin/public).
export default defineConfig({
  plugins: [react()],
  base: './',
  build: {
    outDir: '../public',
    emptyOutDir: false,
    assetsDir: 'app',
    chunkSizeWarningLimit: 1200,
  },
  server: {
    port: 5173,
    proxy: { '/api.php': 'http://127.0.0.1:8080' },
  },
});
