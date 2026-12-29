import { For, Show, createMemo, createSignal } from 'solid-js'
import { CATEGORIES, STARTER_SHOP_OFFERS } from '../offers'

export default function OwnerHome(props) {
  const [offers, setOffers] = createSignal(STARTER_SHOP_OFFERS)
  const [open, setOpen] = createSignal(false)
  const [title, setTitle] = createSignal('')
  const [discount, setDiscount] = createSignal('')
  const [category, setCategory] = createSignal('fashion')
  const [error, setError] = createSignal('')
  const copy = () => props.t()

  const totals = createMemo(() =>
    offers().reduce(
      (sum, offer) => ({
        views: sum.views + offer.views,
        claims: sum.claims + offer.claims,
      }),
      { views: 0, claims: 0 },
    ),
  )

  const resetForm = () => {
    setTitle('')
    setDiscount('')
    setCategory('fashion')
    setError('')
  }

  const save = (event) => {
    event.preventDefault()
    if (!title().trim()) {
      setError(copy().needTitle)
      return
    }
    setOffers((list) => [
      {
        id: `offer-${Date.now()}`,
        title: title().trim(),
        discount: discount().trim() || 'OFFER',
        category: category(),
        views: 0,
        claims: 0,
      },
      ...list,
    ])
    resetForm()
    setOpen(false)
  }

  return (
    <section class="home home--owner">
      <header class="topbar">
        <div>
          <p class="eyebrow">Local Offer Shop</p>
          <h1>{copy().myShop}</h1>
        </div>
        <button type="button" class="text-btn" onClick={props.onSignOut}>
          {copy().signOut}
        </button>
      </header>

      <div class="home-body">
        <div class="stats">
          <article class="stat">
            <strong>{offers().length}</strong>
            <span>{copy().liveOffers}</span>
          </article>
          <article class="stat">
            <strong>{totals().views}</strong>
            <span>{copy().views}</span>
          </article>
          <article class="stat">
            <strong>{totals().claims}</strong>
            <span>{copy().claims}</span>
          </article>
        </div>

        <button type="button" class="primary" onClick={() => setOpen((value) => !value)}>
          {open() ? copy().cancel : copy().create}
        </button>

        <Show when={open()}>
          <form class="form" onSubmit={save}>
            <label for="offer-title">{copy().offerTitle}</label>
            <input
              id="offer-title"
              value={title()}
              placeholder={copy().titlePh}
              onInput={(event) => setTitle(event.currentTarget.value)}
            />
            <label for="offer-discount">{copy().discount}</label>
            <input
              id="offer-discount"
              value={discount()}
              placeholder={copy().discountPh}
              onInput={(event) => setDiscount(event.currentTarget.value)}
            />
            <label for="offer-category">{copy().category}</label>
            <select
              id="offer-category"
              value={category()}
              onChange={(event) => setCategory(event.currentTarget.value)}
            >
              <For each={CATEGORIES}>
                {(id) => <option value={id}>{copy()[id]}</option>}
              </For>
            </select>
            <Show when={error()}>
              <p class="error" role="alert">
                {error()}
              </p>
            </Show>
            <button class="primary" type="submit">
              {copy().saveOffer}
            </button>
            <p class="hint">{copy().shopHint}</p>
          </form>
        </Show>

        <h2 class="section-title">{copy().activeOffers}</h2>
        <div class="offer-grid">
          <For each={offers()}>
            {(offer) => (
              <article class="offer">
                <div class="offer__row">
                  <span class={`pill pill--${offer.category}`}>{offer.discount}</span>
                  <span class="status">{copy().statusActive}</span>
                </div>
                <h2>{offer.title}</h2>
                <p class="meta">
                  {copy().views} {offer.views} · {copy().claims} {offer.claims}
                </p>
                <button
                  type="button"
                  class="remove"
                  onClick={() => setOffers((list) => list.filter((item) => item.id !== offer.id))}
                >
                  {copy().remove}
                </button>
              </article>
            )}
          </For>
        </div>
      </div>
    </section>
  )
}
