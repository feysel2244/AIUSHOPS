import React from 'react'
import ReactDOM from 'react-dom/client'
import App from './App'
import './index.css'
import { HelmetProvider } from "react-helmet-async";

const params = new URLSearchParams(window.location.search);
const route = params.get("__route");
if (route) {
  try {
    const resolved = new URL(route, window.location.origin);
    if (resolved.origin === window.location.origin) {
      window.history.replaceState({}, "", resolved.pathname + resolved.search + resolved.hash);
    }
  } catch {
    // Ignore malformed __route parameter
  }
}

ReactDOM.createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    <HelmetProvider>
  <App />
</HelmetProvider>
  </React.StrictMode>,
)
