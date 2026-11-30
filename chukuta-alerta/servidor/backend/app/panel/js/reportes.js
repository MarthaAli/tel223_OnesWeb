let reportesData = [];
let reporteActivoId = null;

const tbody = document.getElementById("tabla-reportes-body");
const contador = document.getElementById("contador-reportes");
const modal = document.getElementById("modal-reporte");

function claseEstado(estado) {
  if (estado === "Recibido") return "status-pill status-pendiente";
  if (estado === "En revisión") return "status-pill status-atencion";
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
  window.lucide?.createIcons();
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

const contenedorFoto = document.getElementById("modal-foto");
let cargaFoto;
let urlFoto;

function limpiarFoto() {
  cargaFoto?.abort();
  if (urlFoto) URL.revokeObjectURL(urlFoto);
  urlFoto = null;
  contenedorFoto.replaceChildren();
}

async function mostrarFoto(rep) {
  limpiarFoto();
  if (!rep.foto_url) {
    contenedorFoto.textContent = "Sin fotografía adjunta en el servidor";
    return;
  }

  const solicitud = new AbortController();
  cargaFoto = solicitud;
  contenedorFoto.textContent = "Cargando fotografía…";
  try {
    const respuesta = await fetch(rep.foto_url, {
      headers: { Authorization: `Bearer ${sessionStorage.getItem("municipal_token")}` },
      signal: solicitud.signal,
      mode: "same-origin",
      redirect: "error"
    });
    if (!respuesta.ok) throw new Error(`HTTP ${respuesta.status}`);
    const archivo = await respuesta.blob();
    if (solicitud.signal.aborted) return;
    urlFoto = URL.createObjectURL(archivo);
    const imagen = new Image();
    imagen.alt = `Fotografía del reporte ${rep.id}`;
    imagen.onerror = () => {
      if (!solicitud.signal.aborted) contenedorFoto.textContent = "El archivo no es una imagen legible";
    };
    imagen.src = urlFoto;
    contenedorFoto.replaceChildren(imagen);
  } catch (error) {
    if (!solicitud.signal.aborted) contenedorFoto.textContent = `No se pudo cargar la fotografía (${error.message})`;
  }
}

modal.addEventListener("close", limpiarFoto);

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
  mostrarFoto(rep);
  window.lucide?.createIcons();
}

document.getElementById("btn-cerrar-modal").addEventListener("click", () => modal.close());
document.getElementById("btn-cancelar-modal").addEventListener("click", () => modal.close());

document.getElementById("form-gestion-reporte").addEventListener("submit", async (e) => {
  e.preventDefault();
  const rep = reportesData.find((r) => r.id === reporteActivoId);
  if (rep) {
    const boton = e.submitter;
    if (boton) boton.disabled = true;
    try {
      await ChukutaAPI.actualizarReporte(rep.id, { estado: document.getElementById("modal-select-estado").value, nota: document.getElementById("modal-nota").value.trim() });
      await cargar();
    } catch (error) {
      alert(error.message);
      return;
    } finally {
      if (boton) boton.disabled = false;
    }
  }
  modal.close();
  aplicarFiltros();
});

["filtro-busqueda", "filtro-categoria", "filtro-estado", "filtro-zona"].forEach((id) => {
  document.getElementById(id).addEventListener("input", aplicarFiltros);
  document.getElementById(id).addEventListener("change", aplicarFiltros);
});

window.lucide?.createIcons();

async function cargar() {
  reportesData = await ChukutaAPI.listarReportes();
  actualizarOpciones("filtro-categoria", reportesData.map(r => r.categoria));
  actualizarOpciones("filtro-zona", reportesData.map(r => r.ubicacion));
  document.getElementById("kpi-total").textContent = reportesData.length;
  document.getElementById("kpi-pend").textContent = reportesData.filter(fila => fila.estado === "Recibido").length;
  document.getElementById("kpi-aten").textContent = reportesData.filter(fila => fila.estado === "En revisión").length;
  document.getElementById("kpi-listos").textContent = reportesData.filter(fila => fila.estado === "Atendido").length;
  aplicarFiltros();
}
cargar().catch(error => alert(error.message));
