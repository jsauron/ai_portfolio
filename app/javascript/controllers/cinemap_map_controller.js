import { Controller } from "@hotwired/stimulus"

const TYPE_LABELS = {
  flatrate: "Streaming",
  rent: "Location",
  buy: "Achat"
}

export default class extends Controller {
  static targets = ["map", "loadingBar", "movieCount", "yearSelect", "importNotice"]
  static values = {
    year: Number,
    token: String,
    dataUrl: String,
    statusUrl: String,
    importing: Boolean
  }

  connect() {
    this.pollTimer = null
    this.waitForMapbox(() => this.initMap())
  }

  disconnect() {
    if (this.pollTimer) window.clearInterval(this.pollTimer)
  }

  changeYear(event) {
    const year = event.target.value
    window.location.assign(`/cinemap/movies/${year}`)
  }

  waitForMapbox(callback, attempts = 0) {
    if (window.mapboxgl) {
      callback()
      return
    }
    if (attempts > 50) {
      console.error("Mapbox GL failed to load")
      return
    }
    window.setTimeout(() => this.waitForMapbox(callback, attempts + 1), 100)
  }

  initMap() {
    mapboxgl.accessToken = this.tokenValue
    this.mapInstance = new mapboxgl.Map({
      container: this.mapTarget,
      style: "mapbox://styles/mapbox/standard",
      projection: "globe",
      center: [20, 20],
      zoom: 1.5
    })

    this.mapInstance.addControl(new mapboxgl.NavigationControl(), "bottom-right")
    this.mapInstance.on("load", () => {
      this.mapInstance.setFog({
        color: "rgb(186, 210, 235)",
        "high-color": "rgb(36, 92, 223)",
        "horizon-blend": 0.02,
        "space-color": "rgb(11, 11, 25)",
        "star-intensity": 0.6
      })
      this.setupLayers()
      this.updateMovies(this.dataUrlValue)
      if (this.importingValue) this.startImportPolling()
    })
  }

  setupLayers() {
    this.mapInstance.addSource("movies", {
      type: "geojson",
      data: { type: "FeatureCollection", features: [] },
      cluster: true,
      clusterMaxZoom: 14,
      clusterRadius: 50
    })

    this.mapInstance.addLayer({
      id: "movie-points",
      type: "circle",
      source: "movies",
      paint: {
        "circle-color": ["step", ["coalesce", ["get", "point_count"], 1], "#00bfff", 5, "#e63e6d", 10, "#ff0000"],
        "circle-radius": ["step", ["coalesce", ["get", "point_count"], 1], 15, 10, 22, 20, 30],
        "circle-blur": 0.6,
        "circle-stroke-color": "rgba(255,255,255,0.3)",
        "circle-stroke-width": 2
      }
    })

    this.mapInstance.addLayer({
      id: "movies-count",
      type: "symbol",
      source: "movies",
      layout: {
        "text-field": ["case", ["has", "point_count"], ["get", "point_count_abbreviated"], "1"],
        "text-font": ["Open Sans Bold"],
        "text-size": 12,
        "text-anchor": "center"
      },
      paint: { "text-color": "#ffffff" }
    })

    this.mapInstance.on("click", "movie-points", (event) => this.openPopup(event))
    this.mapInstance.on("mouseenter", "movie-points", () => {
      this.mapInstance.getCanvas().style.cursor = "pointer"
    })
    this.mapInstance.on("mouseleave", "movie-points", () => {
      this.mapInstance.getCanvas().style.cursor = ""
    })
  }

  openPopup(event) {
    const feature = event.features[0]
    if (feature.properties.cluster) {
      const clusterId = feature.properties.cluster_id
      this.mapInstance.getSource("movies").getClusterLeaves(clusterId, 100, 0, (error, leaves) => {
        if (error) return console.error(error)
        let html = '<div class="cinemap-demo__cluster-popup">'
        leaves.forEach((leaf) => {
          html += `<div class="cinemap-demo__cluster-card">${this.buildPopupHTML(leaf.properties)}</div>`
        })
        html += "</div>"
        new mapboxgl.Popup({ maxWidth: "460px" })
          .setLngLat(feature.geometry.coordinates)
          .setHTML(html)
          .addTo(this.mapInstance)
      })
    } else {
      new mapboxgl.Popup()
        .setLngLat(feature.geometry.coordinates)
        .setHTML(this.buildPopupHTML(feature.properties))
        .addTo(this.mapInstance)
    }
  }

