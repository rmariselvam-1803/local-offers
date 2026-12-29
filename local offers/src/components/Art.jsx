const STREETS = [
  ['FASHION', 'MOBILE', 'FOOD'],
  ['GROCERY', 'BAKERY', 'GIFTS'],
  ['CAFE', 'CLOTH', 'TECH'],
]

export function Logo() {
  return (
    <svg class="logo" viewBox="0 0 88 78" aria-hidden="true">
      <defs>
        <linearGradient id="bag-fill" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stop-color="#ffd15a" />
          <stop offset="100%" stop-color="#ff9f1c" />
        </linearGradient>
      </defs>
      <path
        d="M30 28c0-10 6-18 14-18s14 8 14 18"
        fill="none"
        stroke="#3dce78"
        stroke-width="5.5"
        stroke-linecap="round"
      />
      <path d="M16 30h56l-6 40H22L16 30z" fill="url(#bag-fill)" />
      <path d="M18 30h52l-3 8H21l-3-8z" fill="#ffe7a3" />
      <path d="M24 36l9 1.4-1.6 12.2-9-1.4L24 36z" fill="#e23d4a" />
      <circle cx="62" cy="56" r="15" fill="#ff4d6d" />
      <text
        x="62"
        y="62"
        text-anchor="middle"
        font-size="16"
        font-family="Nunito, Arial, sans-serif"
        font-weight="800"
        fill="#fff"
      >
        %
      </text>
    </svg>
  )
}

export function CustomerArt() {
  return (
    <svg viewBox="0 0 180 250" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
      <defs>
        <linearGradient id="cust-bg" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0%" stop-color="#f6c56b" />
          <stop offset="100%" stop-color="#e07a32" />
        </linearGradient>
        <linearGradient id="cust-skin" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stop-color="#f2c3a4" />
          <stop offset="100%" stop-color="#d4926c" />
        </linearGradient>
      </defs>
      <rect width="180" height="250" fill="url(#cust-bg)" />
      <circle cx="28" cy="36" r="22" fill="#ffe08a" opacity="0.55" />
      <circle cx="150" cy="70" r="30" fill="#fff4d2" opacity="0.28" />
      <circle cx="40" cy="200" r="36" fill="#ff8a3d" opacity="0.35" />
      <path d="M8 176h42l-6 64H14L8 176z" fill="#ff8a2a" />
      <path d="M12 176h34l-2 8H14l-2-8z" fill="#ffd27a" />
      <path d="M70 158c10-22 26-32 48-30 18 2 32 12 40 28 12 22 16 52 14 94H58c2-40 4-70 12-92z" fill="#f2b433" />
      <path d="M92 148c8 16 10 40 8 78H78c0-30 4-58 14-78z" fill="#e09a22" />
      <rect x="132" y="132" width="24" height="40" rx="4" fill="#1d2430" />
      <rect x="135" y="136" width="18" height="26" rx="2" fill="#8fd3ff" />
      <path d="M128 150c10 6 16 16 16 28" fill="none" stroke="#d4926c" stroke-width="8" stroke-linecap="round" />
      <rect x="92" y="124" width="18" height="22" rx="7" fill="url(#cust-skin)" />
      <ellipse cx="100" cy="88" rx="28" ry="32" fill="url(#cust-skin)" />
      <path
        d="M74 92c2-38 16-54 32-52 18 2 30 16 32 38 1 8-8 10-12 4-4-16-12-24-22-24-16 0-24 14-24 30-1 10-12 14-6 4z"
        fill="#1b1b1b"
      />
      <path d="M72 112c2 18 0 40-4 70" fill="none" stroke="#1b1b1b" stroke-width="12" stroke-linecap="round" />
      <path d="M82 74c8-4 16-4 22 0" fill="none" stroke="#3a2a24" stroke-width="2" stroke-linecap="round" />
      <ellipse cx="90" cy="88" rx="3.2" ry="3.6" fill="#2c211c" />
      <ellipse cx="110" cy="88" rx="3.2" ry="3.6" fill="#2c211c" />
      <path d="M92 102c4 5 10 5 14 0" fill="none" stroke="#c46b58" stroke-width="2" stroke-linecap="round" />
      <ellipse cx="128" cy="92" rx="6" ry="8" fill="#e0aa84" />
    </svg>
  )
}

