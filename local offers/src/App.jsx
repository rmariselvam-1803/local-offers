import { createEffect, createSignal, Show } from 'solid-js'
import { messages } from './i18n'
import WelcomeScreen from './components/WelcomeScreen'
import LoginScreen from './components/LoginScreen'
import PhoneScreen from './components/PhoneScreen'
import CustomerHome from './components/CustomerHome'
import OwnerHome from './components/OwnerHome'

const HTML_LANG = { en: 'en', ta: 'ta', hi: 'hi' }

export default function App() {
  const [lang, setLang] = createSignal('en')
  const [role, setRole] = createSignal('customer')
  const [screen, setScreen] = createSignal('welcome')
  const t = () => messages[lang()]

  createEffect(() => {
    document.documentElement.lang = HTML_LANG[lang()] || 'en'
  })

  const choose = (nextRole) => {
    setRole(nextRole)
    setScreen(nextRole === 'owner' ? 'owner-login' : 'customer-login')
  }

  const goHome = () => setScreen(role() === 'owner' ? 'owner-home' : 'customer-home')
  const goLogin = () => setScreen(role() === 'owner' ? 'owner-login' : 'customer-login')

  return (
    <div class="device">
      <Show when={screen() === 'welcome'}>
        <WelcomeScreen t={t} lang={lang} onLang={setLang} onChoose={choose} />
      </Show>

      <Show when={screen() === 'owner-login' || screen() === 'customer-login'}>
        <LoginScreen
          role={role}
          t={t}
          lang={lang}
          onLang={setLang}
          onBack={() => setScreen('welcome')}
          onGoogle={goHome}
          onMobile={() => setScreen('phone')}
        />
      </Show>

      <Show when={screen() === 'phone'}>
        <PhoneScreen role={role} t={t} onBack={goLogin} onDone={goHome} />
      </Show>

      <Show when={screen() === 'customer-home'}>
        <CustomerHome t={t} onSignOut={() => setScreen('welcome')} />
      </Show>

      <Show when={screen() === 'owner-home'}>
        <OwnerHome t={t} onSignOut={() => setScreen('welcome')} />
      </Show>
    </div>
  )
}
