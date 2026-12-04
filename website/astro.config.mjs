import { defineConfig } from 'astro/config';

export default defineConfig({
  site: 'https://estragon.papercraft.games',
  output: 'static',
  vite: {
    build: { assetsInlineLimit: 0 },
  },
});
