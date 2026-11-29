// One shared WebGPU device (`vgpu` 0.6) per page. The first island asks for the
// device, every other island draws on the same one, and the last to leave disposes
// it. When the browser takes the device away, every active panel is told and the
// next caller receives a fresh device.
import {init} from "vgpu"

/**
 * @template {{readonly lost: Promise<unknown>, dispose(): void}} Gpu
 * @param {() => Promise<Gpu>} open
 */
export function shareDevice(open) {
  /** @type {Promise<{readonly gpu: Gpu, readonly panels: Set<() => void>, gone: boolean}> | undefined} */
  let current

  /**
   * Join the shared device and register `onLost` for unexpected device loss.
   * @param {() => void} onLost
   * @param {boolean} [again]
   */
  const join = async (onLost, again = true) => {
    const asked = (current ??= open().then(gpu => {
      const shared = {gpu, panels: new Set(), gone: false}
      void gpu.lost.then(() => {
        // Disposing the device resolves the same promise: nothing is left to do then.
        if (shared.gone) return
        shared.gone = true
        if (current === asked) current = undefined
        if (shared.panels.size === 0) gpu.dispose()
        for (const tell of [...shared.panels]) tell()
      })
      return shared
    }))

    let shared
    try {
      shared = await asked
    } catch (error) {
      if (current === asked) current = undefined
      throw error
    }

    // A device lost while waiting to open cannot be drawn on: ask for a fresh one once.
    if (shared.gone) {
      if (!again) throw new Error("The device was lost as it opened, twice over.")
      return join(onLost, false)
    }

    shared.panels.add(onLost)
    return shared
  }

  /**
   * Release this panel's hold on the shared device; the last panel disposes it.
   * @param {{readonly gpu: Gpu, readonly panels: Set<() => void>, gone: boolean}} shared
   * @param {() => void} onLost
   */
  const leave = (shared, onLost) => {
    shared.panels.delete(onLost)
    if (shared.panels.size > 0) return
    if (!shared.gone) {
      shared.gone = true
      current = undefined
    }
    shared.gpu.dispose()
  }

  return {join, leave}
}

export const pageDevice = shareDevice(() => init())
