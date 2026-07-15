import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";

// Served under /fasolati/ so it can live alongside the gengyve.com site.
export default defineConfig({
  base: "./",
  plugins: [react()],
});
