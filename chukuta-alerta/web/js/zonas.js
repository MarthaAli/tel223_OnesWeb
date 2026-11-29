document.getElementById("btn-logout").addEventListener("click", () => {
  window.location.href = "login.html";
});

const zonasData = [
  {
    id: "ZR-001",
    zona: "Max Paredes",
    reportes: 6,
    estado: "Validada",
    // Polígono que cubre varias cuadras alrededor de Av. Buenos Aires / Max Paredes
    poligono: [
      [-16.4892, -68.1515],
      [-16.4885, -68.1462],
      [-16.4928, -68.1450],
      [-16.4945, -68.1498],
      [-16.4922, -68.1525]
    ],
    detalles: [
      { fecha: "26/11/2026", texto: "Asaltos frecuentes cerca de la Av. Buenos Aires por falta de luz." },
      { fecha: "25/11/2026", texto: "Callejón oscuro sin patrullaje nocturno." },
      { fecha: "24/11/2026", texto: "Grupo sospechoso merodeando paradas de minibús." }
    ]
  },
  {
    id: "ZR-002",
    zona: "Villa Victoria",
    reportes: 4,
    estado: "Validada",
    // Polígono que cubre el sector de cuadras en Villa Victoria
    poligono: [
      [-16.4842, -68.1455],
      [-16.4838, -68.1402],
      [-16.4878, -68.1395],
      [-16.4886, -68.1445]
    ],
    detalles: [
      { fecha: "26/11/2026", texto: "Robo de celulares en gradas de acceso principal." },
      { fecha: "23/11/2026", texto: "Falta de iluminación en pasaje peatonal." }
    ]
  },
  {
    id: "ZR-003",
    zona: "Sopocachi",
    reportes: 1,
    estado: "Rechazada",
    poligono: [
      [-16.5090, -68.1305],
      [-16.5088, -68.1265],
      [-16.5120, -68.1262],
      [-16.5122, -68.1302]
    ],
    detalles: [
      { fecha: "24/11/2026", texto: "Reporte duplicado sin ubicación exacta." }
    ]
  },
  {
    id: "ZR-004",
    zona: "San Antonio",
    reportes: 1,
    estado: "En revisión",
    // Polígono en revisión (se muestra en rojo tenue/punteado para diferenciarlo de las validadas)
    poligono: [
      [-16.4942, -68.1205],
      [-16.4938, -68.1158],
      [-16.4975, -68.1152],
      [-16.4980, -68.1198]
    ],
    detalles: [
      { fecha: "25/11/2026", texto: "Esquina con poca visibilidad y reportes de inseguridad en la noche." }
    ]
  },
  {
    id: "ZR-005",
    zona: "Miraflores",
    reportes: 1,
    estado: "Rechazada",
    poligono: [
      [-16.5000, -68.1230],
      [-16.4998, -68.1190],
      [-16.5030, -68.1188],
      [-16.5032, -68.1228]
    ],
    detalles: [
      { fecha: "23/11/2026", texto: "Incidente aislado ya atendido por módulo policial." }
    ]
  }
];

let zonaActivaId = null;

// Inicializar mapa centrado en La Paz con OpenStreetMap
const mapa = L.map("mapa-zonas").setView([-16.4925, -68.1365], 13);
L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
  maxZoom: 19,
  attribution: "&copy; OpenStreetMap contributors"
}).addTo(mapa);

const capaZonas = L.layerGroup().addTo(mapa);

function dibujarZonasEnMapa(lista) {
  capaZonas.clearLayers();

  lista.forEach((z) => {
    // Solo mostramos zonas rojas (Validadas o En revisión); nunca azules ni rechazadas
    if (z.estado === "Rechazada") return;

    const esValidada = z.estado === "Validada";

    const area = L.polygon(z.poligono, {
      color: "#E34F63",
      fillColor: "#E34F63",
      fillOpacity: esValidada ? 0.34 : 0.14,
      weight: esValidada ? 2.5 : 1.8,
      dashArray: esValidada ? null : "6, 6",
      lineJoin: "round"
    });

    area.on("mouseover", function () {
      this.setStyle({ fillOpacity: esValidada ? 0.48 : 0.25, weight: 3 });
    });

    area.on("mouseout", function () {
      this.setStyle({ fillOpacity: esValidada ? 0.34 : 0.14, weight: esValidada ? 2.5 : 1.8 });
    });

    area.bindPopup(
      `<strong>${z.zona}</strong><br>Estado: ${z.estado}<br>${z.reportes} reporte(s) en el sector`
    );

    capaZonas.addLayer(area);
  });
}

const tbody = document.getElementById("tabla-zonas-body");
const contador = document.getElementById("contador-zonas");
const modal = document.getElementById("modal-zona");

