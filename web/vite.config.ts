import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";
import tailwindcss from "@tailwindcss/vite";

// Port 5174, not 5173: Baseline runs on 5173 and both are often open at once.
// The API is on 3998 for the same reason.
export default defineConfig({
  plugins: [react(), tailwindcss()],
  server: {
    port: 5174,
    proxy: { "/api": { target: "http://127.0.0.1:3998", changeOrigin: true } },
  },
});