  buildPopupHTML(props) {
    const streaming = typeof props.streaming === "string" ? JSON.parse(props.streaming) : (props.streaming || [])
    let html = ""
    if (props.poster) {
      html += `<img class="cinemap-demo__popup-poster" src="https://image.tmdb.org/t/p/w200${props.poster}" alt="${props.title}">`
    }
    html += `<div class="cinemap-demo__popup-title">${props.title}</div>`
    html += '<div class="cinemap-demo__popup-streaming">'
    html += '<p class="cinemap-demo__popup-streaming-title">Où le regarder · France</p>'
    if (streaming.length) {
      html += '<div class="cinemap-demo__popup-providers">'
      streaming.forEach((provider) => {
        html += `<div class="cinemap-demo__provider-row">
          <span class="cinemap-demo__provider-dot cinemap-demo__provider-dot--${provider.type}"></span>
          <span class="cinemap-demo__provider-name">${provider.name}</span>
          <span class="cinemap-demo__provider-type">${TYPE_LABELS[provider.type] || provider.type}</span>
        </div>`
      })
      html += "</div>"
      if (props.watch_url) {
        html += `<a class="cinemap-demo__watch-cta" href="${props.watch_url}" target="_blank" rel="noopener noreferrer">Voir où regarder</a>`
        html += '<p class="cinemap-demo__watch-attribution">Liens vers Netflix, Prime Video, etc. via TMDB · données JustWatch</p>'
      }
    } else {
      html += '<p class="cinemap-demo__popup-empty">Aucune disponibilité répertoriée en France pour ce film (données TMDB).</p>'
    }
    html += "</div>"
    return html
  }

  updateMovies(url) {
    this.showLoadingBar()
    fetch(url)
      .then((response) => response.json())
      .then((movies) => {
        if (movies.length === 0) {
          this.startImportPolling()
          this.movieCountTarget.textContent = "…"
          this.resetLoadingBar()
          return
        }

        this.stopImportPolling()
        this.renderMovies(movies)
      })
      .catch((error) => {
        console.error(error)
        this.resetLoadingBar()
      })
  }

  renderMovies(movies) {
    this.animateCounter(movies.length, 1200)
    const geojson = {
      type: "FeatureCollection",
      features: movies.map((movie) => ({
        type: "Feature",
        geometry: { type: "Point", coordinates: [movie.longitude, movie.latitude] },
        properties: {
          title: movie.title,
          poster: movie.poster,
          streaming: JSON.stringify(movie.streaming),
          watch_url: movie.watch_url
        }
      }))
    }
    this.mapInstance.getSource("movies").setData(geojson)
    this.finishLoadingBar()
  }

  startImportPolling() {
    if (this.pollTimer || !this.hasStatusUrlValue) return
    this.setImportNoticeVisible(true)

    this.pollTimer = window.setInterval(() => {
      fetch(this.statusUrlValue)
        .then((response) => response.json())
        .then((payload) => {
          if (payload.ready && payload.count > 0) {
            this.stopImportPolling()
            this.updateMovies(this.dataUrlValue)
          }
        })
        .catch((error) => console.error(error))
    }, 3000)
  }

  stopImportPolling() {
    if (this.pollTimer) {
      window.clearInterval(this.pollTimer)
      this.pollTimer = null
    }
    this.setImportNoticeVisible(false)
  }

  setImportNoticeVisible(visible) {
    if (!this.hasImportNoticeTarget) return
    this.importNoticeTarget.classList.toggle("cinemap-demo__import-notice--hidden", !visible)
  }

  animateCounter(target, duration = 1000) {
    const startTime = performance.now()
    const update = (currentTime) => {
      const progress = Math.min((currentTime - startTime) / duration, 1)
      this.movieCountTarget.textContent = Math.floor(progress * target)
      if (progress < 1) {
        requestAnimationFrame(update)
      } else {
        this.movieCountTarget.textContent = target
      }
    }
    requestAnimationFrame(update)
  }

  showLoadingBar() {
    const bar = this.loadingBarTarget
    bar.style.opacity = "1"
    bar.style.transition = "transform 0.2s ease"
    bar.style.transform = "scaleX(0)"
  }

  finishLoadingBar() {
    let progress = 0
    const interval = window.setInterval(() => {
      progress += 0.05
      this.setLoadingProgress(progress)
      if (progress >= 1) window.clearInterval(interval)
    }, 20)
    window.setTimeout(() => this.hideLoadingBar(), 300)
  }

  setLoadingProgress(ratio) {
    this.loadingBarTarget.style.transform = `scaleX(${Math.min(Math.max(ratio, 0), 1)})`
  }

  hideLoadingBar() {
    const bar = this.loadingBarTarget
    bar.style.transition = "transform 0.3s ease, opacity 0.5s ease 0.3s"
    bar.style.transform = "scaleX(1)"
    bar.style.opacity = "0"
  }

  resetLoadingBar() {
    this.setLoadingProgress(0)
    this.hideLoadingBar()
  }
}
