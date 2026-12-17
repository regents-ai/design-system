// Adapted from Autolaunch's CallComparison. Sample actual SVG geometry so the
// chart owns its scales, gaps, colours and labels, even across unequal windows.
const active = new WeakMap()
const still = el => document.hidden || el.closest("[data-motion='reduced']") ||
  matchMedia("(prefers-reduced-motion: reduce), (forced-colors: active)").matches

function shape(svg) {
  const {width, height} = svg.viewBox.baseVal
  const marks = []
  for (const mark of svg.querySelectorAll("[data-chart-line], [data-chart-bar]")) {
    const style = getComputedStyle(mark)
    if (mark.hasAttribute("data-chart-bar")) {
      const box = mark.getBBox()
      if (!box.height) continue
      const color = mark.hasAttribute("data-tone") ? style.color : style.fill
      marks.push({color, x: box.x / width, y: box.y / height, w: box.width / width, h: box.height / height})
    } else {
      const length = mark.getTotalLength()
      if (!length) continue
      const line = Array.from({length: 161}, (_, i) => {
        const p = mark.getPointAtLength(length * i / 160)
        return [p.x / width, p.y / height]
      })
      marks.push({color: style.stroke, line})
    }
  }
  return marks
}

function sample(marks, fraction) {
  const index = fraction * marks.length
  const mark = marks[Math.floor(index)]
  const u = index % 1
  if (!mark.line) return {x: mark.x + mark.w * u, y: mark.y + Math.random() * mark.h, color: mark.color}
  const i = u * (mark.line.length - 1)
  const a = mark.line[Math.floor(i)], b = mark.line[Math.ceil(i)]
  return {x: a[0] + (b[0] - a[0]) * (i % 1), y: a[1] + (b[1] - a[1]) * (i % 1), color: mark.color}
}

export function stopPlot(svg) {
  active.get(svg)?.finish()
}

// Take the old shape immediately before changing the SVG, then call the
// returned function once after the redraw. The canvas exists only in flight.
export function capturePlot(svg) {
  if (!svg || still(svg)) return () => stopPlot(svg)
  const box = svg.getBoundingClientRect()
  if (!box.width || !box.height || box.bottom < 0 || box.top > innerHeight) return () => stopPlot(svg)
  const before = shape(svg)
  return (next = svg) => {
    if (next !== svg) stopPlot(svg)
    if (!next) return
    svg = next
    const root = svg.parentElement
    if (!svg.isConnected || !before.length || still(svg)) return stopPlot(svg)
    const after = shape(svg)
    if (!after.length) return stopPlot(svg)
    if (JSON.stringify(before) === JSON.stringify(after)) return

    const previous = active.get(svg)?.dots
    stopPlot(svg)
    const canvas = document.createElement("canvas")
    const ctx = canvas.getContext("2d")
    if (!ctx) return
    const scale = Math.min(devicePixelRatio, 2)
    canvas.width = Math.round(box.width * scale)
    canvas.height = Math.round(box.height * scale)
    canvas.className = "rg-chart__particles"
    canvas.setAttribute("aria-hidden", "true")
    const bars = [...before, ...after].some(mark => !mark.line)
    const count = Math.round(Math.min(9000, box.width * (bars ? 12 : 3)))
    const dots = Array.from({length: count}, (_, i) => {
      const u = (i + .5) / count
      const from = previous?.[Math.floor(u * previous.length)] ?? sample(before, u)
      const to = sample(after, u)
      return {x: from.x, y: from.y, color: from.color, startX: from.x, startY: from.y, to,
        dx: (Math.random() - .5) * (bars ? .2 : .08), dy: (Math.random() - .5) * (bars ? .54 : .3),
        size: (.65 + Math.random() * .9) * scale, delay: u * .15 + Math.random() * .08}
    })
    let frame
    function finish() {
      cancelAnimationFrame(frame)
      document.removeEventListener("visibilitychange", finish)
      canvas.remove()
      delete root.dataset.chartMoving
      root.style.removeProperty("--rg-ink")
      active.delete(svg)
    }
    const start = performance.now()
    function paint(now) {
      const elapsed = (now - start) / (bars ? 860 : 660)
      if (elapsed >= 1 || !canvas.isConnected || !svg.isConnected || still(root)) return finish()
      const reveal = Math.max(0, (elapsed - .72) / .28)
      root.style.setProperty("--rg-ink", String(reveal))
      ctx.clearRect(0, 0, canvas.width, canvas.height)
      for (const p of dots) {
        const t = Math.min(1, Math.max(0, (elapsed - p.delay) / .77))
        const spread = Math.sin(Math.PI * t)
        const mix = t * t * (3 - 2 * t)
        p.x = p.startX + (p.to.x - p.startX) * mix + p.dx * spread
        p.y = p.startY + (p.to.y - p.startY) * mix + p.dy * spread
        if (t > .5) p.color = p.to.color
        ctx.fillStyle = p.color
        ctx.globalAlpha = (.9 - .42 * spread) * (1 - reveal)
        ctx.fillRect(p.x * canvas.width, p.y * canvas.height, p.size, p.size)
      }
      frame = requestAnimationFrame(paint)
    }
    active.set(svg, {dots, finish})
    document.addEventListener("visibilitychange", finish)
    root.append(canvas)
    root.dataset.chartMoving = ""
    paint(start)
  }
}

