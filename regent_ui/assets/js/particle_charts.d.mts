export function nearest(across: number[], at: number): number
export function capturePlot(svg: SVGSVGElement): () => void
export function stopPlot(svg: SVGSVGElement): void
export function chartCursor(root: HTMLElement): {
  release(): void
  prepare(): void
  byKey(): boolean
  destroy(): void
}
export const ParticleChart: Record<string, () => void>