export function OwnerArt() {
  return (
    <svg viewBox="0 0 180 250" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
      <defs>
        <linearGradient id="own-bg" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stop-color="#d7f3ef" />
          <stop offset="100%" stop-color="#8ec9c6" />
        </linearGradient>
        <linearGradient id="own-skin" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stop-color="#f0c2a2" />
          <stop offset="100%" stop-color="#d4926a" />
        </linearGradient>
      </defs>
      <rect width="180" height="250" fill="url(#own-bg)" />
      <rect x="0" y="28" width="180" height="7" fill="#e4c48e" />
      <rect x="0" y="78" width="180" height="7" fill="#e4c48e" />
      <rect x="10" y="8" width="14" height="20" rx="3" fill="#e07a3d" />
      <rect x="28" y="12" width="12" height="16" rx="3" fill="#f4e7cf" />
      <rect x="128" y="10" width="16" height="18" rx="3" fill="#2f7c78" />
      <rect x="150" y="12" width="12" height="16" rx="3" fill="#f2d48a" />
      <rect x="16" y="52" width="18" height="26" rx="4" fill="#f7f1e4" />
      <rect x="40" y="58" width="12" height="20" rx="3" fill="#c4522a" />
      <rect x="140" y="54" width="16" height="24" rx="3" fill="#3d8f86" />
      <path d="M28 168c12-28 28-40 62-40s50 12 62 40c10 24 16 58 16 82H12c0-24 6-58 16-82z" fill="#8ea0b5" />
      <path d="M58 150h64c6 28 8 58 8 90H50c0-32 2-62 8-90z" fill="#243246" />
      <path d="M46 176c18 10 36 14 48 12 14-2 30-8 44-16 2 10-2 18-10 22-16 8-34 8-50 2-16-6-32-6-46-14-6-4-4-12 4-16z" fill="#d4926a" />
      <rect x="78" y="132" width="24" height="24" rx="8" fill="url(#own-skin)" />
      <ellipse cx="90" cy="104" rx="30" ry="34" fill="url(#own-skin)" />
      <path d="M62 108c2-34 16-50 32-48 20 2 30 20 32 42 0 6-8 8-10 2-4-16-12-24-22-22-14 2-22 16-24 28-2 8-12 8-8-2z" fill="#1c1c1c" />
      <ellipse cx="64" cy="112" rx="6" ry="8" fill="#d4926a" />
      <ellipse cx="116" cy="112" rx="6" ry="8" fill="#d4926a" />
      <path d="M70 132c6 18 14 26 20 26s14-8 20-26c-6 6-12 8-20 8s-14-2-20-8z" fill="#1c1c1c" />
      <ellipse cx="80" cy="104" rx="3" ry="3.4" fill="#2c211c" />
      <ellipse cx="102" cy="104" rx="3" ry="3.4" fill="#2c211c" />
      <path d="M78 118c6 6 16 6 22 0" fill="none" stroke="#b56450" stroke-width="2" stroke-linecap="round" />
    </svg>
  )
}

export function CustomerHero() {
  return (
    <svg class="hero-art" viewBox="0 0 390 460" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
      <defs>
        <linearGradient id="ch-bg" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stop-color="#f0b85a" />
          <stop offset="45%" stop-color="#e48a3a" />
          <stop offset="100%" stop-color="#c86b3a" />
        </linearGradient>
        <linearGradient id="ch-skin" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stop-color="#f3c6a8" />
          <stop offset="100%" stop-color="#d4926c" />
        </linearGradient>
      </defs>
      <rect width="390" height="460" fill="url(#ch-bg)" />
      <circle cx="64" cy="70" r="46" fill="#ffe7ad" opacity="0.45" />
      <circle cx="330" cy="120" r="70" fill="#fff6dd" opacity="0.2" />
      <circle cx="40" cy="300" r="80" fill="#ff7a3c" opacity="0.25" />
      <path d="M46 250h70l-10 120H56L46 250z" fill="#ff8c2e" />
      <path d="M52 250h58l-3 14H55l-3-14z" fill="#ffd78a" />
      <path d="M118 250c20-46 52-70 92-70 36 0 66 18 84 48 22 40 34 110 40 190H90c4-78 12-128 28-168z" fill="#f2b433" />
      <path d="M176 196h48c14 36 16 80 12 150H156c2-64 8-114 20-150z" fill="#de9820" />
      <rect x="236" y="268" width="36" height="62" rx="6" fill="#1b2230" />
      <rect x="241" y="274" width="26" height="42" rx="3" fill="#9ad7ff" />
      <rect x="186" y="214" width="28" height="30" rx="10" fill="url(#ch-skin)" />
      <ellipse cx="200" cy="156" rx="48" ry="54" fill="url(#ch-skin)" />
      <path d="M156 162c4-58 28-86 54-84 30 2 48 26 50 62 1 12-12 16-18 6-6-26-20-40-36-38-26 2-38 24-40 48-2 14-16 16-10 6z" fill="#1b1b1b" />
      <path d="M150 186c14 36 16 90 8 150" fill="none" stroke="#1b1b1b" stroke-width="22" stroke-linecap="round" />
      <ellipse cx="248" cy="164" rx="10" ry="13" fill="#e0aa84" />
      <path d="M170 132c12-6 24-6 34 0" fill="none" stroke="#3a2a24" stroke-width="3" stroke-linecap="round" />
      <ellipse cx="180" cy="154" rx="5" ry="5.5" fill="#2c211c" />
      <ellipse cx="214" cy="154" rx="5" ry="5.5" fill="#2c211c" />
      <path d="M184 178c8 8 20 8 28 0" fill="none" stroke="#c46b58" stroke-width="3" stroke-linecap="round" />
    </svg>
  )
}

