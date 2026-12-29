import { For, Show, createSignal } from 'solid-js'
import LangMenu from './LangMenu'
import { CustomerHero, OwnerHero } from './Art'
import { ArrowLeft, Check, GoogleIcon, PhoneIcon, StoreGlyph, UserGlyph } from './Icons'

export default function LoginScreen(props) {
  const [docOpen, setDocOpen] = createSignal(false)
  const copy = () => props.t()
  const isOwner = () => props.role() === 'owner'
  const perks = () => (isOwner() ? copy().ownerPerks : copy().customerPerks)

  return (
    <section class="login" classList={{ 'login--owner': isOwner(), 'login--customer': !isOwner() }}>
      <div class="login-hero">
        <Show when={isOwner()} fallback={<CustomerHero />}>
          <OwnerHero />
        </Show>
        <div class="login-hero__shade" />
        <header class="login-bar">
          <button type="button" class="icon-btn" onClick={props.onBack} aria-label={copy().back}>
            <svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true">
              <path
                d="M14.5 5.5 8 12l6.5 6.5"
                fill="none"
                stroke="currentColor"
                stroke-width="2.2"
                stroke-linecap="round"
                stroke-linejoin="round"
              />
            </svg>
          </button>
          <LangMenu t={props.t} lang={props.lang} onLang={props.onLang} />
        </header>
        <div class="login-badge" aria-hidden="true">
          <Show when={isOwner()} fallback={<UserGlyph size={30} />}>
            <StoreGlyph size={30} />
          </Show>
        </div>
      </div>

      <div class="login-body">
        <h1>{isOwner() ? copy().ownerLogin : copy().customerLogin}</h1>
        <p class="lede">{isOwner() ? copy().ownerLoginSub : copy().customerLoginSub}</p>

        <button type="button" class="auth-btn" onClick={props.onGoogle}>
          <GoogleIcon />
          <span>{copy().google}</span>
        </button>

        <div class="or" aria-hidden="true">
          <span />
          <em>{copy().or}</em>
          <span />
        </div>

        <button type="button" class="auth-btn" onClick={props.onMobile}>
          <PhoneIcon />
          <span>{copy().mobileCta}</span>
        </button>

        <ul class="perks">
          <For each={perks()}>
            {(item) => (
              <li>
                <span class="tick">
                  <Check />
                </span>
                <span>{item}</span>
              </li>
            )}
          </For>
        </ul>

        <button type="button" class="change" onClick={props.onBack}>
          <ArrowLeft />
          <span>{copy().changeType}</span>
        </button>

        <p class="legal">
          {copy().legal}
          <br />
          <button type="button" class="text-link" onClick={() => setDocOpen(true)}>
            {copy().legalLink}
          </button>
        </p>
      </div>

      <Show when={docOpen()}>
        <div class="sheet-back" role="presentation" onClick={() => setDocOpen(false)}>
          <div
            class="sheet"
            role="dialog"
            aria-modal="true"
            aria-labelledby="legal-title"
            onClick={(event) => event.stopPropagation()}
          >
            <h2 id="legal-title">{copy().termsTitle}</h2>
            <p>{copy().termsBody}</p>
            <h2>{copy().privacyTitle}</h2>
            <p>{copy().privacyBody}</p>
            <button type="button" class="primary" onClick={() => setDocOpen(false)}>
              {copy().close}
            </button>
          </div>
        </div>
      </Show>
    </section>
  )
}
