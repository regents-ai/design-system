import type {Gpu} from "vgpu"

export type Shareable = {readonly lost: Promise<unknown>; dispose(): void}

export type Shared<Device extends Shareable> = {
  readonly gpu: Device
  readonly panels: Set<() => void>
  gone: boolean
}

export type SharedDevicePool<Device extends Shareable> = {
  join(onLost: () => void, again?: boolean): Promise<Shared<Device>>
  leave(shared: Shared<Device>, onLost: () => void): void
}

export declare function shareDevice<Device extends Shareable>(
  open: () => Promise<Device>,
): SharedDevicePool<Device>

export declare const pageDevice: SharedDevicePool<Gpu>
