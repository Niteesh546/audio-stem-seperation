/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,ts,jsx,tsx}",
  ],
  theme: {
    extend: {
      colors: {
        studio: {
          900: '#0a0a0a', // Pitch black
          800: '#121212', // Panels
          700: '#27272a', // Borders
          accent: '#6366f1', // Indigo
          text: '#E0E0E0'
        }
      },
    },
  },
  plugins: [],
}
