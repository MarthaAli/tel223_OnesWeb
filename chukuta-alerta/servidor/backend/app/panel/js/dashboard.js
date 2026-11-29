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

async function cargarDashboard() {
  const { kpis, porZona, puntos } = await ChukutaAPI.obtenerResumenDashboard();
  for (const [clave, valor] of Object.entries(kpis)) {
    document.getElementById("kpi-" + clave).textContent = valor;
  }
  renderizarBarras(porZona);
  for (const punto of puntos) {
    L.marker(punto.coords, { icon: punto.tipo === "roja" ? iconoZonaRoja : iconoReporteUrbano })
      .bindPopup(textoMapa(punto.titulo)).addTo(mapaDashboard);
  }
}
cargarDashboard().catch(error => alert(error.message));
