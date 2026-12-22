// Shared canvas helpers for art.template.html (the texture code lives in assets.html).
const mk = (W, H) => { const c = document.createElement('canvas'); c.width = W; c.height = H; return c; };
