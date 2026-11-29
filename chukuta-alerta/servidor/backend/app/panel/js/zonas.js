let zonasData = [];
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
    // Solo mostramos zonas rojas (Validadas o Pendiente); nunca azules ni rechazadas
    if (z.estado === "Rechazada") return;

    const esValidada = z.estado === "Validada";

    const area = L.circleMarker(z.coords, {
      radius: 9,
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

    area.bindPopup(textoMapa(`${z.zona} · ${z.estado}`));

    capaZonas.addLayer(area);
  });
}

const tbody = document.getElementById("tabla-zonas-body");
const contador = document.getElementById("contador-zonas");
const modal = document.getElementById("modal-zona");

function claseEstadoZona(estado) {
  if (estado === "Validada") return "status-pill status-atendido";
  if (estado === "Pendiente") return "status-pill status-pendiente";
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
  window.lucide?.createIcons();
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
  window.lucide?.createIcons();
}

document.getElementById("btn-cerrar-modal-zona").addEventListener("click", () => modal.close());
document.getElementById("btn-cancelar-modal-zona").addEventListener("click", () => modal.close());

document.getElementById("form-gestion-zona").addEventListener("submit", async (e) => {
  e.preventDefault();
  const z = zonasData.find((item) => item.id === zonaActivaId);
  if (z) {
    const boton = e.submitter;
    if (boton) boton.disabled = true;
    try {
      await ChukutaAPI.dictaminarZona(z.id, document.getElementById("modal-zona-estado-select").value);
      await cargar();
    } catch (error) {
      alert(error.message);
      return;
    } finally {
      if (boton) boton.disabled = false;
    }
  }
  modal.close();
  aplicarFiltrosZonas();
});

["filtro-zona-texto", "filtro-zona-estado", "filtro-zona-nombre"].forEach((id) => {
  document.getElementById(id).addEventListener("input", aplicarFiltrosZonas);
  document.getElementById(id).addEventListener("change", aplicarFiltrosZonas);
});

window.lucide?.createIcons();

async function cargar() {
  zonasData = await ChukutaAPI.listarZonas();
  actualizarOpciones("filtro-zona-nombre", zonasData.map(z => z.zona));
  document.getElementById("kpi-reg").textContent = zonasData.length;
  document.getElementById("kpi-val").textContent = zonasData.filter(fila => fila.estado === "Validada").length;
  document.getElementById("kpi-rev").textContent = zonasData.filter(fila => fila.estado === "Pendiente").length;
  document.getElementById("kpi-rec").textContent = zonasData.filter(fila => fila.estado === "Rechazada").length;
  aplicarFiltrosZonas();
}
cargar().catch(error => alert(error.message));
