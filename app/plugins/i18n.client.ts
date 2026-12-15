import { getLang, translate } from '~/utils/i18n'

/**
 * English mode: translates the rendered interface in place.
 * Text inside elements marked translate="no" (user content: names, chat, descriptions) is left as written.
 */
export default defineNuxtPlugin(() => {
  document.documentElement.lang = getLang()
  if (getLang() !== 'en') return

  const ATTRS = ['placeholder', 'aria-label', 'title', 'alt']
  const skip = (el: Element | null) => !!el?.closest('[translate="no"], textarea, script, style, [contenteditable="true"]')

  const text = (n: Text) => {
    if (skip(n.parentElement)) return
    const t = translate(n.nodeValue ?? '')
    if (t !== null && t !== n.nodeValue) n.nodeValue = t
  }
  const attrs = (el: Element) => {
    if (skip(el)) return
    for (const a of ATTRS) {
      const v = el.getAttribute(a)
      if (!v) continue
      const t = translate(v)
      if (t !== null && t !== v) el.setAttribute(a, t)
    }
  }
  const walk = (root: Node) => {
    if (root.nodeType === 3) return text(root as Text)
    if (root.nodeType !== 1) return
    attrs(root as Element)
    const w = document.createTreeWalker(root, NodeFilter.SHOW_TEXT | NodeFilter.SHOW_ELEMENT)
    let n: Node | null
    while ((n = w.nextNode())) n.nodeType === 3 ? text(n as Text) : attrs(n as Element)
  }

  const obs = new MutationObserver(list => {
    for (const m of list) {
      if (m.type === 'characterData') text(m.target as Text)
      else if (m.type === 'attributes') attrs(m.target as Element)
      else m.addedNodes.forEach(walk)
    }
  })
  const start = () => {
    walk(document.body)
    obs.observe(document.body, { subtree: true, childList: true, characterData: true, attributes: true, attributeFilter: ATTRS })
  }
  document.body ? start() : addEventListener('DOMContentLoaded', start)

  // native dialogs and the tab title
  const wrap = <T extends (...a: any[]) => any>(f: T) => ((msg?: string, ...rest: any[]) => f.call(window, msg ? translate(String(msg)) ?? msg : msg, ...rest)) as T
  window.confirm = wrap(window.confirm)
  window.alert = wrap(window.alert)
  window.prompt = wrap(window.prompt)
  const titleEl = document.querySelector('title')
  const fixTitle = () => { const t = translate(document.title); if (t && t !== document.title) document.title = t }
  if (titleEl) new MutationObserver(fixTitle).observe(titleEl, { childList: true, characterData: true, subtree: true })
  fixTitle()
})