export function nearest(across, at) {
  let best = 0
  across.forEach((x, i) => { if (Math.abs(x - at) < Math.abs(across[best] - at)) best = i })
  return best
}

// Read the same formatted numbers as the accessible table. Save the default
// readout before inspecting and put it back before LiveView patches the page.
export function chartCursor(root) {
  const events = new AbortController()
  const on = (name, fn) => root.addEventListener(name, fn, {signal: events.signal})
  const rows = () => [...root.querySelectorAll("tr[data-chart-point]")]
  const plot = () => root.querySelector("[data-chart-plot]")
  const readout = part => root.querySelector('[data-chart-readout="' + part + '"]')
  let saved, at, byKey = false
  const show = i => {
    const row = rows()[i]
    if (!row || at === i) return
    const figure = readout("figure"), time = readout("time")
    saved ??= [figure.textContent, time.textContent]
    at = i
    root.dataset.chartAt = String(i)
    root.style.setProperty("--rg-chart-x", row.dataset.x)
    figure.textContent = row.querySelector("td").textContent.trim()
    time.textContent = row.querySelector("th").textContent.trim()
  }
  const release = () => {
    if (!saved) return
    readout("figure").textContent = saved[0]
    readout("time").textContent = saved[1]
    saved = at = undefined
    delete root.dataset.chartAt
    root.style.removeProperty("--rg-chart-x")
  }
  function prepare() {
    const area = plot()
    if (area) area.tabIndex = 0
  }
  function follow(e) {
    if (!plot()?.contains(e.target)) return release()
    const box = root.querySelector(".rg-chart__lines").getBoundingClientRect()
    const x = (e.clientX - box.left) / box.width * 100
    show(nearest(rows().map(row => Number(row.dataset.x)), x))
  }
  on("pointermove", follow)
  on("pointerdown", e => { byKey = false; follow(e) })
  on("pointerleave", e => { if (e.pointerType !== "touch") release() })
  on("focusin", e => { if (e.target === plot() && at === undefined) show(rows().length - 1) })
  on("focusout", release)
  on("keydown", e => {
    byKey = true
    if (e.target !== plot()) return
    const last = rows().length - 1, from = at ?? last
    const to = {ArrowLeft: from - 1, ArrowRight: from + 1, Home: 0, End: last}[e.key]
    if (to === undefined) return
    e.preventDefault()
    show(Math.min(last, Math.max(0, to)))
  })
  prepare()
  return {release, prepare, byKey: () => byKey, destroy: () => events.abort()}
}

const plotOf = root => root.querySelector(".rg-chart__lines > svg")
export const ParticleChart = {
  mounted() {
    this.cursor = chartCursor(this.el)
  },
  beforeUpdate() {
    this.cursor.release()
    const svg = plotOf(this.el)
    if (this.cursor.byKey()) stopPlot(svg)
    else this.redraw = capturePlot(svg)
  },
  updated() {
    this.cursor.prepare()
    this.redraw?.(plotOf(this.el))
    this.redraw = undefined
  },
  disconnected() { stopPlot(plotOf(this.el)) },
  destroyed() {
    stopPlot(plotOf(this.el))
    this.cursor.destroy()
  },
}
