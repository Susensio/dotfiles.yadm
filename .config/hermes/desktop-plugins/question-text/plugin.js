// Shows an approval's sentences above its command. The app draws the description only when there is no command
// (hermes-agent issue 133398); drop this plugin when a release shows both.
// It adds one element to a card and never touches the command or the buttons: when a release changes the card, the
// sentences are missing again and nothing else breaks.
import { host } from '@hermes/plugin-sdk'

const CARD = '[data-slot="tool-approval-card"][data-request-id]'
const MARK = 'data-question-text'
const KEEP = 50

/** The description as paragraphs of plain and bold runs. Text only, never markup. */
const paragraphs = text => text.trim().split(/\n{2,}/).map(part =>
  part.split(/(\*\*[^*\n]+\*\*)/).filter(Boolean).map(run =>
    /^\*\*[^*\n]+\*\*$/.test(run) ? { bold: true, text: run.slice(2, -2) } : { bold: false, text: run }))

// The server sends the bare warning sign, because it spells out invisible characters; U+FE0F here asks for its colour.
const colour = text => text.replace(/\u26A0(?!\uFE0F)/g, '\u26A0\uFE0F')

const squeeze = text => text.replace(/\*\*/g, '').replace(/\s+/g, ' ').trim()

function draw(card, description) {
  if (card.querySelector(`[${MARK}]`)) return
  const plain = squeeze(description)
  // Already on the card: a question without a command, a schedule card, or a release that has the fix.
  if (!plain || squeeze(card.textContent).includes(plain)) return
  const box = document.createElement('div')
  box.setAttribute(MARK, '')
  box.style.cssText = 'display:flex;flex-direction:column;gap:0.5rem;padding:0.625rem 0.625rem 0.25rem;' +
    'font-size:0.8125rem;line-height:1.5;color:var(--ui-text-primary);overflow-wrap:anywhere'
  for (const runs of paragraphs(description)) {
    const p = document.createElement('p')
    p.style.cssText = 'margin:0;white-space:pre-wrap'
    for (const run of runs) {
      const el = document.createElement(run.bold ? 'strong' : 'span')
      el.textContent = colour(run.text)
      p.append(el)
    }
    box.append(p)
  }
  card.prepend(box)
}

export default {
  id: 'question-text',
  name: 'Question text',
  defaultEnabled: true,
  description: 'Shows why an approval is asked, above its command.',
  register(ctx) {
    const known = new Map() // request id -> description
    const asked = new Set()

    const remember = (id, description) => {
      if (typeof id !== 'string' || typeof description !== 'string') return
      known.set(id, description)
      if (known.size > KEEP) known.delete(known.keys().next().value)
    }

    // A card that was waiting before this plugin loaded, or whose event was missed: ask once for the pending ones.
    const lookUp = async id => {
      if (asked.has(id)) return
      asked.add(id)
      const sessions = [host.state.focusedSessionId?.get?.(), host.state.activeSessionId?.get?.()]
      for (const session_id of new Set(sessions.filter(Boolean))) {
        try {
          const { approvals = [] } = await host.request('approval.pending', { session_id })
          for (const a of approvals) remember(a.request_id, a.description)
        } catch { /* the card stays as the app draws it */ }
      }
      if (known.has(id)) scan()
    }

    const scan = () => {
      for (const card of document.querySelectorAll(CARD)) {
        const id = card.getAttribute('data-request-id')
        if (known.has(id)) draw(card, known.get(id))
        else void lookUp(id)
      }
    }

    ctx.onEvent('approval.request', event => {
      const p = event.payload ?? {}
      remember(p.prompt_id ?? p.request_id, p.description)
      scan()
    })

    const observer = new MutationObserver(scan)
    observer.observe(document.body, { childList: true, subtree: true })
    ctx.onDispose(() => {
      observer.disconnect()
      for (const el of document.querySelectorAll(`[${MARK}]`)) el.remove()
    })
    scan()
  }
}
