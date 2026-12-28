import { Controller } from "@hotwired/stimulus"
import * as echarts from "echarts"

// Draws an Apache ECharts chart from the options ChartsHelper puts in
// data-echart-options-value, and adds what JSON can't carry: colors for light
// or dark mode, units in the tooltip, and a zoom slider that opens on the
// latest days when there are more than fit (dayWidth pixels each, at most
// visibleDays). A legend too wide for one line (six series on a phone) wraps,
// and the chart grows by those lines instead of paging the legend with arrows.
//
// A tracker search morphs the page: the chart keeps its drawing and is given
// the new options instead of being emptied by the morph.
//
// Series with a role (ChartsHelper#amount_chart_options) get their color from
// ROLE_COLORS for the page's light or dark mode: soft teal for wet, amber for
// dry, darker shades for hotel days and the dashed 7-day averages, violet for
// the weight, orange and blue for the day's high and low temperature. Of those two,
// only the hottest day in view and the last one carry their number; the rest show it on tap.
//
// A plain chart (options.plain, the Stats page) is one series: no legend, and its labels as given.
//
// Connects to data-controller="echart"
const ROLE_COLORS = {
  light: { wet: "#5bb5aa", wet_hotel: "#2f7d75", dry: "#ecc06a", dry_hotel: "#b98a2e", wet_avg: "#1f5c56", dry_avg: "#7d5a14", weight: "#6f62c8", temp_high: "#c2410c", temp_low: "#0369a1" },
  dark: { wet: "#4fa69c", wet_hotel: "#2b6f68", dry: "#d9ad57", dry_hotel: "#a57b28", wet_avg: "#d3f1ec", dry_avg: "#f8e6b8", weight: "#b3a9f2", temp_high: "#fb923c", temp_low: "#38bdf8" }
}

export default class extends Controller {
  static values = { options: Object, visibleDays: Number, dayWidth: { type: Number, default: 15 } }

  connect() {
    this.height = this.element.clientHeight
    this.chart = echarts.init(this.element)
    this.element.chart = this.chart // for the PNG download and the system tests
    this.chart.on("datazoom", () => {
      cancelAnimationFrame(this.frame)
      this.frame = requestAnimationFrame(() => this.chart?.setOption({ series: this.temperatureLabels() }))
    })
    this.draw()

    this.resizeObserver = new ResizeObserver(() => {
      if (this.legendLines() !== this.lines) this.draw()
      else this.chart.resize()
    })
    this.resizeObserver.observe(this.element)
    this.themeObserver = new MutationObserver(() => this.chart.setOption(this.colors()))
    this.themeObserver.observe(document.documentElement, { attributes: true, attributeFilter: ["class"] })
  }

  disconnect() {
    this.resizeObserver.disconnect()
    this.themeObserver.disconnect()
    cancelAnimationFrame(this.frame)
    this.chart.dispose()
    this.chart = null
    delete this.element.chart
    this.element.style.height = `${this.height}px`
  }

  optionsValueChanged() {
    if (this.chart) this.draw()
  }

  // turbo:before-morph-element: takes the new page's options, keeps the drawing.
  keep(event) {
    if (event.target !== this.element) return
    event.preventDefault()
    this.element.setAttribute("data-echart-options-value", event.detail.newElement.getAttribute("data-echart-options-value"))
  }

  // How many lines ECharts wraps the legend onto: each item is a 25px swatch,
  // 5px, its name and a 10px gap, inside 5px of padding on either side.
  legendLines() {
    if (this.optionsValue.plain) return 0
    const context = document.createElement("canvas").getContext("2d")
    context.font = `12px ${getComputedStyle(document.body).fontFamily}`
    const width = this.element.clientWidth - 10
    let lines = 1, x = 0
    for (const { name } of this.optionsValue.series) {
      const item = 25 + 5 + context.measureText(name).width + 10
      if (x > 0 && x + item - 10 > width) { lines++; x = 0 }
      x += item
    }
    return lines
  }

  draw() {
    const options = structuredClone(this.optionsValue)
    this.lines = this.legendLines()
    this.element.style.height = `${this.height + Math.max(0, this.lines - 1) * 22}px`
    this.chart.resize()

    const days = [options.xAxis].flat()[0]?.data?.length || 0
    const fit = Math.max(5, Math.floor(this.element.clientWidth / this.dayWidthValue))
    const visible = Math.min(this.visibleDaysValue || days, fit)
    const zoom = this.zoom = days > visible
    const axisNames = [options.yAxis].flat().some(axis => axis.name) // drawn above the chart

    options.series.forEach(series => {
      if (series.unit) series.tooltip = { valueFormatter: value => (value == null ? "–" : `${value} ${series.unit}`) }
    })
    Object.assign(options, {
      backgroundColor: "transparent",
      textStyle: { fontFamily: getComputedStyle(document.body).fontFamily },
      legend: { top: 0, show: !options.plain },
      tooltip: { trigger: "axis", axisPointer: { type: "shadow" }, confine: true },
      // The °C scale stands beside the weight's, so its numbers need a little more room.
      grid: { left: 12, right: options.yAxis?.[2] ? 24 : 12, top: (axisNames ? 34 : 14) + this.lines * 22, bottom: zoom ? 44 : 12, containLabel: true },
      dataZoom: zoom ? [
        { type: "inside", startValue: days - visible, endValue: days - 1, minValueSpan: 4 },
        { type: "slider", height: 18, bottom: 8, startValue: days - visible, endValue: days - 1, brushSelect: false }
      ] : []
    })
    this.chart.setOption(options, { notMerge: true })
    this.chart.setOption(this.colors())
    this.chart.setOption({ series: this.temperatureLabels() })
  }