export function OwnerHero() {
  return (
    <svg class="hero-art" viewBox="0 0 390 480" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
      <defs>
        <linearGradient id="oh-bg" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stop-color="#6a4330" />
          <stop offset="50%" stop-color="#8d6246" />
          <stop offset="100%" stop-color="#c9a06e" />
        </linearGradient>
        <linearGradient id="oh-skin" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stop-color="#f0c2a2" />
          <stop offset="100%" stop-color="#d4926a" />
        </linearGradient>
      </defs>
      <rect width="390" height="480" fill="url(#oh-bg)" />
      <rect x="0" y="0" width="18" height="480" fill="#4e3224" />
      <rect x="372" y="0" width="18" height="480" fill="#4e3224" />
      <rect x="0" y="86" width="390" height="12" fill="#efd0a4" />
      <rect x="0" y="176" width="390" height="12" fill="#efd0a4" />
      <rect x="0" y="266" width="390" height="12" fill="#efd0a4" />
      <g fill="#f6ead4">
        <rect x="28" y="46" width="22" height="40" rx="6" />
        <rect x="312" y="48" width="20" height="38" rx="5" />
        <rect x="36" y="136" width="28" height="40" rx="6" />
        <rect x="330" y="140" width="22" height="36" rx="5" />
      </g>
      <g>
        <rect x="58" y="52" width="16" height="34" rx="4" fill="#de6b3a" />
        <circle cx="96" cy="66" r="16" fill="#f2d48a" />
        <rect x="118" y="48" width="24" height="38" rx="6" fill="#2f7c78" />
        <rect x="338" y="54" width="16" height="32" rx="4" fill="#e07a3d" />
        <rect x="72" y="142" width="14" height="34" rx="4" fill="#c4522a" />
        <rect x="300" y="138" width="24" height="38" rx="5" fill="#e7b84a" />
        <rect x="248" y="214" width="20" height="52" rx="5" fill="#f4e7cf" />
        <rect x="122" y="220" width="18" height="46" rx="4" fill="#3d8f86" />
      </g>
      <path d="M70 330c22-48 52-66 125-66s104 18 126 66c22 44 32 120 32 160H40c0-40 8-116 30-160z" fill="#8ea0b5" />
      <path d="M118 292h154c10 46 16 100 18 168H100c2-68 8-122 18-168z" fill="#243246" />
      <path d="M154 292h84l8 52h-100l8-52z" fill="#1b2838" />
      <path d="M92 352c36 20 78 30 108 28 32-2 70-12 104-32 8 18 2 36-16 46-40 18-78 22-112 12-36-10-70-10-104-24-12-8-8-30 20-30z" fill="#d4926a" />
      <path d="M62 338c24 10 36 24 42 40-24 12-48 8-68-6 6-18 14-28 26-34z" fill="#8ea0b5" />
      <path d="M328 336c-18 12-32 26-38 42 26 8 48 4 66-10-4-16-14-26-28-32z" fill="#8ea0b5" />
      <rect x="174" y="246" width="42" height="42" rx="14" fill="url(#oh-skin)" />
      <ellipse cx="195" cy="196" rx="54" ry="60" fill="url(#oh-skin)" />
      <path d="M146 188c6-52 34-78 60-76 30 2 52 26 56 66 2 8-8 12-16 6-8-22-22-38-44-38-26 0-42 18-46 40-2 10-16 12-10 2z" fill="#1c1c1c" />
      <ellipse cx="144" cy="204" rx="9" ry="12" fill="#d4926a" />
      <ellipse cx="246" cy="204" rx="9" ry="12" fill="#d4926a" />
      <path d="M160 230c10 40 24 56 35 56s26-16 36-56c-10 12-22 16-36 16s-26-4-35-16z" fill="#1c1c1c" />
      <path d="M166 184c10-6 20-6 28 0" fill="none" stroke="#1c1c1c" stroke-width="3" stroke-linecap="round" />
      <path d="M198 184c10-6 20-6 28 0" fill="none" stroke="#1c1c1c" stroke-width="3" stroke-linecap="round" />
      <ellipse cx="180" cy="200" rx="6" ry="7" fill="#fff" />
      <ellipse cx="214" cy="200" rx="6" ry="7" fill="#fff" />
      <circle cx="182" cy="201" r="3.2" fill="#2a211c" />
      <circle cx="216" cy="201" r="3.2" fill="#2a211c" />
      <path d="M176 228c10 12 28 14 40 2" fill="none" stroke="#a85b48" stroke-width="3" stroke-linecap="round" />
    </svg>
  )
}

