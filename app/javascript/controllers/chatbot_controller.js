import { Controller } from "@hotwired/stimulus"

const claveHistorial = "rubipticos.chatbot.historial"
const claveAnterior = "rubipticos.chatbot.nodo"

export default class extends Controller {
  static targets = ["panel", "conversacion", "marco", "estado"]

  connect() {
    this.historial = this.leerHistorial()
  }

  abrir(event) {
    if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return

    event.preventDefault()
    if (this.panelTarget.open) return
    this.panelTarget.showModal()
    if (this.pendiente) return

    const url = new URL(event.currentTarget.href)
    const ultimo = this.historial.at(-1)
    if (ultimo) url.searchParams.set("nodo", ultimo.clave)
    const claves = new Set(this.historial.slice(0, -1).map((turno) => turno.clave))
    for (const clave of claves) url.searchParams.append("historial[]", clave)

    this.cargar(url.href, { restaurar: true })
  }

  elegir(event) {
    const enlace = event.target.closest("[data-chatbot-opcion]")
    if (!enlace || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return

    event.preventDefault()
    if (this.pendiente) return

    this.cargar(enlace.href, { eleccion: enlace.textContent.trim() })
  }

  recibir() {
    const solicitud = this.pendiente
    if (!solicitud) return
    this.pendiente = null
    this.estadoTarget.hidden = true

    const actual = this.marcoTarget.querySelector("template[data-chatbot-clave]")
    if (!actual) {
      this.conversacionTarget.replaceChildren()
      return
    }

    const clave = actual.dataset.chatbotClave
    if (solicitud.restaurar) {
      this.reconstruir(actual)
    } else {
      const turno = { clave, eleccion: solicitud.eleccion }
      this.historial.push(turno)
      this.conversacionTarget.append(this.burbujas(turno, actual))
    }
    this.guardarHistorial()

    if (this.panelTarget.open) {
      const conversacion = this.conversacionTarget
      conversacion.lastElementChild?.focus({ preventScroll: true })
      conversacion.scrollTop = conversacion.scrollHeight
    }
  }

  fallar(event) {
    if (!this.pendiente) return

    event.preventDefault()
    const estabaAbriendo = this.pendiente.restaurar
    this.pendiente = null
    this.estadoTarget.textContent = estabaAbriendo
      ? "No se pudo cargar la guía. Cerrá el panel y volvé a abrirlo."
      : "No se pudo cargar el tema. Volvé a elegir la respuesta."
    this.estadoTarget.hidden = false
  }

  cerrar() {
    if (this.panelTarget.open) this.panelTarget.close()
  }

  cargar(url, solicitud) {
    this.pendiente = solicitud
    this.estadoTarget.textContent = "Cargando la guía…"
    this.estadoTarget.hidden = false
    if (this.marcoTarget.src === url) this.marcoTarget.reload()
    else this.marcoTarget.src = url
  }

  reconstruir(actual) {
    const plantillas = new Map(
      Array.from(this.marcoTarget.querySelectorAll("template[data-chatbot-historico]"),
        (plantilla) => [plantilla.dataset.chatbotHistorico, plantilla])
    )
    const clave = actual.dataset.chatbotClave
    plantillas.set(clave, actual)

    if (this.historial.length) this.historial.at(-1).clave = clave
    else this.historial.push({ clave, eleccion: null })

    this.conversacionTarget.replaceChildren(
      ...this.historial.map((turno) => this.burbujas(turno, plantillas.get(turno.clave)))
    )
  }

  burbujas(turno, plantilla) {
    const fragmento = document.createDocumentFragment()
    if (turno.eleccion) {
      const respuesta = this.burbuja("jugador", "Vos")
      const eleccion = document.createElement("p")
      eleccion.className = "chatbot-mensaje"
      eleccion.textContent = turno.eleccion
      respuesta.append(eleccion)
      fragmento.append(respuesta)
    }

    const mensaje = this.burbuja("asistente", "Asistente")
    mensaje.tabIndex = -1
    if (plantilla) {
      mensaje.append(plantilla.content.cloneNode(true))
    } else {
      mensaje.append(document.createTextNode("Este tema ya no está disponible."))
    }
    fragmento.append(mensaje)
    return fragmento
  }

  burbuja(tipo, autor) {
    const elemento = document.createElement("div")
    elemento.className = `chatbot-burbuja chatbot-burbuja--${tipo}`
    const etiqueta = document.createElement("span")
    etiqueta.className = "visually-hidden"
    etiqueta.textContent = autor + ": "
    elemento.append(etiqueta)
    return elemento
  }

  leerHistorial() {
    try {
      const turnos = JSON.parse(sessionStorage.getItem(claveHistorial))
      if (Array.isArray(turnos)) {
        return turnos.filter((turno) => typeof turno?.clave === "string" &&
          (turno.eleccion === null || typeof turno.eleccion === "string"))
      }
      const clave = sessionStorage.getItem(claveAnterior)
      if (clave) return [{ clave, eleccion: null }]
    } catch {
      // La guía también funciona cuando el navegador bloquea el almacenamiento.
    }
    return []
  }

  guardarHistorial() {
    try {
      sessionStorage.setItem(claveHistorial, JSON.stringify(this.historial))
    } catch {
      // El panel conserva la conversación en memoria mientras se siga en la página.
    }
  }
}
