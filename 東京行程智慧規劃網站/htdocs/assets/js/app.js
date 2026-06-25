const dashboard = document.querySelector('.dashboard');

async function postForm(data) {
  const response = await fetch('api.php', { method: 'POST', body: data });
  return response.json();
}

if (dashboard) {
  const itineraryId = dashboard.dataset.itinerary;
  const day = dashboard.dataset.day;
  const points = window.ITINERARY_POINTS || [];

  function drawFallbackRouteMap(mapElement) {
    if (!points.length) {
      mapElement.innerHTML = '<div class="map-fallback">目前這一天還沒有景點。</div>';
      return;
    }

    const lats = points.map((point) => point.lat);
    const lngs = points.map((point) => point.lng);
    let minLat = Math.min(...lats);
    let maxLat = Math.max(...lats);
    let minLng = Math.min(...lngs);
    let maxLng = Math.max(...lngs);

    if (Math.abs(maxLat - minLat) < 0.01) {
      minLat -= 0.01;
      maxLat += 0.01;
    }
    if (Math.abs(maxLng - minLng) < 0.01) {
      minLng -= 0.01;
      maxLng += 0.01;
    }

    const plotted = points.map((point, index) => {
      const x = 10 + ((point.lng - minLng) / (maxLng - minLng)) * 80;
      const y = 12 + ((maxLat - point.lat) / (maxLat - minLat)) * 72;
      return { ...point, index, x, y };
    });
    const polyline = plotted.map((point) => `${point.x},${point.y}`).join(' ');

    mapElement.innerHTML = `
      <div class="simple-map">
        <svg viewBox="0 0 100 100" aria-hidden="true">
          <defs>
            <pattern id="mapGrid" width="10" height="10" patternUnits="userSpaceOnUse">
              <path d="M 10 0 L 0 0 0 10" fill="none" stroke="rgba(15,118,110,.16)" stroke-width=".35"/>
            </pattern>
          </defs>
          <rect width="100" height="100" fill="url(#mapGrid)"></rect>
          <polyline points="${polyline}" fill="none" stroke="#0f766e" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"></polyline>
        </svg>
        ${plotted.map((point) => `
          <button class="simple-map-pin" style="left:${point.x}%;top:${point.y}%;" title="${point.name}">
            <span>${point.index + 1}</span>
            <small>${point.name}</small>
          </button>
        `).join('')}
      </div>
    `;
  }

  function loadLeaflet() {
    if (window.L) return Promise.resolve(true);

    return new Promise((resolve) => {
      const link = document.createElement('link');
      link.rel = 'stylesheet';
      link.href = 'https://unpkg.com/leaflet@1.9.4/dist/leaflet.css';
      document.head.appendChild(link);

      const script = document.createElement('script');
      script.src = 'https://unpkg.com/leaflet@1.9.4/dist/leaflet.js';
      script.async = true;
      script.onload = () => resolve(true);
      script.onerror = () => resolve(false);
      document.head.appendChild(script);

      setTimeout(() => resolve(!!window.L), 4500);
    });
  }

  async function initMap() {
    const mapElement = document.querySelector('#itineraryMap');
    if (!mapElement) return;

    drawFallbackRouteMap(mapElement);
    const leafletReady = await loadLeaflet();

    if (!leafletReady || !window.L) {
      return;
    }

    mapElement.innerHTML = '';
    if (!window.L) {
      return;
    }

    const fallbackCenter = [35.681236, 139.767125];
    const map = L.map(mapElement, { scrollWheelZoom: false }).setView(fallbackCenter, 12);
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      maxZoom: 19,
      attribution: '&copy; OpenStreetMap contributors'
    }).addTo(map);

    if (!points.length) {
      L.marker(fallbackCenter).addTo(map).bindPopup('目前這一天還沒有景點');
      return;
    }

    const latLngs = points.map((point) => [point.lat, point.lng]);
    points.forEach((point, index) => {
      const marker = L.marker([point.lat, point.lng], {
        icon: L.divIcon({
          className: 'route-marker',
          html: `<span>${index + 1}</span>`,
          iconSize: [32, 32],
          iconAnchor: [16, 16],
          popupAnchor: [0, -16]
        })
      }).addTo(map);
      marker.bindPopup(`<strong>${index + 1}. ${point.name}</strong><br>${point.category} · ${point.area}<br>${point.time || ''}`);
    });

    if (latLngs.length > 1) {
      L.polyline(latLngs, { color: '#0f766e', weight: 4, opacity: 0.85 }).addTo(map);
    }
    map.fitBounds(L.latLngBounds(latLngs).pad(0.25));
    setTimeout(() => map.invalidateSize(), 100);
  }

  initMap();

  document.querySelectorAll('[data-remove-item]').forEach((button) => {
    button.addEventListener('click', async () => {
      const data = new FormData();
      data.append('action', 'remove_item');
      data.append('item_id', button.dataset.removeItem);
      data.append('itinerary_id', itineraryId);
      data.append('day', day);
      const result = await postForm(data);
      if (result.ok) location.reload();
      else alert(result.message || '刪除失敗');
    });
  });

  document.querySelectorAll('[data-add-spot]').forEach((button) => {
    button.addEventListener('click', async () => {
      const data = new FormData();
      data.append('action', 'add_spot');
      data.append('itinerary_id', itineraryId);
      data.append('spot_id', button.dataset.addSpot);
      data.append('day', day);
      const result = await postForm(data);
      if (result.ok) location.reload();
      else alert(result.message || '新增失敗');
    });
  });

  const searchInput = document.querySelector('#spotSearch');
  const categoryFilter = document.querySelector('#categoryFilter');
  const results = document.querySelector('#searchResults');
  let searchTimer = null;

  async function runSearch() {
    const q = encodeURIComponent(searchInput.value.trim());
    const category = encodeURIComponent(categoryFilter.value);
    if (!q && !category) {
      results.innerHTML = '';
      return;
    }
    const response = await fetch(`api.php?action=search_spots&q=${q}&category=${category}`);
    const data = await response.json();
    results.innerHTML = (data.spots || []).map((spot) => `
      <article class="search-card">
        <div><strong>${spot.name}</strong><span>${spot.category} · ${spot.area} · 評分 ${spot.rating}</span></div>
        <button class="button mini" data-search-add="${spot.id}">加入今天</button>
      </article>
    `).join('');
    results.querySelectorAll('[data-search-add]').forEach((button) => {
      button.addEventListener('click', async () => {
        const data = new FormData();
        data.append('action', 'add_spot');
        data.append('itinerary_id', itineraryId);
        data.append('spot_id', button.dataset.searchAdd);
        data.append('day', day);
        const result = await postForm(data);
        if (result.ok) location.reload();
      });
    });
  }

  searchInput?.addEventListener('input', () => {
    clearTimeout(searchTimer);
    searchTimer = setTimeout(runSearch, 250);
  });
  categoryFilter?.addEventListener('change', runSearch);

  const dialog = document.querySelector('#preferencesDialog');
  const includeSuburbsInput = document.querySelector('input[name="include_suburbs"]');
  const suburbAreaInputs = document.querySelectorAll('input[name="suburb_areas[]"]');

  suburbAreaInputs.forEach((input) => {
    input.addEventListener('change', () => {
      if (input.checked && includeSuburbsInput) {
        includeSuburbsInput.checked = true;
      }
    });
  });

  includeSuburbsInput?.addEventListener('change', () => {
    if (!includeSuburbsInput.checked) {
      suburbAreaInputs.forEach((input) => {
        input.checked = false;
      });
    }
  });

  document.querySelector('[data-open-preferences]')?.addEventListener('click', () => dialog.showModal());
  document.querySelector('[data-save-preferences]')?.addEventListener('click', async (event) => {
    event.preventDefault();
    const form = event.target.closest('form');
    const data = new FormData(form);
    data.append('action', 'save_preferences');
    const result = await postForm(data);
    if (result.ok) location.href = 'dashboard.php?day=1';
    else alert(result.message || '儲存失敗');
  });
}
