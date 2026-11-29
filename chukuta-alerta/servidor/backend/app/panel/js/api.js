const API_BASE = "/municipal/api";

async function peticion(ruta, opciones = {}) {
  const token = sessionStorage.getItem("municipal_token");
  const headers = {
    "Content-Type": "application/json",
    ...(token ? { Authorization: `Bearer ${token}` } : {}),
    ...(opciones.headers || {})
  };

  const resp = await fetch(ruta === "/auth/login" ? "/api/auth/login" : `${API_BASE}${ruta}`, {
    ...opciones,
    headers
  });

  if (!resp.ok) {
    let detalle = `Error HTTP ${resp.status}`;
    try {
      const errJson = await resp.json();
      detalle = errJson.detail?.mensaje || errJson.detail || detalle;
    } catch (_) {}
    if ((resp.status === 401 || resp.status === 403) && ruta !== "/auth/login") salir();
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
function salir() {
  sessionStorage.removeItem("municipal_token");
  window.location.replace("login.html");
}
const botonSalir = document.getElementById("btn-logout");
if (botonSalir) {
  botonSalir.addEventListener("click", salir);
  if (!sessionStorage.getItem("municipal_token")) salir();
}

function actualizarOpciones(id, valores) {
  const select = document.getElementById(id);
  const anterior = select.value;
  select.length = 1;
  for (const valor of [...new Set(valores)].sort()) select.add(new Option(valor, valor));
  select.value = valores.includes(anterior) ? anterior : "";
}
function textoMapa(valor) {
  const etiqueta = document.createElement("span");
  etiqueta.textContent = valor;
  return etiqueta;
}
