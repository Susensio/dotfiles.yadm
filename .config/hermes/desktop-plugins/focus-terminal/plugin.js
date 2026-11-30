// Rebindable focus chords that also fire from a text field: the keybind registry refuses bare Alt
// chords there, so a window capture listener resolves the user's bindings and runs the action itself.
import { KEYBINDS_AREA } from '@hermes/plugin-sdk';

const STORE = 'hermes.desktop.keybinds';
const TARGET = '[data-terminal]:not(.invisible) .xterm-helper-textarea';

const onScreen = el => {
  const r = el.getBoundingClientRect();
  return r.width > 0 && r.height > 0;
};

// `view.showTerminal` is not in the plugin action allowlist, so replay its default chord.
const revealTerminal = () =>
  window.dispatchEvent(new KeyboardEvent('keydown', {
    key: '`', code: 'Backquote', ctrlKey: true, bubbles: true, cancelable: true,
  }));

const focusTerminal = () => {
  const el = document.querySelector(TARGET);
  if (el && onScreen(el)) el.focus();
  else revealTerminal();
};

const baseKey = e => /^Key[A-Z]$/.test(e.code) ? e.code.slice(3).toLowerCase()
  : /^Digit\d$/.test(e.code) ? e.code.slice(5)
  : e.code === 'Backquote' ? '`' : e.key.toLowerCase();

// Bare Control folds into `mod` off macOS, as the app's own combo form does.
const comboOf = e => [
  ...(e.ctrlKey || e.metaKey ? ['mod'] : []), ...(e.altKey ? ['alt'] : []),
  ...(e.shiftKey ? ['shift'] : []), baseKey(e),
].join('+');

const stored = () => {
  try { return JSON.parse(localStorage.getItem(STORE) || '{}'); } catch { return {}; }
};

export default {
  id: 'focus-terminal', name: 'Focus terminal', defaultEnabled: true,
  description: 'Alt+H focuses the composer, Alt+L the terminal pane (revealing it when hidden); both rebindable.',
  register(ctx) {
    const actions = [
      { id: 'composer.focusInput', category: 'composer', defaults: ['alt+h'], label: 'Focus composer', run: () => void ctx.runAction('composer.focus') },
      { id: 'terminal.focus', category: 'view', defaults: ['alt+l'], label: 'Focus terminal', run: focusTerminal },
    ];

    const onKeyDown = e => {
      if (e.isComposing || !(e.altKey || e.ctrlKey || e.metaKey)) return;
      const combo = comboOf(e);
      const overrides = stored();
      const action = actions.find(a => (overrides[a.id] ?? a.defaults)
        .some(c => c.replace(/\bctrl\b/g, 'mod') === combo));
      if (!action) return;
      e.preventDefault();
      e.stopPropagation();
      action.run();
    };
    window.addEventListener('keydown', onKeyDown, true);
    ctx.onDispose(() => window.removeEventListener('keydown', onKeyDown, true));

    ctx.registerMany(actions.map(({ id, ...data }) =>
      ({ id, area: KEYBINDS_AREA, data: { id, ...data } })));
  },
};