function claseEstadoZona(estado) {
  if (estado === "Validada") return "status-pill status-atendido";
  if (estado === "En revisión") return "status-pill status-pendiente";
  return "status-pill status-rechazada";
}

function renderizarTablaZonas(lista) {
  tbody.textContent = "";

  if (lista.length === 0) {
    const tr = document.createElement("tr");
    const td = document.createElement("td");
    td.colSpan = 5;
    td.style.textAlign = "center";
    td.style.padding = "24px";
    td.textContent = "No se encontraron zonas con los filtros seleccionados.";
    tr.appendChild(td);
    tbody.appendChild(tr);
    contador.textContent = "Mostrando 0 zonas";
    return;
  }

  lista.forEach((z) => {
    const tr = document.createElement("tr");

    const tdId = document.createElement("td");
    tdId.className = "code-cell";
    tdId.textContent = z.id;

    const tdZona = document.createElement("td");
    tdZona.textContent = z.zona;

    const tdRep = document.createElement("td");
    const pillCount = document.createElement("span");
    pillCount.className = z.reportes >= 4 ? "report-count-pill high" : "report-count-pill";
    pillCount.textContent = z.reportes;
    tdRep.appendChild(pillCount);

    const tdEst = document.createElement("td");
    const badge = document.createElement("span");
    badge.className = claseEstadoZona(z.estado);
    badge.textContent = z.estado;
    tdEst.appendChild(badge);

    const tdAcc = document.createElement("td");
    const btnVer = document.createElement("button");
    btnVer.type = "button";
    btnVer.className = "icon-btn";
    btnVer.title = "Ver reportes y validar zona";
    btnVer.innerHTML = '<i data-lucide="eye"></i>';
    btnVer.addEventListener("click", () => abrirModalZona(z.id));
    tdAcc.appendChild(btnVer);

    tr.append(tdId, tdZona, tdRep, tdEst, tdAcc);
    tbody.appendChild(tr);
  });

  const totalReportes = lista.reduce((acc, item) => acc + item.reportes, 0);
  contador.textContent = `Mostrando ${lista.length} zonas (${totalReportes} reportes)`;
  lucide.createIcons();
}

function aplicarFiltrosZonas() {
  const texto = document.getElementById("filtro-zona-texto").value.toLowerCase().trim();
  const est = document.getElementById("filtro-zona-estado").value;
  const nombre = document.getElementById("filtro-zona-nombre").value;

  const filtradas = zonasData.filter((z) => {
    const coincideTexto = z.id.toLowerCase().includes(texto) || z.zona.toLowerCase().includes(texto);
    const coincideEst = !est || z.estado === est;
    const coincideNombre = !nombre || z.zona === nombre;
    return coincideTexto && coincideEst && coincideNombre;
  });

  renderizarTablaZonas(filtradas);
  dibujarZonasEnMapa(filtradas);
}

function abrirModalZona(id) {
  const z = zonasData.find((item) => item.id === id);
  if (!z) return;

  zonaActivaId = id;
  document.getElementById("modal-zona-titulo").textContent = `Zona ${z.id} — ${z.zona}`;
  document.getElementById("modal-zona-nombre").textContent = z.zona;
  document.getElementById("modal-zona-total").textContent = `${z.reportes} reporte(s)`;
  document.getElementById("modal-zona-estado-select").value = z.estado;

  const listaContenedor = document.getElementById("modal-zona-lista");
  listaContenedor.textContent = "";

  z.detalles.forEach((det) => {
    const card = document.createElement("div");
    card.className = "zone-report-item";

    const meta = document.createElement("p");
    meta.className = "zone-report-meta";
    meta.textContent = `Reporte recibido · ${det.fecha}`;

    const desc = document.createElement("p");
    desc.textContent = det.texto;

    card.append(meta, desc);
    listaContenedor.appendChild(card);
  });

  modal.showModal();
  lucide.createIcons();
}

document.getElementById("btn-cerrar-modal-zona").addEventListener("click", () => modal.close());
document.getElementById("btn-cancelar-modal-zona").addEventListener("click", () => modal.close());

document.getElementById("form-gestion-zona").addEventListener("submit", (e) => {
  e.preventDefault();
  const z = zonasData.find((item) => item.id === zonaActivaId);
  if (z) {
    z.estado = document.getElementById("modal-zona-estado-select").value;
  }
  modal.close();
  aplicarFiltrosZonas();
});

["filtro-zona-texto", "filtro-zona-estado", "filtro-zona-nombre"].forEach((id) => {
  document.getElementById(id).addEventListener("input", aplicarFiltrosZonas);
  document.getElementById(id).addEventListener("change", aplicarFiltrosZonas);
});

lucide.createIcons();
aplicarFiltrosZonas();