export function StreetScene(props) {
  const signs = () => STREETS[props.variant] || STREETS[0]
  const id = () => props.id || 'street'
  return (
    <svg class="street" viewBox="0 0 390 210" preserveAspectRatio="xMidYMax slice" aria-hidden="true">
      <defs>
        <linearGradient id={`${id()}-sky`} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stop-color={props.variant === 1 ? '#24365f' : '#1a2748'} />
          <stop offset="55%" stop-color={props.variant === 2 ? '#6a3a58' : '#3d4d78'} />
          <stop offset="100%" stop-color="#f2a15a" />
        </linearGradient>
      </defs>
      <rect width="390" height="210" fill={`url(#${id()}-sky)`} />
      <circle cx="330" cy="36" r="14" fill="#ffe7b0" opacity="0.9" />
      <rect x="0" y="168" width="390" height="42" fill="#3b322c" />
      <rect x="0" y="176" width="390" height="8" fill="#5c5148" />
      <path d="M18 168c8-28 14-28 22 0" fill="#1f6b45" />
      <path d="M300 168c10-36 18-36 28 0" fill="#1c7a4e" />
      <rect x="24" y="78" width="4" height="90" fill="#6b5438" />
      <rect x="308" y="70" width="4" height="98" fill="#6b5438" />
      <g>
        <Shop x="8" tone="#f0a202" label={signs()[0]} windows="#ffd56a" />
        <Shop x="136" tone="#3d7ea6" label={signs()[1]} windows="#9ad7ff" />
        <Shop x="264" tone="#e25b3a" label={signs()[2]} windows="#ffd0a8" />
      </g>
      <Person x="70" shirt="#4aa3df" />
      <Person x="118" shirt="#f2c14b" />
      <Person x="188" shirt="#ef6d8a" />
      <Person x="230" shirt="#7d8cff" />
      <Person x="300" shirt="#49c29a" />
      <rect x="156" y="150" width="18" height="18" rx="3" fill="#2f6b45" />
      <rect x="210" y="154" width="14" height="14" rx="3" fill="#2f6b45" />
    </svg>
  )
}

function Shop(props) {
  return (
    <g transform={`translate(${props.x} 0)`}>
      <rect x="0" y="86" width="118" height="84" fill="#f4e2c4" />
      <rect x="8" y="58" width="102" height="22" rx="3" fill={props.tone} />
      <text
        x="59"
        y="74"
        text-anchor="middle"
        font-size="11"
        font-family="Nunito, Arial, sans-serif"
        font-weight="800"
        fill="#fff"
      >
        {props.label}
      </text>
      <path d={`M0 96h118l-8 16H8L0 96z`} fill={props.tone} opacity="0.9" />
      <rect x="14" y="118" width="28" height="36" rx="2" fill={props.windows} />
      <rect x="48" y="118" width="22" height="52" fill="#6b3b22" />
      <rect x="76" y="118" width="28" height="36" rx="2" fill={props.windows} />
      <rect x="52" y="140" width="4" height="8" rx="1" fill="#f2c14b" />
    </g>
  )
}

function Person(props) {
  return (
    <g transform={`translate(${props.x} 150)`}>
      <circle cx="8" cy="0" r="6" fill="#e7b08a" />
      <path d="M2 8h12l4 28H-2L2 8z" fill={props.shirt} />
      <path d="M1 36h6l1 16H0l1-16zm8 0h6l1 16H8l1-16z" fill="#2c3444" />
    </g>
  )
}
