import { Index, Show, createSignal } from 'solid-js'
import { Chevron } from './Icons'

export default function PhoneScreen(props) {
  const [step, setStep] = createSignal('number')
  const [phone, setPhone] = createSignal('')
  const [digits, setDigits] = createSignal(['', '', '', ''])
  const [error, setError] = createSignal('')
  const [notice, setNotice] = createSignal('')
  let boxes = []
  const copy = () => props.t()
  const isOwner = () => props.role() === 'owner'

  const send = () => {
    if (phone().length !== 10) {
      setError(copy().phoneError)
      return
    }
    setError('')
    setNotice('')
    setDigits(['', '', '', ''])
    setStep('otp')
  }

  const verify = () => {
    if (digits().join('').length !== 4) {
      setError(copy().otpError)
      return
    }
    setError('')
    props.onDone()
  }

  const onDigit = (index, event) => {
    const value = event.currentTarget.value.replace(/\D/g, '').slice(-1)
    const next = digits().slice()
    next[index] = value
    setDigits(next)
    setError('')
    if (value && index < 3) boxes[index + 1]?.focus()
  }

  const onKey = (index, event) => {
    if (event.key === 'Backspace' && !digits()[index] && index > 0) {
      boxes[index - 1]?.focus()
    }
  }

  const onPaste = (event) => {
    const text = event.clipboardData.getData('text').replace(/\D/g, '').slice(0, 4)
    if (!text) return
    event.preventDefault()
    const next = ['', '', '', '']
    text.split('').forEach((char, index) => {
      next[index] = char
    })
    setDigits(next)
    boxes[Math.min(text.length, 3)]?.focus()
  }

  return (
    <section class="phone" classList={{ 'phone--owner': isOwner(), 'phone--customer': !isOwner() }}>
      <header class="phone-head">
        <button
          type="button"
          class="icon-btn"
          aria-label={copy().back}
          onClick={() => {
            if (step() === 'otp') {
              setStep('number')
              setError('')
              return
            }
            props.onBack()
          }}
        >
          <Chevron />
        </button>
      </header>

      <Show
        when={step() === 'otp'}
        fallback={
          <form
            class="phone-form"
            onSubmit={(event) => {
              event.preventDefault()
              send()
            }}
          >
            <h1>{copy().phoneTitle}</h1>
            <p class="sub">{copy().phoneSub}</p>
            <label class="field-label" for="mobile-number">
              {copy().phoneLabel}
            </label>
            <div class="phone-row">
              <span class="cc">+91</span>
              <input
                id="mobile-number"
                inputmode="numeric"
                autocomplete="tel"
                maxlength="10"
                placeholder="9876543210"
                value={phone()}
                onInput={(event) => {
                  setPhone(event.currentTarget.value.replace(/\D/g, '').slice(0, 10))
                  setError('')
                }}
              />
            </div>
            <Show when={error()}>
              <p class="error" role="alert">
                {error()}
              </p>
            </Show>
            <button class="primary" type="submit">
              {copy().sendOtp}
            </button>
          </form>
        }
      >
        <form
          class="phone-form"
          onSubmit={(event) => {
            event.preventDefault()
            verify()
          }}
        >
          <h1>{copy().otpTitle}</h1>
          <p class="sub">
            {copy().otpSub} +91 {phone()}
          </p>
          <div class="otp">
            <Index each={digits()}>
              {(digit, index) => (
                <input
                  ref={(element) => (boxes[index] = element)}
                  inputmode="numeric"
                  autocomplete={index === 0 ? 'one-time-code' : 'off'}
                  maxlength="1"
                  aria-label={`Digit ${index + 1}`}
                  value={digit()}
                  onInput={(event) => onDigit(index, event)}
                  onKeyDown={(event) => onKey(index, event)}
                  onPaste={onPaste}
                />
              )}
            </Index>
          </div>
          <Show when={error()}>
            <p class="error" role="alert">
              {error()}
            </p>
          </Show>
          <Show when={notice()}>
            <p class="notice">{notice()}</p>
          </Show>
          <button class="primary" type="submit">
            {copy().verify}
          </button>
          <button
            type="button"
            class="change"
            onClick={() => {
              setNotice(copy().sent)
              setDigits(['', '', '', ''])
              setError('')
              boxes[0]?.focus()
            }}
          >
            {copy().resend}
          </button>
          <p class="demo">{copy().demoHint}</p>
        </form>
      </Show>
    </section>
  )
}
