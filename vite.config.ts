import { defineConfig } from "vite";
import react from "@vitejs/plugin-react-swc";
import path from "path";

// https://vitejs.dev/config/
export default defineConfig(() => ({
  server: {
    host: true,
    port: 8080,
    allowedHosts: true,
    proxy: {
      // Proxy API requests to local Supabase Edge Functions
      "/api/chart-of-accounts": {
        target: "http://localhost:54321/functions/v1/chart-of-accounts",
        changeOrigin: true,
        rewrite: (path) => path.replace(/^\/api\/chart-of-accounts/, ""),
      },
    },
  },
  plugins: [react()],
  resolve: {
    alias: {
      "@": path.resolve(__dirname, "./src"),
    },
  },
}));
