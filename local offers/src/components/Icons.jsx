export function Chevron(props) {
  const size = () => props.size || 22
  return (
    <svg viewBox="0 0 24 24" width={size()} height={size()} aria-hidden="true">
      <path
        d="M14.5 5.5 8 12l6.5 6.5"
        fill="none"
        stroke="currentColor"
        stroke-width="2.2"
        stroke-linecap="round"
        stroke-linejoin="round"
      />
    </svg>
  )
}

export function Caret(props) {
  return (
    <svg
      class="caret"
      classList={{ 'is-open': props.open }}
      viewBox="0 0 24 24"
      width="16"
      height="16"
      aria-hidden="true"
    >
      <path
        d="M6 9.5 12 15l6-5.5"
        fill="none"
        stroke="currentColor"
        stroke-width="2.2"
        stroke-linecap="round"
        stroke-linejoin="round"
      />
    </svg>
  )
}

export function ArrowLeft() {
  return (
    <svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true">
      <path
        d="M19 12H6M11 6.5 5.5 12 11 17.5"
        fill="none"
        stroke="currentColor"
        stroke-width="2.1"
        stroke-linecap="round"
        stroke-linejoin="round"
      />
    </svg>
  )
}

export function Check() {
  return (
    <svg viewBox="0 0 24 24" width="13" height="13" aria-hidden="true">
      <path
        d="M5 12.5 9.2 17 19 7"
        fill="none"
        stroke="currentColor"
        stroke-width="2.8"
        stroke-linecap="round"
        stroke-linejoin="round"
      />
    </svg>
  )
}

export function GoogleIcon() {
  return (
    <svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true">
      <path
        fill="#4285F4"
        d="M23.5 12.3c0-.8-.1-1.6-.2-2.3H12v4.4h6.5a5.6 5.6 0 0 1-2.4 3.6v3h3.9c2.3-2.1 3.5-5.2 3.5-8.7z"
      />
      <path
        fill="#34A853"
        d="M12 24c3.2 0 5.9-1.1 7.9-2.9l-3.9-3c-1.1.7-2.4 1.2-4 1.2-3.1 0-5.7-2.1-6.6-4.9H1.4v3.1C3.4 21.3 7.4 24 12 24z"
      />
      <path
        fill="#FBBC05"
        d="M5.4 14.4A7.2 7.2 0 0 1 5 12c0-.8.1-1.6.4-2.4V6.5H1.4A12 12 0 0 0 0 12c0 1.9.5 3.8 1.4 5.5l4-3.1z"
      />
      <path
        fill="#EA4335"
        d="M12 4.8c1.7 0 3.3.6 4.5 1.8l3.4-3.4C17.9 1.1 15.2 0 12 0 7.4 0 3.4 2.7 1.4 6.5l4 3.1C6.3 6.8 8.9 4.8 12 4.8z"
      />
    </svg>
  )
}

export function PhoneIcon() {
  return (
    <svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true">
      <path
        fill="currentColor"
        d="M7 3.2c.3-.3.8-.4 1.2-.2l1.8.8c.4.2.7.6.7 1.1L10.6 7c0 .4-.2.8-.6 1L8.7 8.8a9.6 9.6 0 0 0 6.5 6.5l.8-1.3c.2-.4.6-.6 1-.6l2.1-.1c.5 0 .9.3 1.1.7l.8 1.8c.2.4.1.9-.2 1.2l-1.2 1.2c-.4.4-.9.6-1.5.5C11.2 17.6 6.4 12.8 5.3 6c-.1-.6.1-1.1.5-1.5L7 3.2z"
      />
    </svg>
  )
}

export function UserGlyph(props) {
  const size = () => props.size || 18
  return (
    <svg viewBox="0 0 24 24" width={size()} height={size()} aria-hidden="true">
      <circle cx="12" cy="8.2" r="3.1" fill="currentColor" />
      <path
        fill="currentColor"
        d="M6 18.4c.7-2.8 2.9-4.2 6-4.2s5.3 1.4 6 4.2c.2.6-.3 1.3-1 1.3H7c-.7 0-1.2-.7-1-1.3z"
      />
    </svg>
  )
}

export function StoreGlyph(props) {
  const size = () => props.size || 18
  return (
    <svg viewBox="0 0 24 24" width={size()} height={size()} aria-hidden="true">
      <path
        fill="currentColor"
        d="M3.8 9.2 5.2 4.8h13.6l1.4 4.4c0 1.5-1.3 2.6-2.8 2.6-.6 0-1.1-.2-1.5-.5-.4.3-.9.5-1.5.5s-1.1-.2-1.5-.5c-.4.3-.9.5-1.5.5s-1.1-.2-1.5-.5c-.4.3-.9.5-1.5.5-1.5 0-2.8-1.1-2.8-2.6z"
      />
      <path
        fill="currentColor"
        fill-rule="evenodd"
        d="M6.2 12.6h11.6v6.6c0 .5-.4.9-.9.9H7.1c-.5 0-.9-.4-.9-.9v-6.6zm3.5 2.1h4.6v5.4H9.7v-5.4z"
      />
    </svg>
  )
}

export function PinIcon() {
  return (
    <svg viewBox="0 0 48 48" aria-hidden="true">
      <path
        fill="#ff9f1a"
        d="M24 4c-7.2 0-13 5.7-13 12.8 0 9.6 11.2 20.8 12.2 21.7.4.4 1.1.4 1.5 0C25.8 37.6 37 26.4 37 16.8 37 9.7 31.2 4 24 4z"
      />
      <circle cx="24" cy="16.5" r="5.2" fill="#fff" />
    </svg>
  )
}

export function DealIcon() {
  return (
    <svg viewBox="0 0 48 48" aria-hidden="true">
      <rect x="6" y="6" width="36" height="36" rx="12" fill="#14b8a6" />
      <text
        x="24"
        y="33"
        text-anchor="middle"
        font-size="22"
        font-family="Nunito, Arial, sans-serif"
        font-weight="800"
        fill="#fff"
      >
        %
      </text>
    </svg>
  )
}

export function ShopIcon() {
  return (
    <svg viewBox="0 0 48 48" aria-hidden="true">
      <path fill="#7c6cff" d="M8 20 11.2 10h25.6L40 20v3.2c0 2.2-1.8 3.8-4 3.8-1 0-1.8-.3-2.5-.8-.6.5-1.5.8-2.5.8s-1.9-.3-2.5-.8c-.7.5-1.5.8-2.5.8s-1.8-.3-2.5-.8c-.6.5-1.5.8-2.5.8s-1.9-.3-2.5-.8c-.7.5-1.5.8-2.5.8-2.2 0-4-1.6-4-3.8V20z" />
      <path fill="#9b8cff" d="M14 28h20v12H14z" />
      <path fill="#fff" d="M21 32h6v8h-6z" />
      <path fill="#ffd166" d="M10 18h28l-1.2-4H11.2L10 18z" />
    </svg>
  )
}

export function MedalIcon() {
  return (
    <svg viewBox="0 0 48 48" aria-hidden="true">
      <path fill="#e23b4a" d="M16 6h8l4 12H20L16 6z" />
      <path fill="#f0b429" d="M24 6h8l-4 12h-8L24 6z" />
      <circle cx="24" cy="30" r="12" fill="#f6c445" />
      <circle cx="24" cy="30" r="8" fill="#ffe08a" />
      <path fill="#e8a317" d="m24 24.2 1.5 3.2 3.5.4-2.6 2.4.7 3.4L24 31.8l-3.1 1.8.7-3.4-2.6-2.4 3.5-.4L24 24.2z" />
    </svg>
  )
}