  // The series with the high of the hottest day in view, and the high and low of the
  // last day in view, written on the chart. Every other series stays as it is ({}).
  temperatureLabels() {
    const zoom = this.chart.getOption().dataZoom?.[0]
    const high = this.optionsValue.series.find(({ role }) => role === "temp_high")
    if (!high) return this.optionsValue.series.map(() => ({}))
    const start = zoom?.startValue ?? 0, end = zoom?.endValue ?? high.data.length - 1
    let hottest = -1, last = -1
    for (let day = start; day <= end; day++) {
      if (high.data[day] == null) continue
      last = day
      if (hottest < 0 || high.data[day] > high.data[hottest]) hottest = day
    }
    return this.optionsValue.series.map(({ role, data }) => {
      if (role !== "temp_high" && role !== "temp_low") return {}
      return { data: data.map((value, day) => (day === last || (day === hottest && role === "temp_high") ? { value, label: { show: true } } : value)) }
    })
  }

  // Text and gridline colors for the page's light or dark mode.
  colors() {
    const dark = document.documentElement.classList.contains("dark")
    const text = dark ? "#e5e7eb" : "#374151"
    const muted = dark ? "#cbd5e1" : "#4b5563"
    const line = dark ? "#334155" : "#e5e7eb"
    const shade = dark ? "rgba(148, 163, 184, 0.1)" : "rgba(148, 163, 184, 0.12)"
    const axis = { nameTextStyle: { color: muted, fontWeight: "bold" }, axisLabel: { color: muted }, axisLine: { lineStyle: { color: line } }, splitLine: { lineStyle: { color: line } } }
    const axes = key => [this.optionsValue[key]].flat().map(() => axis)
    // "26/09/14" → "09/14", unless the chart spans more than one year.
    const dates = [this.optionsValue.xAxis].flat()[0]?.data || []
    const oneYear = dates.length === 0 || dates[0].slice(0, 2) === dates[dates.length - 1].slice(0, 2)
    const dateLabel = { color: muted, fontSize: 11, hideOverlap: true, formatter: value => (oneYear && !this.optionsValue.plain ? value.slice(3) : value) }
    const roles = ROLE_COLORS[dark ? "dark" : "light"]
    const series = this.optionsValue.series.map(({ role, type }) => {
      const color = roles[role]
      if (!color) return {}
      if (type === "bar") return { itemStyle: { color } }
      if (role === "weight") return { lineStyle: { color }, itemStyle: { color, borderColor: dark ? "#1e293b" : "#ffffff" }, label: { color, textBorderColor: dark ? "#1e293b" : "#ffffff", textBorderWidth: 3 } }
      if (role.startsWith("temp_")) {
        const badge = dark ? { temp_high: "#9a3412", temp_low: "#075985" }[role] : color
        return { lineStyle: { color, shadowColor: dark ? "#1e293b" : "#ffffff", shadowBlur: 3 }, itemStyle: { color },
                 label: { formatter: "{c}°", color: "#ffffff", backgroundColor: badge, padding: [2, 4], borderRadius: 4, fontWeight: "bold", fontSize: 11 } }
      }
      // The dashed averages get a thin halo in the background color, to stay readable over the bars.
      return { lineStyle: { color, shadowColor: dark ? "rgba(15, 23, 42, 0.9)" : "rgba(255, 255, 255, 0.95)", shadowBlur: 4 }, itemStyle: { color } }
    })
    const yAxis = axes("yAxis").map(a => ({ ...a, splitLine: { lineStyle: { color: line, type: "dashed" } } }))
    const weighted = this.optionsValue.series.find(series => series.role === "weight")
    if (weighted && yAxis[1]) yAxis[1] = { ...yAxis[1], axisLabel: { color: roles.weight } }
    if (yAxis[2]) yAxis[2] = { ...yAxis[2], axisLabel: { color: roles.temp_high }, splitLine: { show: false } }
    return {
      legend: { textStyle: { color: text } },
      xAxis: axes("xAxis").map(a => ({ ...a, axisLabel: dateLabel, axisTick: { show: false }, splitArea: { areaStyle: { color: ["transparent", shade] } } })),
      yAxis,
      series,
      // Only restyles the slider: a dataZoom entry here would create one when there is none.
      ...(this.zoom ? { dataZoom: [{}, { textStyle: { color: muted }, borderColor: line }] } : {})
    }
  }
}
