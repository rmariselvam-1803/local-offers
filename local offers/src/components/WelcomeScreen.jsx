import { For, createSignal, onCleanup, onMount } from 'solid-js'
import LangMenu from './LangMenu'
import { CustomerArt, Logo, OwnerArt, StreetScene } from './Art'
import { DealIcon, MedalIcon, PinIcon, ShopIcon, StoreGlyph, UserGlyph } from './Icons'

export default function WelcomeScreen(props) {
  const [slide, setSlide] = createSignal(0)
  const copy = () => props.t()

  onMount(() => {
    const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches
    if (reduce) return
    const id = setInterval(() => setSlide((value) => (value + 1) % 3), 4500)
    onCleanup(() => clearInterval(id))
  })

  return (
    <section class="welcome">
      <div class="welcome__bg" aria-hidden="true">
        <StreetScene id="blur" variant={0} />
      </div>
      <div class="welcome__veil" aria-hidden="true" />

      <div class="welcome__content">
        <div class="welcome__top">
          <LangMenu t={props.t} lang={props.lang} onLang={props.onLang} />
        </div>

        <div class="brand">
          <Logo />
          <h1 class="title">
            Local <span class="gold">Offer</span> Shop
          </h1>
          <p class="tagline">{copy().tagline}</p>
        </div>

        <div class="hello-block">
          <h2 class="hello">
            {copy().welcome} <span aria-hidden="true">👋</span>
          </h2>
          <p class="how">{copy().how}</p>
        </div>

        <div class="roles">
          <button type="button" class="role" onClick={() => props.onChoose('customer')}>
            <span class="role__art">
              <CustomerArt />
            </span>
            <span class="role__body">
              <span class="role__badge role__badge--customer">
                <UserGlyph />
              </span>
              <span class="role__title">{copy().customer}</span>
              <span class="role__desc">{copy().customerDesc}</span>
              <ChevronMark />
            </span>
          </button>

          <button type="button" class="role" onClick={() => props.onChoose('owner')}>
            <span class="role__art">
              <OwnerArt />
            </span>
            <span class="role__body">
              <span class="role__badge role__badge--owner">
                <StoreGlyph />
              </span>
              <span class="role__title">{copy().owner}</span>
              <span class="role__desc">{copy().ownerDesc}</span>
              <ChevronMark />
            </span>
          </button>
        </div>

        <ul class="features">
          <li class="feature">
            <PinIcon />
            <span>{copy().nearby}</span>
          </li>
          <li class="feature">
            <DealIcon />
            <span>{copy().deals}</span>
          </li>
          <li class="feature">
            <ShopIcon />
            <span>{copy().shops}</span>
          </li>
          <li class="feature">
            <MedalIcon />
            <span>{copy().trusted}</span>
          </li>
        </ul>
      </div>

      <div class="banner">
        <div class="dots" role="tablist" aria-label={copy().highlights}>
          <For each={[0, 1, 2]}>
            {(index) => (
              <button
                type="button"
                class="dot"
                classList={{ 'is-active': slide() === index }}
                role="tab"
                aria-selected={slide() === index}
                aria-label={copy().slides[index]}
                onClick={() => setSlide(index)}
              />
            )}
          </For>
        </div>
        <StreetScene id="live" variant={slide()} />
      </div>
    </section>
  )
}

function ChevronMark() {
  return (
    <svg class="role__go" viewBox="0 0 24 24" aria-hidden="true">
      <path
        d="M9 6.5 15 12l-6 5.5"
        fill="none"
        stroke="currentColor"
        stroke-width="2.2"
        stroke-linecap="round"
        stroke-linejoin="round"
      />
    </svg>
  )
}
