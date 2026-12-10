// Reelwise frontend configuration, loaded before app.js.
//
// API_BASE_URL is the origin of the FastAPI backend. "" means "same origin",
// which is the local one-process mode (`SERVE_STATIC=1` on the backend).
// On Vercel this is set to the Render deployment, e.g.
//   window.REELWISE_API_BASE = "https://reelwise-api-xxxx.onrender.com";
window.REELWISE_API_BASE = "https://reelwise-api.onrender.com";
