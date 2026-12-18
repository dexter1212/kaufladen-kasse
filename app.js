(() => {
  "use strict";

  // MARK: - Farben & Katalog (1:1 wie Product.swift & Categories.swift)

  const TOY_COLORS = {
    toyRed: "#ff6161",
    toyOrange: "#ffa333",
    toyYellow: "#ffd640",
    toyGreen: "#5cc76b",
    toyBlue: "#5ca6f5",
    toyPurple: "#b080ed",
    toyPink: "#ff8cbf",
    toyBrown: "#cc9966",
    toyTeal: "#4dc7bf"
  };

  const TOY_COLOR_LIST = [
    TOY_COLORS.toyRed,
    TOY_COLORS.toyOrange,
    TOY_COLORS.toyYellow,
    TOY_COLORS.toyGreen,
    TOY_COLORS.toyBlue,
    TOY_COLORS.toyPurple,
    TOY_COLORS.toyPink,
    TOY_COLORS.toyBrown,
    TOY_COLORS.toyTeal
  ];

  const CATEGORIES = [
    {
      id: "obst",
      name: "Obst",
      emojis: ["🍎", "🍌", "🍓"],
      color: "#ffb326",
      light: "#ffd06b",
      products: [
        { name: "Apfel", barcode: "100001", price: 1, emoji: "🍎", color: TOY_COLORS.toyRed },
        { name: "Banane", barcode: "100003", price: 2, emoji: "🍌", color: TOY_COLORS.toyYellow },
        { name: "Erdbeere", barcode: "200001", price: 2, emoji: "🍓", color: TOY_COLORS.toyRed },
        { name: "Trauben", barcode: "200002", price: 3, emoji: "🍇", color: TOY_COLORS.toyPurple },
        { name: "Orange", barcode: "200003", price: 2, emoji: "🍊", color: TOY_COLORS.toyOrange },
        { name: "Birne", barcode: "200004", price: 1, emoji: "🍐", color: TOY_COLORS.toyGreen },
        { name: "Wassermelone", barcode: "200005", price: 4, emoji: "🍉", color: TOY_COLORS.toyGreen },
        { name: "Kirschen", barcode: "200006", price: 3, emoji: "🍒", color: TOY_COLORS.toyRed }
      ]
    },
    {
      id: "gemuese",
      name: "Gemüse",
      emojis: ["🥕", "🥦", "🍅"],
      color: "#4dad47",
      light: "#78c973",
      products: [
        { name: "Karotte", barcode: "100002", price: 1, emoji: "🥕", color: TOY_COLORS.toyOrange },
        { name: "Tomate", barcode: "200011", price: 2, emoji: "🍅", color: TOY_COLORS.toyRed },
        { name: "Gurke", barcode: "200012", price: 1, emoji: "🥒", color: TOY_COLORS.toyGreen },
        { name: "Brokkoli", barcode: "200013", price: 2, emoji: "🥦", color: TOY_COLORS.toyGreen },
        { name: "Paprika", barcode: "200014", price: 2, emoji: "🫑", color: TOY_COLORS.toyGreen },
        { name: "Kartoffel", barcode: "200015", price: 1, emoji: "🥔", color: TOY_COLORS.toyBrown },
        { name: "Mais", barcode: "200016", price: 2, emoji: "🌽", color: TOY_COLORS.toyYellow },
        { name: "Salat", barcode: "200017", price: 2, emoji: "🥬", color: TOY_COLORS.toyGreen },
        { name: "Zwiebel", barcode: "200018", price: 1, emoji: "🧅", color: TOY_COLORS.toyBrown }
      ]
    },
    {
      id: "backwaren",
      name: "Backwaren",
      emojis: ["🥐", "🥖", "🥨"],
      color: "#b88047",
      light: "#d4a472",
      products: [
        { name: "Brezel", barcode: "200021", price: 2, emoji: "🥨", color: TOY_COLORS.toyBrown },
        { name: "Croissant", barcode: "200022", price: 2, emoji: "🥐", color: TOY_COLORS.toyOrange },
        { name: "Baguette", barcode: "200023", price: 3, emoji: "🥖", color: TOY_COLORS.toyBrown },
        { name: "Brot", barcode: "100007", price: 3, emoji: "🍞", color: TOY_COLORS.toyOrange },
        { name: "Bagel", barcode: "200024", price: 2, emoji: "🥯", color: TOY_COLORS.toyBrown },
        { name: "Waffel", barcode: "200025", price: 3, emoji: "🧇", color: TOY_COLORS.toyYellow },
        { name: "Fladenbrot", barcode: "200026", price: 2, emoji: "🫓", color: TOY_COLORS.toyBrown },
        { name: "Sandwich", barcode: "200027", price: 4, emoji: "🥪", color: TOY_COLORS.toyOrange }
      ]
    },
    {
      id: "tierprodukte",
      name: "Tierprodukte",
      emojis: ["🥚", "🧀", "🐟"],
      color: "#ed5c5c",
      light: "#f58989",
      products: [
        { name: "Fisch", barcode: "200031", price: 5, emoji: "🐟", color: TOY_COLORS.toyBlue },
        { name: "Hähnchenkeule", barcode: "200032", price: 4, emoji: "🍗", color: TOY_COLORS.toyOrange },
        { name: "Steak", barcode: "200033", price: 7, emoji: "🥩", color: TOY_COLORS.toyRed },
        { name: "Wurst", barcode: "200034", price: 3, emoji: "🌭", color: TOY_COLORS.toyRed },
        { name: "Speck", barcode: "200035", price: 3, emoji: "🥓", color: TOY_COLORS.toyPink },
        { name: "Garnele", barcode: "200036", price: 6, emoji: "🦐", color: TOY_COLORS.toyPink },
        { name: "Eier", barcode: "100004", price: 2, emoji: "🥚", color: TOY_COLORS.toyBrown },
        { name: "Milch", barcode: "100005", price: 2, emoji: "🥛", color: TOY_COLORS.toyBlue },
        { name: "Käse", barcode: "100010", price: 5, emoji: "🧀", color: TOY_COLORS.toyYellow },
        { name: "Frischwurst", barcode: "200037", price: 4, emoji: "🍖", color: TOY_COLORS.toyRed }
      ]
    },
    {
      id: "suesswaren",
      name: "Süßwaren",
      emojis: ["🍪", "🍰", "🍩"],
      color: "#cc66cc",
      light: "#df91df",
      products: [
        { name: "Keks", barcode: "100006", price: 3, emoji: "🍪", color: TOY_COLORS.toyBrown },
        { name: "Kuchen", barcode: "100012", price: 9, emoji: "🍰", color: TOY_COLORS.toyPurple },
        { name: "Muffin", barcode: "200041", price: 3, emoji: "🧁", color: TOY_COLORS.toyPink },
        { name: "Donut", barcode: "200042", price: 2, emoji: "🍩", color: TOY_COLORS.toyPink },
        { name: "Schokolade", barcode: "200043", price: 3, emoji: "🍫", color: TOY_COLORS.toyBrown },
        { name: "Eis", barcode: "100008", price: 4, emoji: "🍦", color: TOY_COLORS.toyPink },
        { name: "Bonbon", barcode: "200044", price: 1, emoji: "🍬", color: TOY_COLORS.toyPurple },
        { name: "Lutscher", barcode: "200045", price: 1, emoji: "🍭", color: TOY_COLORS.toyPink }
      ]
    },
    {
      id: "getraenke",
      name: "Getränke",
      emojis: ["☕", "🧃", "🥤"],
      color: "#409ef2",
      light: "#78bcf7",
      products: [
        { name: "Kaffee", barcode: "200051", price: 3, emoji: "☕", color: TOY_COLORS.toyBrown },
        { name: "Tee", barcode: "200052", price: 2, emoji: "🫖", color: TOY_COLORS.toyTeal },
        { name: "Saft", barcode: "100009", price: 4, emoji: "🧃", color: TOY_COLORS.toyGreen },
        { name: "Limo", barcode: "200053", price: 2, emoji: "🥤", color: TOY_COLORS.toyRed },
        { name: "Kakao", barcode: "200054", price: 3, emoji: "🧋", color: TOY_COLORS.toyBrown },
        { name: "Fruchtdrink", barcode: "200055", price: 3, emoji: "🍹", color: TOY_COLORS.toyOrange },
        { name: "Wasser", barcode: "200056", price: 1, emoji: "💧", color: TOY_COLORS.toyBlue }
      ]
    }
  ];

  // Demo-Etiketten (inkl. 100011 Pizza, die nicht in einer Kategorie steht)
  const DEMO_PRODUCTS = [
    { name: "Apfel", barcode: "100001", price: 1, emoji: "🍎", color: TOY_COLORS.toyRed },
    { name: "Karotte", barcode: "100002", price: 1, emoji: "🥕", color: TOY_COLORS.toyOrange },
    { name: "Banane", barcode: "100003", price: 2, emoji: "🍌", color: TOY_COLORS.toyYellow },
    { name: "Ei", barcode: "100004", price: 2, emoji: "🥚", color: TOY_COLORS.toyBrown },
    { name: "Milch", barcode: "100005", price: 2, emoji: "🥛", color: TOY_COLORS.toyBlue },
    { name: "Keks", barcode: "100006", price: 3, emoji: "🍪", color: TOY_COLORS.toyBrown },
    { name: "Brot", barcode: "100007", price: 3, emoji: "🍞", color: TOY_COLORS.toyOrange },
    { name: "Eis", barcode: "100008", price: 4, emoji: "🍦", color: TOY_COLORS.toyPink },
    { name: "Saft", barcode: "100009", price: 4, emoji: "🧃", color: TOY_COLORS.toyGreen },
    { name: "Käse", barcode: "100010", price: 5, emoji: "🧀", color: TOY_COLORS.toyYellow },
    { name: "Pizza", barcode: "100011", price: 7, emoji: "🍕", color: TOY_COLORS.toyRed },
    { name: "Kuchen", barcode: "100012", price: 9, emoji: "🍰", color: TOY_COLORS.toyPurple }
  ];

  const CATALOG_BY_CODE = new Map();
  for (const cat of CATEGORIES) {
    for (const p of cat.products) CATALOG_BY_CODE.set(p.barcode, p);
  }
  for (const p of DEMO_PRODUCTS) {
    CATALOG_BY_CODE.set(p.barcode, p);
  }

  // MARK: - EAN-Validierung & FNV-1a-Hash (1:1 wie EANCode.swift)

  const EAN = {
    normalizedValidCode(raw) {
      let digits = String(raw || "").trim();
      if (digits.startsWith("]") && digits.length > 3) {
        digits = digits.slice(3);
      }
      if (!/^[0-9]+$/.test(digits)) return null;
      if (digits.length === 12) digits = "0" + digits;
      if (digits.length !== 13 && digits.length !== 8) return null;
      return this.hasValidCheckDigit(digits) ? digits : null;
    },

    hasValidCheckDigit(digits) {
      if (digits.length < 2) return false;
      let sum = 0;
      const bodyLen = digits.length - 1;
      for (let offset = 0; offset < bodyLen; offset++) {
        const digit = digits.charCodeAt(bodyLen - 1 - offset) - 48;
        sum += digit * (offset % 2 === 0 ? 3 : 1);
      }
      const check = (10 - (sum % 10)) % 10;
      return check === digits.charCodeAt(digits.length - 1) - 48;
    },

    isISBN(ean) {
      return ean.length === 13 && (ean.startsWith("978") || ean.startsWith("979"));
    },

    stableHash(code) {
      const MASK64 = 0xffffffffffffffffn;
      let hash = 0xcbf29ce484222325n;
      const prime = 0x100000001b3n;
      for (let i = 0; i < code.length; i++) {
        hash ^= BigInt(code.charCodeAt(i) & 0xff);
        hash = (hash * prime) & MASK64;
      }
      return hash;
    },

    fallbackPrice(code) {
      return Number(this.stableHash(code) % 9n) + 1;
    },

    rangePrice(code, min, max) {
      return min + Number((this.stableHash(code) >> 16n) % BigInt(max - min + 1));
    },

    colorIndex(code) {
      return Number((this.stableHash(code) >> 8n) % 9n);
    }
  };

  function formatMoney(euros) {
    return String(euros) + " €";
  }

  function productFromLearned(learned) {
    const color = TOY_COLOR_LIST[EAN.colorIndex(learned.ean) % TOY_COLOR_LIST.length];
    const emoji = learned.status === "found" ? "🛍️" : "📦";
    return {
      barcode: learned.ean,
      name: learned.name || "Artikel",
      price: Math.max(1, Math.round(learned.price || 1)),
      emoji,
      color,
      imageUrl: learned.imageUrl || null
    };
  }

  // MARK: - LocalStorage Cache

  const STORAGE_KEY = "kaufladen_learned_v1";
  const RETRY_PAUSE_MS = 20000;
  // Wird erhöht, wenn neue Quellen dazukommen: ältere Cache-Einträge werden dann einmal neu nachgeschlagen.
  const LOOKUP_VERSION = 4;

  // Realistische Ersatzpreise (ganze Euro) für Lebensmittel ohne echten Preis, nach Open-Food-Facts-Kategorie.
  const CATEGORY_PRICE_RULES = [
    { min: 4, max: 6, keys: ["coffee", "olive-oil", "spirit", "liqueur", "whisk", "vodka", "rum", "gin", "salmon", "smoked-fish", "seafood", "shrimp", "prawn", "beef", "steak"] },
    { min: 3, max: 5, keys: ["cheese", "sausage", "ham", "salami", "charcuterie", "prepared-meat", "butter", "nut", "honey", "frozen", "pizza", "meal", "fish", "meat", "wine"] },
    { min: 2, max: 4, keys: ["sauce", "ketchup", "mustard", "mayonnaise", "condiment", "spread", "breakfast-cereal", "muesli", "granola", "confectioner", "sweet", "candies", "chocolate", "cocoa", "biscuit", "cookie", "cake", "chip", "crisp", "snack", "canned", "preserve", "jam", "spice", "herb", "salt", "tea", "dessert", "ice-cream"] },
    { min: 1, max: 3, keys: ["beverage", "drink", "beer", "water", "juice", "soda", "milk", "yogurt", "yoghurt", "dairies", "dairy", "bread", "bakery", "pastries", "pasta", "noodle", "rice", "flour", "cereal-grain", "fruit", "vegetable", "egg", "legume"] }
  ];

  function categoryFallbackPrice(code, product) {
    const p = product || {};
    const tags = []
      .concat(Array.isArray(p.categories_tags) ? p.categories_tags : [])
      .concat([p.pnns_groups_2, p.pnns_groups_1].filter((x) => typeof x === "string"))
      .map((t) => String(t).toLowerCase().replace(/^[a-z]{2}:/, "").replace(/[\s_]+/g, "-"));
    // Spezifischste Kategorie zuerst (OFF listet von allgemein nach speziell).
    for (let i = tags.length - 1; i >= 0; i--) {
      for (const rule of CATEGORY_PRICE_RULES) {
        if (rule.keys.some((k) => tags[i].includes(k))) return EAN.rangePrice(code, rule.min, rule.max);
      }
    }
    return EAN.rangePrice(code, 2, 4);
  }

  function loadCache() {
    try {
      const raw = localStorage.getItem(STORAGE_KEY);
      if (!raw) return {};
      const parsed = JSON.parse(raw);
      if (!parsed || typeof parsed !== "object") return {};
      // Einmalige Umstellung: alte automatische Ersatzpreise (1–9 €) von Lebensmitteln auf realistische Preise.
      // Eltern-Preise und echte Online-Preise bleiben unberührt.
      for (const ean of Object.keys(parsed)) {
        const it = parsed[ean];
        if (it && (it.lookupVersion || 1) < 4 && !it.priceIsCustom && !it.priceFromOpenPrices
            && it.status === "found" && it.source === "Open Food Facts") {
          it.price = categoryFallbackPrice(ean, null);
          it.priceIsEstimate = true;
          it.needsRefresh = true;
        }
      }
      return parsed;
    } catch {
      return {};
    }
  }

  function saveCache(map) {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(map));
    } catch {
      // Speicher voll oder Privatmodus: ignorieren
    }
  }

  // MARK: - Web Audio (Kassen-Töne + Live-Durchsage)

  let audioCtx = null;

  function getAudioContext() {
    if (!audioCtx) {
      const Ctx = window.AudioContext || window.webkitAudioContext;
      if (Ctx) audioCtx = new Ctx();
    }
    if (audioCtx && audioCtx.state === "suspended") {
      audioCtx.resume().catch(() => {});
    }
    return audioCtx;
  }

  // iOS startet AudioContext "suspended" und gibt ihn nur innerhalb einer Benutzer-Geste frei.
  // Deshalb bei jeder frühen Geste synchron resume() + ein kurzer stummer Puffer.
  let silentBuffer = null;
  function unlockAudio() {
    const ctx = getAudioContext();
    if (!ctx) return;
    try {
      if (ctx.state !== "running") ctx.resume().catch(() => {});
      if (!silentBuffer) silentBuffer = ctx.createBuffer(1, 1, 22050);
      const src = ctx.createBufferSource();
      src.buffer = silentBuffer;
      src.connect(ctx.destination);
      src.start(0);
    } catch {
      // ignorieren
    }
  }

  for (const ev of ["touchstart", "touchend", "pointerdown", "mousedown", "click", "keydown"]) {
    window.addEventListener(ev, unlockAudio, { capture: true, passive: true });
  }

  function playTone(freq, startOffset, duration, type = "sine", gainVal = 0.16) {
    if (!state.soundOn) return;
    const ctx = getAudioContext();
    if (!ctx) return;
    if (ctx.state !== "running") {
      // Noch gesperrt: erst freigeben, dann den Ton planen (sonst geht der erste Piepston verloren).
      ctx.resume().then(() => scheduleTone(ctx, freq, startOffset, duration, type, gainVal)).catch(() => {});
      return;
    }
    scheduleTone(ctx, freq, startOffset, duration, type, gainVal);
  }

  function scheduleTone(ctx, freq, startOffset, duration, type, gainVal) {
    const now = ctx.currentTime + startOffset;
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(freq, now);
    gain.gain.setValueAtTime(0.0001, now);
    gain.gain.exponentialRampToValueAtTime(gainVal, now + 0.01);
    gain.gain.exponentialRampToValueAtTime(0.0001, now + duration);
    osc.connect(gain);
    gain.connect(ctx.destination);
    osc.start(now);
    osc.stop(now + duration + 0.02);
  }

  function playBeep() {
    playTone(1320, 0, 0.075, "sine", 0.18);
    playTone(1760, 0.06, 0.085, "sine", 0.14);
  }

  function playDeleteSound() {
    playTone(460, 0, 0.08, "triangle", 0.15);
    playTone(300, 0.06, 0.11, "triangle", 0.12);
  }

  function playCashRegister() {
    // Fröhliches Kassen-Klingeln ("Ka-Ching!")
    playTone(1046.5, 0, 0.09, "triangle", 0.18);
    playTone(1318.5, 0.07, 0.10, "triangle", 0.18);
    playTone(2093.0, 0.14, 0.36, "sine", 0.22);
    playTone(2637.0, 0.16, 0.34, "sine", 0.14);
  }

  function playUnknownSound() {
    playTone(240, 0, 0.11, "sawtooth", 0.09);
    playTone(190, 0.12, 0.14, "sawtooth", 0.09);
  }

  // MARK: - App-Zustand

  const state = {
    lines: [],
    highlightedId: null,
    lastCode: "",
    soundOn: true,
    selectedCategory: null,
    learned: loadCache(),
    sessionProducts: {},
    lookupsInFlight: new Set(),
    loadingEANs: new Set(),
    lastAttempt: {},
    cacheGeneration: 0,
    cameraOpen: false,
    parentOpen: false,
    paActive: false
  };

  // MARK: - DOM-Referenzen

  const elCartEmpty = document.getElementById("cart-empty");
  const elCartList = document.getElementById("cart-list");
  const elTotalAmount = document.getElementById("total-amount");
  const elLastCode = document.getElementById("last-code-text");
  const elParentTrigger = document.getElementById("parent-trigger");
  const elCategoriesGrid = document.getElementById("categories-grid");
  const elCategoryDetail = document.getElementById("category-detail");
  const elBtnBack = document.getElementById("btn-back");
  const elCatDetailEmoji = document.getElementById("cat-detail-emoji");
  const elCatDetailTitle = document.getElementById("cat-detail-title");
  const elProductsGrid = document.getElementById("products-grid");
  const elLoadingBadge = document.getElementById("loading-badge");
  const elFeedbackOverlay = document.getElementById("feedback-overlay");
  const elFeedbackBadge = document.getElementById("feedback-badge");
  const elSpeakArrowOverlay = document.getElementById("speak-arrow-overlay");

  const elBtnPay = document.getElementById("btn-pay");
  const elBtnCamera = document.getElementById("btn-camera");
  const elBtnPA = document.getElementById("btn-pa");

  const elCameraModal = document.getElementById("camera-modal");
  const elCameraVideo = document.getElementById("camera-video");
  const elCameraFlash = document.getElementById("camera-flash");
  const elCameraStatus = document.getElementById("camera-status");
  const elBtnCameraClose = document.getElementById("btn-camera-close");

  const elParentModal = document.getElementById("parent-modal");
  const elParentList = document.getElementById("parent-list");
  const elBtnParentClose = document.getElementById("btn-parent-close");
  const elBtnResetCache = document.getElementById("btn-reset-cache");

  // MARK: - Feedback-Overlay

  let feedbackTimer = null;
  function showFeedback(html, durationMs = 950) {
    clearTimeout(feedbackTimer);
    elFeedbackBadge.innerHTML = html;
    elFeedbackOverlay.classList.remove("hidden");
    feedbackTimer = setTimeout(() => {
      elFeedbackOverlay.classList.add("hidden");
    }, durationMs);
  }

  // MARK: - Kassen-Operationen

  function calcTotal() {
    return state.lines.reduce((sum, l) => sum + l.product.price * l.quantity, 0);
  }

  let highlightTimer = null;
  function addProduct(product) {
    const existing = state.lines.find((l) => l.product.barcode === product.barcode);
    if (existing) {
      existing.quantity += 1;
      existing.product = product;
    } else {
      state.lines.unshift({ product, quantity: 1 });
    }
    state.highlightedId = product.barcode;
    clearTimeout(highlightTimer);
    highlightTimer = setTimeout(() => {
      state.highlightedId = null;
    }, 450);
    playBeep();
    renderCart();
  }

  function removeLine(barcode) {
    state.lines = state.lines.filter((l) => l.product.barcode !== barcode);
    playDeleteSound();
    renderCart();
  }

  function clearCart(isPayment) {
    const sum = calcTotal();
    state.lines = [];
    state.highlightedId = null;
    renderCart();
    playCashRegister();
    if (isPayment && sum > 0) {
      showFeedback("💰 " + formatMoney(sum) + "<small>Bezahlt! Danke!</small>", 1200);
    } else {
      showFeedback("👋 ✨", 850);
    }
  }

  function refreshCartLines() {
    let changed = false;
    for (const line of state.lines) {
      const learned = state.learned[line.product.barcode] || state.sessionProducts[line.product.barcode];
      if (learned) {
        line.product = productFromLearned(learned);
        changed = true;
      }
    }
    if (changed) renderCart();
  }

  // MARK: - Scan-Verarbeitung & Online-Lookup

  function handleScan(rawCode) {
    const code = String(rawCode || "").trim();
    if (!code) return;
    state.lastCode = code;
    elLastCode.textContent = "⌨︎ " + code;

    const catalogProduct = CATALOG_BY_CODE.get(code);
    if (catalogProduct) {
      addProduct(catalogProduct);
      return;
    }

    const ean = EAN.normalizedValidCode(code);
    if (ean) {
      handleEAN(ean);
      return;
    }

    playUnknownSound();
    showFeedback("❓", 800);
  }

  function makePlaceholder(ean) {
    return {
      ean,
      name: EAN.isISBN(ean) ? "Buch" : "Artikel",
      price: EAN.fallbackPrice(ean),
      priceIsCustom: false,
      priceFromOpenPrices: false,
      imageUrl: null,
      source: "",
      status: "offline",
      needsRefresh: true,
      updatedAt: Date.now()
    };
  }

  function handleEAN(ean) {
    const learned = state.learned[ean];
    if (learned) {
      addProduct(productFromLearned(learned));
      const age = Date.now() - (learned.updatedAt || 0);
      let refresh = Boolean(learned.needsRefresh);
      if (learned.status === "notFound" && age > 7 * 24 * 3600 * 1000) {
        refresh = true;
      }
      if (EAN.isISBN(ean) && !learned.imageUrl && age > RETRY_PAUSE_MS) {
        refresh = true;
      }
      // Vor dem Update mit neuen Quellen (DNB-Titel/Preis, Hugendubel) gespeichert: einmal neu nachschlagen.
      if ((learned.lookupVersion || 1) < LOOKUP_VERSION && age > RETRY_PAUSE_MS) {
        refresh = true;
      }
      // Leerer Ersatz-Eintrag ohne Bild und ohne echten Preis: erneut versuchen (Eltern-Preise bleiben erhalten).
      if (!learned.priceIsCustom && !learned.imageUrl && !learned.priceFromOpenPrices && age > RETRY_PAUSE_MS) {
        refresh = true;
      }
      if (refresh) startLookup(ean, false);
      return;
    }

    const sessionItem = state.sessionProducts[ean];
    if (sessionItem) {
      addProduct(productFromLearned(sessionItem));
      startLookup(ean, false);
      return;
    }

    addProduct(productFromLearned(makePlaceholder(ean)));
    if (!state.lookupsInFlight.has(ean)) {
      startLookup(ean, true);
    }
  }

  function updateLoadingBadge() {
    elLoadingBadge.classList.toggle("hidden", state.loadingEANs.size === 0);
  }

  async function fetchWithTimeout(url, timeoutMs = 6000) {
    const ctrl = new AbortController();
    const timer = setTimeout(() => ctrl.abort(), timeoutMs);
    try {
      const res = await fetch(url, { signal: ctrl.signal, mode: "cors" });
      return res;
    } finally {
      clearTimeout(timer);
    }
  }

  function checkImageLoads(url, timeoutMs = 6000) {
    return new Promise((resolve) => {
      const img = new Image();
      let done = false;
      const finish = (ok) => {
        if (done) return;
        done = true;
        clearTimeout(timer);
        resolve(ok);
      };
      const timer = setTimeout(() => finish(false), timeoutMs);
      img.onload = () => finish(img.naturalWidth >= 20 && img.naturalHeight >= 20);
      img.onerror = () => finish(false);
      img.referrerPolicy = "no-referrer";
      img.src = url;
    });
  }

  async function firstLoadableImage(urls) {
    const list = urls.filter(Boolean);
    const results = await Promise.all(list.map((u) => checkImageLoads(u, 6000)));
    for (let i = 0; i < list.length; i++) {
      if (results[i]) return list[i];
    }
    return null;
  }

  function pickBestOFFName(p) {
    const candidates = [p.product_name_de, p.product_name, p.generic_name_de, p.brands];
    for (const c of candidates) {
      if (typeof c === "string" && c.trim()) return c.trim();
    }
    return null;
  }

  function pickBestOFFImage(p) {
    const front = p.selected_images && p.selected_images.front;
    const candidates = [
      front && front.display && front.display.de,
      front && front.small && front.small.de,
      p.image_front_url,
      p.image_url,
      p.image_front_small_url
    ];
    for (const c of candidates) {
      if (typeof c === "string" && c.trim().startsWith("https://")) return c.trim();
    }
    return null;
  }

  async function fetchOpenFacts(ean) {
    const sources = [
      { host: "world.openfoodfacts.org", name: "Open Food Facts" },
      { host: "world.openbeautyfacts.org", name: "Open Beauty Facts" },
      { host: "world.openproductsfacts.org", name: "Open Products Facts" }
    ];
    const fields = "code,product_name,product_name_de,generic_name_de,brands,image_front_url,image_front_small_url,image_url,selected_images,categories_tags,pnns_groups_1,pnns_groups_2";
    let sawNetworkError = false;

    for (const src of sources) {
      try {
        const url = "https://" + src.host + "/api/v2/product/" + ean + ".json?fields=" + fields;
        const res = await fetchWithTimeout(url, 6000);
        if (res.status === 404) continue;
        if (!res.ok) {
          sawNetworkError = true;
          continue;
        }
        const data = await res.json();
        if (data && data.status === 1 && data.product) {
          const name = pickBestOFFName(data.product);
          const imageUrl = pickBestOFFImage(data.product);
          if (name || imageUrl) {
            const isFood = src.name === "Open Food Facts";
            return { outcome: "found", name, imageUrl, source: src.name, foodProduct: isFood ? data.product : null };
          }
        }
      } catch {
        sawNetworkError = true;
      }
    }
    return { outcome: sawNetworkError ? "networkError" : "notFound", name: null, imageUrl: null, source: null };
  }

  function medianWholeEuro(prices) {
    const plausible = prices.filter((v) => typeof v === "number" && v >= 0.2 && v <= 50).sort((a, b) => a - b);
    if (!plausible.length) return null;
    const mid = Math.floor(plausible.length / 2);
    const med = plausible.length % 2 === 1 ? plausible[mid] : (plausible[mid - 1] + plausible[mid]) / 2;
    const rounded = Math.round(med);
    return Math.min(Math.max(rounded, 1), 20);
  }

  async function fetchOpenPrices(ean) {
    if (EAN.isISBN(ean)) return { euros: null, networkError: false };
    try {
      const url = "https://prices.openfoodfacts.org/api/v1/prices?product_code=" + ean + "&size=100";
      const res = await fetchWithTimeout(url, 5500);
      if (res.status === 404) return { euros: null, networkError: false };
      if (!res.ok) return { euros: null, networkError: true };
      const data = await res.json();
      const eurPrices = (data.items || [])
        .filter((it) => it && it.currency === "EUR" && typeof it.price === "number" && it.price > 0)
        // Kilopreise (z. B. 18 €/kg Käse) sind keine Packungspreise.
        .filter((it) => !it.price_per || String(it.price_per).toUpperCase() === "UNIT")
        .map((it) => it.price);
      return { euros: medianWholeEuro(eurPrices), networkError: false };
    } catch {
      return { euros: null, networkError: true };
    }
  }

  function bookCoverCandidates(isbn) {
    return [
      // AbeBooks: echte Cover als JPEG, 404 wenn kein Cover vorhanden, CORS erlaubt.
      "https://pictures.abebooks.com/isbn/" + isbn + "-de.jpg",
      // DNB-Cover: liefert Browsern inzwischen oft eine Bot-Prüfseite statt des Bildes.
      "https://portal.dnb.de/opac/mvb/cover?isbn=" + isbn,
      // Open Library: 404, wenn kein Cover vorhanden ist.
      "https://covers.openlibrary.org/b/isbn/" + isbn + "-L.jpg?default=false"
    ];
  }

  async function fetchBookInfo(isbn) {
    // Hugendubel zuerst (nur wenn genau diese ISBN getroffen wurde), DNB SRU als Fallback/Ergänzung.
    const [hug, meta] = await Promise.all([
      fetchHugendubel(isbn),
      fetchDNBMetadata(isbn)
    ]);
    const hugFound = hug.outcome === "found";
    const cover = await firstLoadableImage([
      hugFound ? hug.imageUrl : null
    ].concat(bookCoverCandidates(isbn)));

    const title = (hugFound && hug.name) || meta.title;
    const euros = (hugFound && hug.priceEuros != null) ? hug.priceEuros : meta.euros;
    if (cover || title || euros != null) {
      return {
        outcome: "found",
        name: title || "Buch",
        imageUrl: cover,
        source: (hugFound && hug.priceEuros != null) ? "Hugendubel" : "DNB",
        priceEuros: euros != null ? euros : null,
        metaFailed: meta.networkError && euros == null,
        imageFailed: !cover && navigator.onLine === false
      };
    }
    const off = await fetchOpenFacts(isbn);
    if (off.outcome === "found") return off;
    const netErr = meta.networkError || hug.outcome === "networkError" || off.outcome === "networkError" || navigator.onLine === false;
    return { outcome: netErr ? "networkError" : "notFound", name: "Buch", imageUrl: null, source: null };
  }

  /// Buchtitel (MARC 245$a) und deutscher Preis (MARC 020$c) aus der DNB-SRU-Schnittstelle.
  /// services.dnb.de sendet Access-Control-Allow-Origin: * und ist daher aus dem Browser abrufbar.
  async function fetchDNBMetadata(isbn) {
    const url = "https://services.dnb.de/sru/dnb?version=1.1&operation=searchRetrieve&query=num%3D" + isbn
      + "&recordSchema=MARC21-xml&maximumRecords=1";
    try {
      const res = await fetchWithTimeout(url, 6000);
      if (!res.ok) return { title: null, euros: null, networkError: res.status >= 500 };
      const xml = new DOMParser().parseFromString(await res.text(), "application/xml");
      if (xml.querySelector("parsererror")) return { title: null, euros: null, networkError: false };
      let title = null;
      const priceStrings = [];
      for (const df of xml.getElementsByTagName("*")) {
        const tag = df.getAttribute && df.getAttribute("tag");
        if (!tag || !/datafield$/.test(df.localName || df.nodeName)) continue;
        for (const sf of df.children) {
          const code = sf.getAttribute("code");
          const text = (sf.textContent || "").trim();
          if (tag === "245" && code === "a" && !title && text) {
            title = text.replace(/\s*[/:=]\s*$/, "").trim() || null;
          }
          if (tag === "020" && code === "c" && text) {
            const ids = [...df.children]
              .filter((x) => x.getAttribute("code") === "a" || x.getAttribute("code") === "9")
              .map((x) => (x.textContent || "").replace(/[^0-9X]/gi, ""));
            // Nur Preise, die zur gesuchten ISBN gehören (oder ohne ISBN-Angabe).
            if (!ids.length || ids.includes(isbn) || ids.includes(isbn10From13(isbn))) priceStrings.push(text);
          }
        }
      }
      return { title, euros: parseDNBPrice(priceStrings), networkError: false };
    } catch {
      return { title: null, euros: null, networkError: true };
    }
  }

  function isbn10From13(isbn13) {
    if (!isbn13.startsWith("978")) return "";
    const body = isbn13.slice(3, 12);
    let sum = 0;
    for (let i = 0; i < 9; i++) sum += (10 - i) * (body.charCodeAt(i) - 48);
    const check = (11 - (sum % 11)) % 11;
    return body + (check === 10 ? "X" : String(check));
  }

  function parseDNBPrice(strings) {
    // 1. Deutscher Preis "EUR 19.99 (DE)"
    for (const text of strings) {
      const m = /EUR\s*([0-9]+(?:[.,][0-9]{1,2})?)\s*\(DE\)/i.exec(text);
      if (m) {
        const v = parseFloat(m[1].replace(",", "."));
        if (v >= 0.2 && v <= 200) return Math.min(Math.max(Math.round(v), 1), 99);
      }
    }
    // 2. EUR-Preis ohne Länderangabe, aber kein österreichischer/Schweizer Preis
    for (const text of strings) {
      const re = /EUR\s*([0-9]+(?:[.,][0-9]{1,2})?)\s*(\((?:AT|CH)\))?/gi;
      let m;
      while ((m = re.exec(text)) !== null) {
        if (m[2]) continue;
        const v = parseFloat(m[1].replace(",", "."));
        if (v >= 0.2 && v <= 200) return Math.min(Math.max(Math.round(v), 1), 99);
      }
    }
    return null;
  }

  // MARK: - Hugendubel (Brettspiele / Non-Food), CORS-freigegeben (Access-Control-Allow-Origin: *)

  function decodeEntities(text) {
    const t = document.createElement("textarea");
    t.innerHTML = text;
    return t.value;
  }

  function wholeEurosFromText(text) {
    if (!text) return null;
    const m = /(\d+(?:\.\d{3})*(?:,\d{1,2})?|\d+(?:\.\d{1,2})?)/.exec(text);
    if (!m) return null;
    let n = m[1];
    if (n.includes(",")) n = n.replace(/\./g, "").replace(",", ".");
    const v = parseFloat(n);
    if (!(v > 0 && v <= 200)) return null;
    return Math.min(Math.max(Math.round(v), 1), 99);
  }

  async function fetchHugendubel(ean) {
    let html;
    try {
      const res = await fetchWithTimeout("https://www.hugendubel.de/de/search?q=" + ean, 6000);
      if (res.status === 404) return { outcome: "notFound" };
      if (!res.ok) return { outcome: "networkError" };
      html = await res.text();
    } catch {
      return { outcome: "networkError" };
    }
    const marker = 'class="search-item article-item"';
    const starts = [];
    let idx = html.indexOf(marker);
    while (idx !== -1) {
      starts.push(idx);
      idx = html.indexOf(marker, idx + marker.length);
    }
    if (!starts.length) return { outcome: "notFound" };
    const blocks = starts.map((a, i) => html.slice(a, i + 1 < starts.length ? starts[i + 1] : html.length));
    const hitsM = /(\d+)<!-- --> Treffer/.exec(html);
    const hits = hitsM ? parseInt(hitsM[1], 10) : null;
    const isBook = EAN.isISBN(ean);

    // Hugendubel korrigiert unbekannte ISBNs manchmal automatisch auf eine ANDERE ISBN
    // ("wasCorrectedTo"). Dann gehört der Treffer nicht zum gescannten Buch.
    const corrected = /"correctedQuery":"(\d+)"/.exec(html);
    if (corrected && corrected[1] && corrected[1] !== ean) return { outcome: "notFound" };

    let item = null;
    if (isBook) {
      // Bei Büchern zählt nur ein Treffer, in dem die ISBN selbst vorkommt (Link, Bild, Text).
      // So wird nicht das eBook oder eine andere Ausgabe mit anderem Preis übernommen.
      // ISBN muss im Link oder Cover-Bild des Treffers stehen, nicht bloß irgendwo im Seitenrest.
      item = blocks.find((b) => {
        const head = b.split('<div class="jumbotron')[0];
        const urls = (head.match(/(?:href|src|srcSet)="[^"]*"/g) || []).join(" ");
        return urls.includes(ean);
      }) || null;
    } else {
      const single = blocks.length === 1 && (hits === null || hits === 1);
      // Nur übernehmen, wenn es genau einen Treffer gibt oder die EAN im Treffer steht.
      if (single || blocks[0].includes(ean)) item = blocks[0];
    }
    if (!item) return { outcome: "notFound" };

    if (isBook) {
      // Nur gedruckte Bücher, keine eBooks/Hörbuch-Downloads.
      const hrefM = /href="\/de\/([^"/]+)\//.exec(item);
      const typeM = /item-type[^>]*>([^<]*)</.exec(item);
      const kind = ((hrefM && hrefM[1]) || "") + " " + ((typeM && typeM[1]) || "");
      if (/ebook|hoerbuch|download/i.test(kind)) return { outcome: "notFound" };
    }

    const titleM = /<div class="title">([\s\S]*?)<\/div>/.exec(item);
    const name = titleM ? decodeEntities(titleM[1]).replace(/\s+/g, " ").trim() || null : null;
    const priceM = /<span class="price price-reduced">([\s\S]*?)</.exec(item)
      || /<span class="price price-default">([\s\S]*?)</.exec(item);
    const price = wholeEurosFromText(priceM ? priceM[1] : null);
    let imageUrl = null;
    const imgM = /url=(https%3A%2F%2Fmedia[^"&\s]+)/.exec(item);
    if (imgM) {
      try {
        const decoded = decodeURIComponent(imgM[1]);
        if (decoded.startsWith("https://")) imageUrl = decoded;
      } catch {}
    }
    if (!name && price == null && !imageUrl) return { outcome: "notFound" };
    return { outcome: "found", name, imageUrl, source: "Hugendubel", priceEuros: price };
  }

  async function fetchProductInfo(ean) {
    if (EAN.isISBN(ean)) return fetchBookInfo(ean);
    const off = await fetchOpenFacts(ean);
    if (off.outcome === "found") return off;
    // Brettspiele / Non-Food: Hugendubel (wie in der Swift-App; Alternate erlaubt kein CORS).
    const hug = await fetchHugendubel(ean);
    if (hug.outcome === "found") return hug;
    if (off.outcome === "networkError" || hug.outcome === "networkError") {
      return { outcome: "networkError", name: null, imageUrl: null, source: null };
    }
    return off;
  }

  async function startLookup(ean, showLoading) {
    if (state.lookupsInFlight.has(ean)) return;
    if (!showLoading && state.lastAttempt[ean] && Date.now() - state.lastAttempt[ean] < RETRY_PAUSE_MS) {
      return;
    }

    state.lookupsInFlight.add(ean);
    state.lastAttempt[ean] = Date.now();
    if (showLoading) {
      state.loadingEANs.add(ean);
      updateLoadingBadge();
    }

    const generation = state.cacheGeneration;
    try {
      // Open Prices läuft parallel, wird aber nicht gebraucht, wenn DNB oder Hugendubel einen Preis liefern.
      const pricePromise = fetchOpenPrices(ean);
      const info = await fetchProductInfo(ean);
      const price = info.priceEuros != null ? { euros: null, networkError: false } : await pricePromise;
      if (generation !== state.cacheGeneration) return;
      finishLookup(ean, info, price);
    } finally {
      state.lookupsInFlight.delete(ean);
      state.loadingEANs.delete(ean);
      updateLoadingBadge();
    }
  }

  function finishLookup(ean, info, price) {
    const prev = state.learned[ean] || state.sessionProducts[ean];
    const learned = prev ? Object.assign({}, prev) : makePlaceholder(ean);

    if (info.outcome === "found") {
      learned.status = "found";
      if (info.name) learned.name = info.name;
      if (info.source) learned.source = info.source;
      if (info.imageUrl) learned.imageUrl = info.imageUrl;
    } else if (info.outcome === "notFound") {
      if (learned.status !== "found") {
        learned.status = "notFound";
        learned.source = "nicht gefunden";
      }
    }

    const fetchedEuros = info.priceEuros != null ? info.priceEuros : price.euros;
    if (fetchedEuros != null && !learned.priceIsCustom) {
      learned.price = fetchedEuros;
      learned.priceFromOpenPrices = true;
      learned.priceIsEstimate = false;
    } else if (!learned.priceIsCustom && !learned.priceFromOpenPrices && info.outcome === "found" && info.foodProduct) {
      learned.price = categoryFallbackPrice(ean, info.foodProduct);
      learned.priceIsEstimate = true;
    }
    learned.lookupVersion = LOOKUP_VERSION;

    const infoIncomplete = info.outcome === "networkError"
      || (info.outcome === "found" && info.metaFailed && !learned.priceFromOpenPrices)
      || (info.outcome === "found" && info.imageFailed && !learned.imageUrl);
    const priceIncomplete = fetchedEuros == null && price.networkError && !learned.priceFromOpenPrices;
    learned.needsRefresh = infoIncomplete || priceIncomplete;
    learned.updatedAt = Date.now();

    if (learned.status === "offline" && learned.needsRefresh) {
      state.sessionProducts[ean] = learned;
    } else {
      delete state.sessionProducts[ean];
      state.learned[ean] = learned;
      saveCache(state.learned);
    }

    refreshCartLines();
    if (state.parentOpen) renderParentList();
  }

  // MARK: - Rendering: Kassenliste mit Swipe-to-Delete

  function renderCart() {
    elTotalAmount.textContent = formatMoney(calcTotal());

    if (state.lines.length === 0) {
      elCartEmpty.classList.remove("hidden");
      elCartList.classList.add("hidden");
      elCartList.innerHTML = "";
      return;
    }

    elCartEmpty.classList.add("hidden");
    elCartList.classList.remove("hidden");
    elCartList.innerHTML = "";

    for (const line of state.lines) {
      const p = line.product;
      const wrapper = document.createElement("div");
      wrapper.className = "swipe-row";

      const bg = document.createElement("div");
      bg.className = "swipe-bg";
      bg.innerHTML = "<span>🗑️</span><span>🗑️</span>";

      const row = document.createElement("div");
      row.className = "cart-row" + (state.highlightedId === p.barcode ? " highlighted" : "");
      row.style.setProperty("--row-color", p.color || TOY_COLORS.toyBlue);

      const art = document.createElement("div");
      art.className = "row-art";
      if (p.imageUrl) {
        const img = document.createElement("img");
        img.referrerPolicy = "no-referrer";
        img.decoding = "async";
        img.src = p.imageUrl;
        img.alt = p.name;
        img.onerror = () => {
          art.textContent = p.emoji || "📦";
        };
        art.appendChild(img);
      } else {
        art.textContent = p.emoji || "📦";
      }

      const info = document.createElement("div");
      info.className = "row-info";
      const top = document.createElement("div");
      top.className = "row-top";

      const qty = document.createElement("span");
      qty.className = "row-qty";
      qty.textContent = line.quantity + " ×";

      const unit = document.createElement("span");
      unit.className = "row-unit";
      unit.textContent = formatMoney(p.price);

      top.append(qty, unit);

      const name = document.createElement("div");
      name.className = "row-name";
      name.textContent = p.name;

      info.append(top, name);

      const total = document.createElement("div");
      total.className = "row-total";
      total.textContent = formatMoney(p.price * line.quantity);

      row.append(art, info, total);
      wrapper.append(bg, row);
      attachSwipeToDelete(row, bg, p.barcode);
      elCartList.appendChild(wrapper);
    }
  }

  function attachSwipeToDelete(rowEl, bgEl, barcode) {
    let startX = 0;
    let startY = 0;
    let dx = 0;
    let tracking = false;
    let isHorizontal = null;

    const onStart = (x, y) => {
      startX = x;
      startY = y;
      dx = 0;
      tracking = true;
      isHorizontal = null;
    };

    const onMove = (x, y, prevent) => {
      if (!tracking) return;
      const diffX = x - startX;
      const diffY = y - startY;
      if (isHorizontal === null) {
        if (Math.abs(diffX) < 12 && Math.abs(diffY) < 12) return;
        isHorizontal = Math.abs(diffX) > Math.abs(diffY);
        if (isHorizontal) rowEl.classList.add("dragging");
      }
      if (!isHorizontal) return;
      if (prevent) prevent();
      dx = diffX;
      rowEl.style.transform = "translateX(" + dx + "px)";
      bgEl.style.opacity = String(Math.min(Math.abs(dx) / 60, 1));
    };

    const onEnd = () => {
      if (!tracking) return;
      tracking = false;
      rowEl.classList.remove("dragging");
      const threshold = Math.max(90, rowEl.offsetWidth * 0.30);
      if (isHorizontal && Math.abs(dx) > threshold) {
        const dir = dx < 0 ? -1 : 1;
        rowEl.style.transform = "translateX(" + (dir * (rowEl.offsetWidth + 40)) + "px)";
        setTimeout(() => removeLine(barcode), 160);
      } else {
        rowEl.style.transform = "translateX(0px)";
        bgEl.style.opacity = "0";
      }
      isHorizontal = null;
    };

    rowEl.addEventListener("touchstart", (e) => {
      if (e.touches.length !== 1) return;
      onStart(e.touches[0].clientX, e.touches[0].clientY);
    }, { passive: true });

    rowEl.addEventListener("touchmove", (e) => {
      if (!tracking || e.touches.length !== 1) return;
      onMove(e.touches[0].clientX, e.touches[0].clientY, () => e.preventDefault());
    }, { passive: false });

    rowEl.addEventListener("touchend", onEnd);
    rowEl.addEventListener("touchcancel", onEnd);

    // Maus-Unterstützung für Desktop-Tests
    rowEl.addEventListener("mousedown", (e) => {
      if (e.button !== 0) return;
      onStart(e.clientX, e.clientY);
      const mm = (ev) => onMove(ev.clientX, ev.clientY, null);
      const mu = () => {
        window.removeEventListener("mousemove", mm);
        window.removeEventListener("mouseup", mu);
        onEnd();
      };
      window.addEventListener("mousemove", mm);
      window.addEventListener("mouseup", mu);
    });
  }

  // MARK: - Rendering: Kategorien & Produkte

  function renderCategories() {
    elCategoriesGrid.innerHTML = "";
    for (const cat of CATEGORIES) {
      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = "cat-tile";
      btn.style.setProperty("--cat-color", cat.color);
      btn.style.setProperty("--cat-light", cat.light);

      const emojisDiv = document.createElement("div");
      emojisDiv.className = "cat-emojis";
      for (const em of cat.emojis.slice(0, 3)) {
        const s = document.createElement("span");
        s.textContent = em;
        emojisDiv.appendChild(s);
      }

      const nameDiv = document.createElement("div");
      nameDiv.className = "cat-name";
      nameDiv.textContent = cat.name;

      btn.append(emojisDiv, nameDiv);
      btn.addEventListener("click", () => openCategory(cat));
      elCategoriesGrid.appendChild(btn);
    }
  }

  function openCategory(cat) {
    state.selectedCategory = cat;
    elCategoriesGrid.classList.add("hidden");
    elCategoryDetail.classList.remove("hidden");
    elBtnBack.style.setProperty("--cat-color", cat.color);
    elCatDetailEmoji.textContent = cat.emojis[0] || "🛒";
    elCatDetailTitle.textContent = cat.name;

    elProductsGrid.innerHTML = "";
    for (const p of cat.products) {
      const tile = document.createElement("button");
      tile.type = "button";
      tile.className = "product-tile";
      tile.style.setProperty("--tile-color", p.color);

      const em = document.createElement("div");
      em.className = "product-emoji";
      em.textContent = p.emoji;

      const pr = document.createElement("div");
      pr.className = "product-price";
      pr.textContent = formatMoney(p.price);

      const nm = document.createElement("div");
      nm.className = "product-name";
      nm.textContent = p.name;

      tile.append(em, pr, nm);
      tile.addEventListener("click", () => addProduct(p));
      elProductsGrid.appendChild(tile);
    }
    elProductsGrid.scrollTop = 0;
  }

  function closeCategory() {
    state.selectedCategory = null;
    elCategoryDetail.classList.add("hidden");
    elCategoriesGrid.classList.remove("hidden");
  }

  // MARK: - Bluetooth-HID-Scanner (globaler keydown ohne <input>)

  let scanBuffer = "";
  let lastKeyTs = 0;
  let scanIdleTimer = null;

  function flushScanBuffer() {
    clearTimeout(scanIdleTimer);
    const code = scanBuffer.trim();
    scanBuffer = "";
    if (code) handleScan(code);
  }

  window.addEventListener("keydown", (e) => {
    if (state.cameraOpen || state.parentOpen) return;
    if (e.ctrlKey || e.metaKey || e.altKey) return;

    const now = Date.now();
    if (now - lastKeyTs > 1000) {
      scanBuffer = "";
    }
    lastKeyTs = now;

    if (e.key === "Enter" || e.key === "Tab") {
      if (scanBuffer.length > 0) {
        e.preventDefault();
        flushScanBuffer();
      }
      return;
    }

    if (e.key === "Backspace") {
      scanBuffer = scanBuffer.slice(0, -1);
      return;
    }

    if (e.key && e.key.length === 1) {
      scanBuffer += e.key;
      clearTimeout(scanIdleTimer);
      if (/^[0-9]+$/.test(scanBuffer) && (scanBuffer.length === 8 || scanBuffer.length === 12 || scanBuffer.length === 13 || (scanBuffer.length === 6 && CATALOG_BY_CODE.has(scanBuffer)))) {
        scanIdleTimer = setTimeout(flushScanBuffer, 180);
      }
    }
  });

  // MARK: - 2-Sekunden-Long-Press für Eltern-Ansicht

  let parentHoldTimer = null;
  function startParentHold() {
    clearTimeout(parentHoldTimer);
    parentHoldTimer = setTimeout(() => {
      openParentModal();
    }, 2000);
  }
  function cancelParentHold() {
    clearTimeout(parentHoldTimer);
    parentHoldTimer = null;
  }

  elParentTrigger.addEventListener("pointerdown", startParentHold);
  elParentTrigger.addEventListener("pointerup", cancelParentHold);
  elParentTrigger.addEventListener("pointercancel", cancelParentHold);
  elParentTrigger.addEventListener("pointerleave", cancelParentHold);

  // MARK: - Eltern-Ansicht

  function openParentModal() {
    state.parentOpen = true;
    renderParentList();
    elParentModal.classList.remove("hidden");
  }

  function closeParentModal() {
    state.parentOpen = false;
    elParentModal.classList.add("hidden");
  }

  function detailLabel(item) {
    const parts = [];
    if (item.status === "found") parts.push(item.source || "gefunden");
    else if (item.status === "notFound") parts.push("online nicht gefunden");
    else parts.push("offline");

    if (item.priceIsCustom) parts.push("Preis selbst eingestellt");
    else if (item.priceFromOpenPrices) parts.push((item.source === "DNB" || item.source === "Hugendubel") ? "Preis: " + item.source : "Preis: Open Prices");
    else parts.push("Preis: Ersatzwert");

    if (!item.imageUrl) parts.push("kein Bild");
    return parts.join(" · ");
  }

  function renderParentList() {
    const items = Object.values(state.learned).sort((a, b) => (b.updatedAt || 0) - (a.updatedAt || 0));
    elParentList.innerHTML = "";

    if (items.length === 0) {
      const empty = document.createElement("div");
      empty.className = "parent-empty";
      empty.textContent = "Noch keine EAN-Produkte gespeichert.";
      elParentList.appendChild(empty);
      return;
    }

    for (const item of items) {
      const row = document.createElement("div");
      row.className = "parent-item";

      const thumb = document.createElement("div");
      thumb.className = "parent-thumb";
      if (item.imageUrl) {
        const img = document.createElement("img");
        img.referrerPolicy = "no-referrer";
        img.src = item.imageUrl;
        img.alt = item.name;
        img.onerror = () => { thumb.textContent = "📦"; };
        thumb.appendChild(img);
      } else {
        thumb.textContent = item.status === "found" ? "🛍️" : "📦";
      }

      const meta = document.createElement("div");
      meta.className = "parent-meta";
      const nm = document.createElement("div");
      nm.className = "parent-name";
      nm.textContent = item.name || "Artikel";
      const sub = document.createElement("div");
      sub.className = "parent-sub";
      sub.textContent = item.ean + " · " + detailLabel(item);
      meta.append(nm, sub);

      const controls = document.createElement("div");
      controls.className = "parent-controls";

      const minus = document.createElement("button");
      minus.type = "button";
      minus.className = "step-btn";
      minus.textContent = "−";
      minus.addEventListener("click", () => setCustomPrice(item.ean, item.price - 1));

      const priceEl = document.createElement("span");
      priceEl.className = "parent-price";
      priceEl.textContent = formatMoney(item.price);

      const plus = document.createElement("button");
      plus.type = "button";
      plus.className = "step-btn";
      plus.textContent = "+";
      plus.addEventListener("click", () => setCustomPrice(item.ean, item.price + 1));

      const del = document.createElement("button");
      del.type = "button";
      del.className = "del-item-btn";
      del.textContent = "🗑️";
      del.title = "Eintrag löschen";
      del.addEventListener("click", () => deleteLearnedItem(item.ean));

      controls.append(minus, priceEl, plus, del);
      row.append(thumb, meta, controls);
      elParentList.appendChild(row);
    }
  }

  function setCustomPrice(ean, newPrice) {
    const item = state.learned[ean];
    if (!item) return;
    item.price = Math.min(Math.max(Math.round(newPrice), 1), 99);
    item.priceIsCustom = true;
    item.updatedAt = Date.now();
    saveCache(state.learned);
    refreshCartLines();
    renderParentList();
  }

  function deleteLearnedItem(ean) {
    delete state.learned[ean];
    delete state.sessionProducts[ean];
    saveCache(state.learned);
    renderParentList();
  }

  function resetLearnedCache() {
    if (!window.confirm("Alle gelernten EAN-Produkte und selbst eingestellten Preise löschen?")) return;
    state.cacheGeneration += 1;
    state.learned = {};
    state.sessionProducts = {};
    state.lastAttempt = {};
    saveCache(state.learned);
    renderParentList();
  }

  // MARK: - Kamera-Scanner (BarcodeDetector + Offline-ZXing-Fallback)

  let cameraStream = null;
  let cameraRaf = null;
  let zxingReader = null;
  let lastCameraCode = "";
  let lastCameraScanTs = 0;

  async function openCameraModal() {
    stopPA();
    state.cameraOpen = true;
    elCameraModal.classList.remove("hidden");
    setCameraStatus("Kamera startet…");

    try {
      cameraStream = await navigator.mediaDevices.getUserMedia({
        video: {
          facingMode: { ideal: "environment" },
          width: { ideal: 1280 },
          height: { ideal: 720 }
        },
        audio: false
      });
      elCameraVideo.srcObject = cameraStream;
      await elCameraVideo.play();
      setCameraStatus("");
      startBarcodeDetection();
    } catch {
      setCameraStatus("Kein Kamerazugriff");
    }
  }

  let cameraClosing = false;
  let cameraCloseTimer = null;

  function closeCameraModal() {
    clearTimeout(cameraCloseTimer);
    cameraCloseTimer = null;
    cameraClosing = false;
    elCameraFlash.classList.add("hidden");
    state.cameraOpen = false;
    elCameraModal.classList.add("hidden");
    if (cameraRaf) {
      cancelAnimationFrame(cameraRaf);
      cameraRaf = null;
    }
    if (zxingReader) {
      try { zxingReader.reset(); } catch {}
      zxingReader = null;
    }
    if (cameraStream) {
      for (const track of cameraStream.getTracks()) track.stop();
      cameraStream = null;
    }
    elCameraVideo.srcObject = null;
  }

  let cameraStatusTimer = null;
  function setCameraStatus(text, autoHideMs = 0) {
    clearTimeout(cameraStatusTimer);
    if (!text) {
      elCameraStatus.classList.add("hidden");
      elCameraStatus.textContent = "";
      return;
    }
    elCameraStatus.textContent = text;
    elCameraStatus.classList.remove("hidden");
    if (autoHideMs > 0) {
      cameraStatusTimer = setTimeout(() => {
        elCameraStatus.classList.add("hidden");
      }, autoHideMs);
    }
  }

  function onCameraDetected(rawCode) {
    if (!state.cameraOpen || cameraClosing) return;
    const code = String(rawCode || "").trim();
    if (!code) return;
    const now = Date.now();
    if (code === lastCameraCode && now - lastCameraScanTs < 1600) return;

    const isKnown = CATALOG_BY_CODE.has(code) || EAN.normalizedValidCode(code) !== null;
    if (!isKnown) return;

    cameraClosing = true;
    lastCameraCode = code;
    lastCameraScanTs = now;
    elCameraFlash.classList.remove("hidden");

    handleScan(code);
    cameraCloseTimer = setTimeout(() => {
      elCameraFlash.classList.add("hidden");
      closeCameraModal();
    }, 350);
  }

  function startBarcodeDetection() {
    // 1. Nativer BarcodeDetector (falls vom Browser unterstützt)
    if ("BarcodeDetector" in window) {
      try {
        const detector = new window.BarcodeDetector({
          formats: ["ean_13", "ean_8", "upc_a", "code_128"]
        });
        let busy = false;
        const loop = () => {
          if (!state.cameraOpen) return;
          if (!busy && elCameraVideo.readyState >= 2) {
            busy = true;
            detector.detect(elCameraVideo)
              .then((codes) => {
                if (codes && codes.length > 0 && codes[0].rawValue) {
                  onCameraDetected(codes[0].rawValue);
                }
              })
              .catch(() => {})
              .finally(() => { busy = false; });
          }
          cameraRaf = requestAnimationFrame(loop);
        };
        cameraRaf = requestAnimationFrame(loop);
        return;
      } catch {
        // Weiter zum ZXing-Fallback
      }
    }

    // 2. Offline-Fallback: gebündeltes ZXing (funktioniert auf iOS Safari)
    if (window.ZXing && window.ZXing.BrowserMultiFormatReader) {
      const hints = new Map();
      const formats = [
        window.ZXing.BarcodeFormat.EAN_13,
        window.ZXing.BarcodeFormat.EAN_8,
        window.ZXing.BarcodeFormat.UPC_A,
        window.ZXing.BarcodeFormat.CODE_128
      ];
      hints.set(window.ZXing.DecodeHintType.POSSIBLE_FORMATS, formats);
      zxingReader = new window.ZXing.BrowserMultiFormatReader(hints, 250);
      zxingReader.decodeFromStream(cameraStream, elCameraVideo, (result) => {
        if (!state.cameraOpen) return;
        if (result && result.getText) {
          onCameraDetected(result.getText());
        }
      }).catch(() => {});
    }
  }

  // MARK: - Live-Durchsage (Web Audio API, nur Live, mit Sprech-Pfeil)

  let paStream = null;
  let paNodes = [];
  let paGain = null;
  let announceHolding = false;
  let paStarting = false;

  // Supermarkt-Gong: Zweiklang mit warmen Obertönen, direkt auf destination (nicht über das Mic-Gain).
  function playGong(ctx, freqs) {
    const t0 = ctx.currentTime + 0.03;
    const master = ctx.createGain();
    master.gain.value = 0.9;
    master.connect(ctx.destination);
    const partials = [[1, 0.55, 1.6], [2, 0.22, 0.9], [3, 0.10, 0.6], [4.2, 0.05, 0.4]];
    freqs.forEach((f, i) => {
      const start = t0 + i * 0.45;
      for (const [mult, amp, decay] of partials) {
        const osc = ctx.createOscillator();
        const g = ctx.createGain();
        osc.type = "sine";
        osc.frequency.setValueAtTime(f * mult, start);
        g.gain.setValueAtTime(0.0001, start);
        g.gain.exponentialRampToValueAtTime(amp, start + 0.015);
        g.gain.exponentialRampToValueAtTime(0.0001, start + decay);
        osc.connect(g);
        g.connect(master);
        osc.start(start);
        osc.stop(start + decay + 0.05);
      }
    });
    return 0.45 * (freqs.length - 1);
  }

  // Frontkamera / oberes Mikrofon sitzt an der kurzen Oberkante des Geräts.
  function screenAngle() {
    const so = window.screen && window.screen.orientation;
    if (so && typeof so.angle === "number") return ((so.angle % 360) + 360) % 360;
    if (typeof window.orientation === "number") return ((window.orientation % 360) + 360) % 360;
    return 0;
  }

  const ARROW_FOR_ANGLE = { 0: "⬆️", 90: "⬅️", 180: "⬇️", 270: "➡️" };
  function updateSpeakArrow() {
    let angle = Math.round(screenAngle() / 90) * 90 % 360;
    elSpeakArrowOverlay.classList.remove("orient-0", "orient-90", "orient-180", "orient-270");
    elSpeakArrowOverlay.classList.add("orient-" + angle);
    const arrow = elSpeakArrowOverlay.querySelector(".speak-arrow-circle");
    if (arrow) arrow.textContent = ARROW_FOR_ANGLE[angle];
  }
  window.addEventListener("orientationchange", () => setTimeout(updateSpeakArrow, 50));
  window.addEventListener("resize", updateSpeakArrow);
  if (window.screen && window.screen.orientation && window.screen.orientation.addEventListener) {
    window.screen.orientation.addEventListener("change", updateSpeakArrow);
  }
  updateSpeakArrow();

  function releaseStream(stream) {
    if (stream) for (const track of stream.getTracks()) track.stop();
  }

  async function startPA() {
    if (state.paActive || paStarting) return;
    const ctx = getAudioContext();
    if (!ctx || !navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
      showFeedback("🎤 ❌", 900);
      return;
    }
    paStarting = true;
    let stream = null;
    try {
      stream = await navigator.mediaDevices.getUserMedia({
        audio: { echoCancellation: true, noiseSuppression: true, autoGainControl: true },
        video: false
      });
    } catch {
      paStarting = false;
      showFeedback("🎤 ❌", 950);
      return;
    }
    paStarting = false;
    // Finger schon losgelassen (z. B. während des Berechtigungsdialogs): sofort sauber abbrechen.
    if (!announceHolding) {
      releaseStream(stream);
      return;
    }
    if (ctx.state !== "running") {
      try { await ctx.resume(); } catch {}
    }

    paStream = stream;
    const src = ctx.createMediaStreamSource(stream);
    // Leichter Supermarkt-Durchsage-Klang (Hochpass + Präsenz + Kompressor)
    const hp = ctx.createBiquadFilter();
    hp.type = "highpass";
    hp.frequency.value = 300;
    const peak = ctx.createBiquadFilter();
    peak.type = "peaking";
    peak.frequency.value = 1800;
    peak.Q.value = 1.2;
    peak.gain.value = 5;
    const lp = ctx.createBiquadFilter();
    lp.type = "lowpass";
    lp.frequency.value = 4200;
    const comp = ctx.createDynamicsCompressor();
    comp.threshold.value = -24;
    comp.ratio.value = 6;
    const gain = ctx.createGain();
    gain.gain.value = 0;
    src.connect(hp);
    hp.connect(peak);
    peak.connect(lp);
    lp.connect(comp);
    comp.connect(gain);
    gain.connect(ctx.destination);
    paNodes = [src, hp, peak, lp, comp, gain];
    paGain = gain;

    state.paActive = true;
    elBtnPA.classList.add("active");
    updateSpeakArrow();
    elSpeakArrowOverlay.classList.remove("hidden");

    // Start-Gong (E5 → C5), Mikrofon erst danach einblenden.
    const lastNote = playGong(ctx, [659.25, 523.25]);
    const micAt = ctx.currentTime + lastNote + 0.5;
    gain.gain.setValueAtTime(0, micAt);
    gain.gain.linearRampToValueAtTime(1.15, micAt + 0.15);
  }

  function stopPA(withGong = true) {
    const wasActive = state.paActive;
    state.paActive = false;
    elBtnPA.classList.remove("active");
    elSpeakArrowOverlay.classList.add("hidden");
    const ctx = audioCtx;
    if (paGain && ctx) {
      try {
        paGain.gain.cancelScheduledValues(ctx.currentTime);
        paGain.gain.setValueAtTime(0, ctx.currentTime);
      } catch {}
    }
    releaseStream(paStream);
    paStream = null;
    for (const node of paNodes) {
      try { node.disconnect(); } catch {}
    }
    paNodes = [];
    paGain = null;
    // End-Gong (C5 → G4) über den weiterlaufenden AudioContext ausklingen lassen.
    if (wasActive && withGong && ctx) playGong(ctx, [523.25, 392.0]);
  }

  // Durchsage: Button gedrückt halten
  function paPress(e) {
    e.preventDefault();
    try { elBtnPA.setPointerCapture(e.pointerId); } catch {}
    announceHolding = true;
    startPA();
  }
  function paRelease() {
    if (!announceHolding) return;
    announceHolding = false;
    stopPA(true);
  }
  elBtnPA.addEventListener("pointerdown", paPress);
  elBtnPA.addEventListener("pointerup", paRelease);
  elBtnPA.addEventListener("pointercancel", paRelease);
  elBtnPA.addEventListener("lostpointercapture", paRelease);
  elBtnPA.addEventListener("contextmenu", (e) => e.preventDefault());
  window.addEventListener("blur", paRelease);

  document.addEventListener("visibilitychange", () => {
    if (document.hidden) {
      announceHolding = false;
      stopPA(false);
      if (state.cameraOpen) closeCameraModal();
    }
  });

  // MARK: - Button-Events

  elBtnPay.addEventListener("click", () => clearCart(true));
  elBtnBack.addEventListener("click", closeCategory);
  elBtnCamera.addEventListener("click", openCameraModal);
  elBtnCameraClose.addEventListener("click", closeCameraModal);


  elBtnParentClose.addEventListener("click", closeParentModal);
  elBtnResetCache.addEventListener("click", resetLearnedCache);

  // Klick auf dunklen Hintergrund schließt Modals
  elCameraModal.addEventListener("click", (e) => {
    if (e.target === elCameraModal) closeCameraModal();
  });
  elParentModal.addEventListener("click", (e) => {
    if (e.target === elParentModal) closeParentModal();
  });

  // MARK: - Start & Service Worker

  renderCategories();
  renderCart();

  if ("serviceWorker" in navigator) {
    window.addEventListener("load", () => {
      navigator.serviceWorker.register("./sw.js").catch(() => {});
    });
  }
})();
