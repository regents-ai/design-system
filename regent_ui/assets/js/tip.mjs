// Opens a `Regent.Primitives.tip` after a brief mouse rest on its "i" or figure, and
// closes it a moment after the mouse leaves both that and its words, so the mouse can
// cross onto the words without accidental flashes while crossing a page. Moving straight
// to an adjacent tip while one is open (or within the warm window) opens it at once with
// `data-instant` so dense rows and toolbars scan without waiting.
// A click right after hover arrival keeps its words open until Escape, a press elsewhere,
// or another click on the "i"; clicking once the reader has already lingered closes it.
// Touch, pen and keyboard open a tip only by a press, handled natively by `popovertarget`.
const openDelay = 140;
const leaveDelay = 120;
const pinWindow = 250;
const warmWindow = 300;
const openedByMouse = new WeakMap();
let activeMouseWords = null;
let warmUntil = 0;
let opening;
let closing;

const tipAt = target => (target instanceof Element ? target.closest(".rg-tip") : null);
const wordsOf = tip => tip?.querySelector(":scope > .rg-tip-body") ?? null;

const showTip = (words, button) => {
  try {
    words.showPopover({ source: button });
  } catch {
    words.showPopover();
  }
};

document.addEventListener("pointerover", event => {
  const tip = tipAt(event.target);
  if (!tip || event.pointerType !== "mouse") return;
  clearTimeout(closing);
  const button = event.target.closest(".rg-tip-button");
  const words = wordsOf(tip);
  if (!button || !words || words.matches(":popover-open")) return;
  clearTimeout(opening);

  const openNow = instant => {
    if (!button.isConnected || words.matches(":popover-open")) return;
    if (activeMouseWords && activeMouseWords !== words && activeMouseWords.matches(":popover-open")) {
      activeMouseWords.toggleAttribute("data-instant", true);
      activeMouseWords.hidePopover();
    }
    words.toggleAttribute("data-instant", instant);
    showTip(words, button);
    openedByMouse.set(words, Date.now());
    activeMouseWords = words;
  };

  const isWarm = Boolean(activeMouseWords?.matches(":popover-open")) || Date.now() < warmUntil;
  if (isWarm) openNow(true);
  else opening = setTimeout(() => openNow(false), openDelay);
});

document.addEventListener("pointerout", event => {
  const tip = tipAt(event.target);
  if (!tip || event.pointerType !== "mouse" || tip.contains(event.relatedTarget)) return;
  clearTimeout(opening);
  const words = wordsOf(tip);
  if (!words || !openedByMouse.has(words) || !words.matches(":popover-open")) return;
  clearTimeout(closing);
  closing = setTimeout(() => {
    if (openedByMouse.has(words) && words.matches(":popover-open")) {
      words.removeAttribute("data-instant");
      words.hidePopover();
      warmUntil = Date.now() + warmWindow;
    }
  }, leaveDelay);
});

document.addEventListener("click", event => {
  const button = event.target instanceof Element ? event.target.closest(".rg-tip-button") : null;
  if (!button) return;
  clearTimeout(opening);
  const words = wordsOf(button.closest(".rg-tip"));
  if (!words) return;
  if (!openedByMouse.has(words) || !words.matches(":popover-open")) {
    words.toggleAttribute("data-instant", event.detail === 0);
    return;
  }
  const elapsed = Date.now() - openedByMouse.get(words);
  openedByMouse.delete(words);
  if (activeMouseWords === words) activeMouseWords = null;
  // If hover just opened it as the pointer arrived to click, pin it instead of toggling shut.
  if (elapsed < pinWindow) event.preventDefault();
});

document.addEventListener(
  "toggle",
  event => {
    if (event.newState !== "closed") return;
    if (openedByMouse.has(event.target)) warmUntil = Math.max(warmUntil, Date.now() + warmWindow);
    openedByMouse.delete(event.target);
    if (activeMouseWords === event.target) activeMouseWords = null;
  },
  true
);
