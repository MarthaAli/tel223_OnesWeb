document.getElementById("btn-logout").addEventListener("click", () => {
  window.location.href = "login.html";
});

const reportesData = [
  { id: "CHA-00029", categoria: "Alumbrado", descripcion: "Luminaria quemada", ubicacion: "Miraflores", fecha: "26 / 11 / 2026", estado: "Pendiente", contacto: "70512345 · Juan Pérez", nota: "" },
  { id: "CHA-00028", categoria: "Vías", descripcion: "Bache en el pavimento", ubicacion: "San Antonio", fecha: "26 / 11 / 2026", estado: "Pendiente", contacto: "71298765 · María Condori", nota: "" },
  { id: "CHA-00027", categoria: "Limpieza", descripcion: "Acumulación de basura en la plaza", ubicacion: "Max Paredes", fecha: "25 / 11 / 2026", estado: "En atención", contacto: "68011223 · Carlos Mamani", nota: "Cuadrilla asignada" },
  { id: "CHA-00026", categoria: "Otros", descripcion: "Semáforo sin funcionamiento", ubicacion: "Villa Victoria", fecha: "24 / 11 / 2026", estado: "En atención", contacto: "76543210 · Ana Quispe", nota: "Revisión técnica en curso" },
  { id: "CHA-00025", categoria: "Vías", descripcion: "Grietas sobre el pavimento", ubicacion: "Mariscal Santa Cruz", fecha: "24 / 11 / 2026", estado: "Atendido", contacto: "72044556 · Luis Flores", nota: "Bacheo completado" },
  { id: "CHA-00024", categoria: "Alumbrado", descripcion: "Luminaria dañada", ubicacion: "Miraflores", fecha: "23 / 11 / 2026", estado: "En atención", contacto: "69988776 · Sofía Vargas", nota: "" },
  { id: "CHA-00023", categoria: "Otros", descripcion: "Banca dañada en el parque de las lobas", ubicacion: "Obrajes", fecha: "23 / 11 / 2026", estado: "Atendido", contacto: "71533442 · Pedro Rojas", nota: "Reparada" }
];

let reporteActivoId = null;

const tbody = document.getElementById("tabla-reportes-body");
const contador = document.getElementById("contador-reportes");
const modal = document.getElementById("modal-reporte");

function claseEstado(estado) {
  if (estado === "Pendiente") return "status-pill status-pendiente";
  if (estado === "En atención") return "status-pill status-atencion";
  return "status-pill status-atendido";
}

function renderizarTabla(lista) {
  tbody.textContent = "";

  if (lista.length === 0) {
    const tr = document.createElement("tr");
    const td = document.createElement("td");
    td.colSpan = 7;
    td.style.textAlign = "center";
    td.style.padding = "24px";
    td.textContent = "No se encontraron reportes con los filtros seleccionados.";
    tr.appendChild(td);
    tbody.appendChild(tr);
    contador.textContent = "Mostrando 0 reportes";
    return;
  }

  lista.forEach((rep) => {
    const tr = document.createElement("tr");

    const tdId = document.createElement("td");
    tdId.className = "code-cell";
    tdId.textContent = rep.id;

    const tdCat = document.createElement("td");
    tdCat.textContent = rep.categoria;

    const tdDesc = document.createElement("td");
    tdDesc.textContent = rep.descripcion;

    const tdUbi = document.createElement("td");
    tdUbi.textContent = rep.ubicacion;

    const tdFecha = document.createElement("td");
    tdFecha.textContent = rep.fecha;

    const tdEstado = document.createElement("td");
    const badge = document.createElement("span");
    badge.className = claseEstado(rep.estado);
    badge.textContent = rep.estado;
    tdEstado.appendChild(badge);

    const tdAcciones = document.createElement("td");
    const grupo = document.createElement("div");
    grupo.className = "action-group";

    const btnVer = document.createElement("button");
    btnVer.type = "button";
    btnVer.className = "icon-btn";
    btnVer.title = "Ver y gestionar reporte";
    btnVer.innerHTML = '<i data-lucide="eye"></i>';
    btnVer.addEventListener("click", () => abrirModal(rep.id));

    grupo.appendChild(btnVer);
    tdAcciones.appendChild(grupo);

    tr.append(tdId, tdCat, tdDesc, tdUbi, tdFecha, tdEstado, tdAcciones);
    tbody.appendChild(tr);
  });

  contador.textContent = `Mostrando ${lista.length} de ${reportesData.length} reportes`;
  lucide.createIcons();
}

function aplicarFiltros() {
  const texto = document.getElementById("filtro-busqueda").value.toLowerCase().trim();
  const cat = document.getElementById("filtro-categoria").value;
  const est = document.getElementById("filtro-estado").value;
  const zona = document.getElementById("filtro-zona").value;

  const filtrados = reportesData.filter((r) => {
    const coincideTexto =
      r.id.toLowerCase().includes(texto) ||
      r.descripcion.toLowerCase().includes(texto) ||
      r.ubicacion.toLowerCase().includes(texto);
    const coincideCat = !cat || r.categoria === cat;
    const coincideEst = !est || r.estado === est;
    const coincideZona = !zona || r.ubicacion === zona;
    return coincideTexto && coincideCat && coincideEst && coincideZona;
  });

  renderizarTabla(filtrados);
}

function abrirModal(id) {
  const rep = reportesData.find((r) => r.id === id);
  if (!rep) return;

  reporteActivoId = id;
  document.getElementById("modal-titulo").textContent = `Reporte ${rep.id}`;
  document.getElementById("modal-categoria").textContent = rep.categoria;
  document.getElementById("modal-ubicacion").textContent = rep.ubicacion;
  document.getElementById("modal-fecha").textContent = rep.fecha;
  document.getElementById("modal-contacto").textContent = rep.contacto;
  document.getElementById("modal-descripcion").textContent = rep.descripcion;
  document.getElementById("modal-select-estado").value = rep.estado;
  document.getElementById("modal-nota").value = rep.nota || "";

  modal.showModal();
  lucide.createIcons();
}

document.getElementById("btn-cerrar-modal").addEventListener("click", () => modal.close());
document.getElementById("btn-cancelar-modal").addEventListener("click", () => modal.close());

document.getElementById("form-gestion-reporte").addEventListener("submit", (e) => {
  e.preventDefault();
  const rep = reportesData.find((r) => r.id === reporteActivoId);
  if (rep) {
    rep.estado = document.getElementById("modal-select-estado").value;
    rep.nota = document.getElementById("modal-nota").value.trim();
  }
  modal.close();
  aplicarFiltros();
});

["filtro-busqueda", "filtro-categoria", "filtro-estado", "filtro-zona"].forEach((id) => {
  document.getElementById(id).addEventListener("input", aplicarFiltros);
  document.getElementById(id).addEventListener("change", aplicarFiltros);
});

lucide.createIcons();
renderizarTabla(reportesData);