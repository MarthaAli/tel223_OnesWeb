document.getElementById("btn-logout").addEventListener("click", () => {
  window.location.href = "login.html";
});

const resumenZonas = [
  { zona: "Max Paredes", zonasRojas: 6, reportesUrbanos: 8 },
  { zona: "Villa Victoria", zonasRojas: 4, reportesUrbanos: 6 },
  { zona: "Sopocachi", zonasRojas: 1, reportesUrbanos: 5 },
  { zona: "Miraflores", zonasRojas: 1, reportesUrbanos: 5 },
  { zona: "San Antonio", zonasRojas: 1, reportesUrbanos: 2 },
  { zona: "Obrajes", zonasRojas: 0, reportesUrbanos: 3 }
];

function renderizarBarras(datos) {
  const contenedor = document.getElementById("lista-barras-zonas");
  contenedor.textContent = "";

  const maxValor = Math.max(
    ...datos.map((d) => Math.max(d.zonasRojas, d.reportesUrbanos)),
    1
  );

  datos.forEach((item) => {
    const fila = document.createElement("div");
    fila.className = "bar-row";

    const meta = document.createElement("div");
    meta.className = "bar-meta";

    const nombreZona = document.createElement("span");
    nombreZona.className = "bar-zone";
    nombreZona.textContent = item.zona;

    const conteos = document.createElement("div");
    conteos.className = "bar-counts";

    const spanRojo = document.createElement("span");
    spanRojo.className = "count-red";
    spanRojo.textContent = `Rojas: ${item.zonasRojas}`;

    const spanAzul = document.createElement("span");
    spanAzul.className = "count-blue";
    spanAzul.textContent = `Urbanos: ${item.reportesUrbanos}`;

    conteos.append(spanRojo, spanAzul);
    meta.append(nombreZona, conteos);

    const tracks = document.createElement("div");
    tracks.className = "bar-tracks";

    const trackRojo = document.createElement("div");
    trackRojo.className = "track";
    const fillRojo = document.createElement("div");
    fillRojo.className = "fill-red";
    fillRojo.style.width = `${(item.zonasRojas / maxValor) * 100}%`;
    trackRojo.appendChild(fillRojo);

    const trackAzul = document.createElement("div");
    trackAzul.className = "track";
    const fillAzul = document.createElement("div");
    fillAzul.className = "fill-blue";
    fillAzul.style.width = `${(item.reportesUrbanos / maxValor) * 100}%`;
    trackAzul.appendChild(fillAzul);

    tracks.append(trackRojo, trackAzul);
    fila.append(meta, tracks);
    contenedor.appendChild(fila);
  });
}

renderizarBarras(resumenZonas);

// Mapa de OpenStreetMap centrado en La Paz
const mapaDashboard = L.map("mapa-dashboard").setView([-16.4980, -68.1340], 13);
L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
  maxZoom: 19,
  attribution: "&copy; OpenStreetMap contributors"
}).addTo(mapaDashboard);

// Iconos SVG idénticos a Figma (Escudo rojo para Zona Roja / Barrera azul para Reporte Urbano)
const iconoZonaRoja = L.divIcon({
  className: "",
  html: `<div class="custom-map-pin roja">
    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
      <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/>
      <line x1="12" y1="8" x2="12" y2="12"/>
      <line x1="12" y1="16" x2="12.01" y2="16"/>
    </svg>
  </div>`,
  iconSize: [32, 32],
  iconAnchor: [16, 16]
});

const iconoReporteUrbano = L.divIcon({
  className: "",
  html: `<div class="custom-map-pin urbano">
    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
      <rect x="2" y="6" width="20" height="8" rx="1"/>
      <path d="M17 14v7"/>
      <path d="M7 14v7"/>
      <path d="M17 3v3"/>
      <path d="M7 3v3"/>
      <path d="M10 14 2.3 6.3"/>
      <path d="m14 6 7.7 7.7"/>
      <path d="m8 6 8 8"/>
    </svg>
  </div>`,
  iconSize: [32, 32],
  iconAnchor: [16, 16]
});

// Puntos de ejemplo (luego vendrán desde ChukutaAPI.obtenerResumenDashboard)
const puntosDashboard = [
  { coords: [-16.4915, -68.1485], tipo: "roja", titulo: "Max Paredes · Zona de riesgo (6 reportes)" },
  { coords: [-16.4865, -68.1430], tipo: "roja", titulo: "Villa Victoria · Zona de riesgo (4 reportes)" },
  { coords: [-16.4960, -68.1510], tipo: "roja", titulo: "El Tejar · Alerta de inseguridad" },
  { coords: [-16.5015, -68.1210], tipo: "urbano", titulo: "Miraflores · Luminaria quemada" },
  { coords: [-16.4960, -68.1180], tipo: "urbano", titulo: "San Antonio · Bache en el pavimento" },
  { coords: [-16.5085, -68.1275], tipo: "urbano", titulo: "Sopocachi · Semáforo dañado" },
  { coords: [-16.5230, -68.1120], tipo: "urbano", titulo: "Obrajes · Banca dañada" }
];

puntosDashboard.forEach((p) => {
  const icono = p.tipo === "roja" ? iconoZonaRoja : iconoReporteUrbano;
  L.marker(p.coords, { icon: icono })
    .bindPopup(`<strong>${p.titulo}</strong>`)
    .addTo(mapaDashboard);
});