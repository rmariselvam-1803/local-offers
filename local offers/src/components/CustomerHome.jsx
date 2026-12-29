import { For, Show, createMemo, createSignal } from 'solid-js'
import { CATEGORIES, CUSTOMER_OFFERS } from '../offers'

export default function CustomerHome(props) {
  const [query, setQuery] = createSignal('')
  const [category, setCategory] = createSignal('all')
  const copy = () => props.t()

  const chips = createMemo(() => [
    { id: 'all', label: copy().all },
    ...CATEGORIES.map((id) => ({ id, label: copy()[id] })),
  ])

  const offers = createMemo(() => {
    const text = query().trim().toLowerCase()
    return CUSTOMER_OFFERS.filter((offer) => {
      const categoryOk = category() === 'all' || offer.category === category()
      const haystack = `${offer.shop} ${offer.title}`.toLowerCase()
      return categoryOk && (!text || haystack.includes(text))
    })
  })

  return (
    <section class="home">
      <header class="topbar">
        <div>
          <p class="eyebrow">Local Offer Shop</p>
          <h1>{copy().offersNear}</h1>
        </div>
        <button type="button" class="text-btn" onClick={props.onSignOut}>
          {copy().signOut}
        </button>
      </header>

      <div class="home-body">
        <label class="search">
          <span class="sr-only">{copy().searchPh}</span>
          <input
            type="search"
            placeholder={copy().searchPh}
            value={query()}
            onInput={(event) => setQuery(event.currentTarget.value)}
          />
        </label>

        <div class="chips" role="tablist" aria-label={copy().category}>
          <For each={chips()}>
            {(chip) => (
              <button
                type="button"
                class="chip"
                classList={{ 'is-active': category() === chip.id }}
                role="tab"
                aria-selected={category() === chip.id}
                onClick={() => setCategory(chip.id)}
              >
                {chip.label}
              </button>
            )}
          </For>
        </div>

        <Show
          when={offers().length}
          fallback={<p class="empty">{copy().noMatch}</p>}
        >
          <div class="offer-grid">
            <For each={offers()}>
              {(offer) => (
                <article class="offer">
                  <div class="offer__row">
                    <h2>{offer.shop}</h2>
                    <span class={`pill pill--${offer.category}`}>{offer.discount}</span>
                  </div>
                  <p>{offer.title}</p>
                  <small>
                    {offer.distance} · {offer.area}
                  </small>
                </article>
              )}
            </For>
          </div>
        </Show>
      </div>
    </section>
  )
}
