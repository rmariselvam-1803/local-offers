import { For, Show, createSignal } from 'solid-js'
import { LANGS } from '../i18n'
import { Caret } from './Icons'

export default function LangMenu(props) {
  const [open, setOpen] = createSignal(false)
  const current = () => LANGS.find((item) => item.id === props.lang()) || LANGS[0]

  return (
    <div
      class="lang"
      onFocusOut={(event) => {
        if (!event.currentTarget.contains(event.relatedTarget)) setOpen(false)
      }}
      onKeyDown={(event) => {
        if (event.key === 'Escape') setOpen(false)
      }}
    >
      <button
        type="button"
        class="lang__btn"
        aria-haspopup="listbox"
        aria-expanded={open()}
        aria-label={props.t().langMenu}
        onClick={() => setOpen((value) => !value)}
      >
        <span>{current().label}</span>
        <Caret open={open()} />
      </button>
      <Show when={open()}>
        <ul class="lang__menu" role="listbox" aria-label={props.t().langMenu}>
          <For each={LANGS}>
            {(item) => (
              <li>
                <button
                  type="button"
                  role="option"
                  aria-selected={item.id === props.lang()}
                  onClick={() => {
                    props.onLang(item.id)
                    setOpen(false)
                  }}
                >
                  {item.label}
                </button>
              </li>
            )}
          </For>
        </ul>
      </Show>
    </div>
  )
}
