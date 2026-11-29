// Si Nginx sirve tanto la web (/) como la API (/api/) desde el mismo origen, deja API_BASE = "/api".
// Para probar contra el servidor de tu equipo en red local o VM antes de Nginx, cambia a "http://IP_DEL_SERVIDOR/api".
const API_BASE = "/api";

async function peticion(ruta, opciones = {}) {
  const token = localStorage.getItem("chukuta_token");
  const headers = {
    "Content-Type": "application/json",
    ...(token ? { Authorization: `Bearer ${token}` } : {}),
    ...(opciones.headers || {})
  };

  const resp = await fetch(`${API_BASE}${ruta}`, {
    ...opciones,
    headers
  });

  if (!resp.ok) {
    let detalle = `Error HTTP ${resp.status}`;
    try {
      const errJson = await resp.json();
      detalle = errJson.detail?.mensaje || errJson.detail || detalle;
    } catch (_) {}
    throw new Error(detalle);
  }

  if (resp.status === 204) return null;
  return resp.json();
}

const ChukutaAPI = {
  // 1. Autenticación (login.html)
  async login(correo, password) {
    return peticion("/auth/login", {
      method: "POST",
      body: JSON.stringify({ correo, password })
    });
  },

  // 2. Dashboard Municipal (dashboard.html)
  async obtenerResumenDashboard() {
    return peticion("/dashboard/resumen");
  },

  // 3. Reportes Urbanos (reportes.html)
  async listarReportes(filtros = {}) {
    const params = new URLSearchParams();
    if (filtros.categoria) params.append("categoria", filtros.categoria);
    if (filtros.estado) params.append("estado", filtros.estado);
    if (filtros.zona) params.append("zona", filtros.zona);
    const query = params.toString() ? `?${params.toString()}` : "";
    return peticion(`/reportes${query}`);
  },

  async actualizarReporte(id, { estado, nota }) {
    return peticion(`/reportes/${encodeURIComponent(id)}`, {
      method: "PATCH",
      body: JSON.stringify({ estado, nota })
    });
  },

  // 4. Zonas de Riesgo (zonas.html)
  async listarZonas(filtros = {}) {
    const params = new URLSearchParams();
    if (filtros.estado) params.append("estado", filtros.estado);
    if (filtros.zona) params.append("zona", filtros.zona);
    const query = params.toString() ? `?${params.toString()}` : "";
    return peticion(`/zonas${query}`);
  },

  async dictaminarZona(id, estado) {
    return peticion(`/zonas/${encodeURIComponent(id)}`, {
      method: "PATCH",
      body: JSON.stringify({ estado })
    });
  }
};