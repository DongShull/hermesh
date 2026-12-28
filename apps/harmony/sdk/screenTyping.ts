// Screen flow messages use the Mac's microsecond clock for both caret and
// picture timestamps. Only echo text explicitly acknowledged as visible.
export interface ScreenEcho {
  text: string;
  x: number;
  y: number;
  height: number;
  size: number;
  cell: number;
  background: string;
  ink: string;
}

function colour(value: unknown): string | null {
  if (!Array.isArray(value) || value.length !== 3 ||
      !value.every((c) => Number.isInteger(c) && c >= 0 && c <= 255)) return null;
  return `rgb(${value.join(",")})`;
}

export class ScreenTyping {
  private pending = new Map<number, string>();
  private times = new Array<number>(24).fill(0);
  private tile = -1;
  private at = 0;
  echo: ScreenEcho | null = null;

  clear(): void {
    this.pending.clear();
    this.echo = null;
  }

  // Single, committed characters only. Keys, paste and pointer events
  // interrupt the sequence, even when older reports are still in flight.
  typed(number: number, text: string): void {
    if (text.length !== 1 || /[\u0000-\u001f\u007f-\u009f\ud800-\udfff]/.test(text)) {
      this.clear();
      return;
    }
    if (this.pending.size >= 64) this.clear();
    this.pending.set(number, text);
  }

  take(data: ArrayBuffer, width: number, height: number): void {
    const b = new DataView(data);
    if (b.byteLength < 13) return;
    const kind = b.getUint8(0);
    const at = b.getUint32(1) * 0x100000000 + b.getUint32(5);
    if (!Number.isSafeInteger(at) || at <= 0) return;
    if (kind === 112 || kind === 114) { // p: new tiles, r: restored page
      const mask = b.getUint32(9);
      for (let i = 0; i < 24; ++i) {
        if (mask & (1 << i)) this.times[i] = Math.max(this.times[i]!, at);
      }
      if (kind === 114) this.clear();
      else if (this.echo && this.times[this.tile]! >= this.at) this.echo = null;
      return;
    }
    if (kind !== 99 || !this.pending.size || data.byteLength > 4096) return;
    try {
      const c = JSON.parse(new TextDecoder().decode(new Uint8Array(data, 13))) as {
        number: number; ok: boolean; x: number; y: number; height: number; size: number;
        cell: number; ink: unknown; behind: unknown;
      };
      const text = this.pending.get(c.number);
      if (!text) return;
      for (const n of this.pending.keys()) if (n <= c.number) this.pending.delete(n);
      const previous = this.echo;
      this.echo = null;
      const ink = colour(c.ink);
      const background = colour(c.behind);
      if (c.ok !== true || !ink || !background || ![c.x, c.y, c.height, c.cell, c.size].every(Number.isFinite) ||
          c.x <= 0 || c.x > width || c.y < 0 || c.height < 4 || c.height > 256 || c.y + c.height > height ||
          c.cell < 0 || c.cell > c.height * 2 || c.size < 0 || c.size > 256 || !(c.size || c.cell)) return;
      const size = c.size || c.cell / 0.602;
      const x = c.x - (c.cell || size * 0.6) / 2;
      const y = c.y + c.height / 2;
      let row = 0;
      while (row < 11 && y >= (((row + 1) * height / 12) & ~15)) row++;
      const tile = row * 2 + Number(x >= ((width * 8 / 15) & ~15));
      if (this.times[tile]! >= at) return;
      const append = previous && this.tile === tile && Math.abs(c.y - previous.y) < 2 &&
        c.x > previous.x && c.x - previous.x <= c.height * 2 && c.height === previous.height;
      this.echo = {
        text: append ? (previous.text + text).slice(-32) : text,
        x: c.x, y: c.y, height: c.height, size, cell: c.cell, ink, background,
      };
      this.at = at;
      this.tile = tile;
    } catch {
      this.clear();
    }
  }
}

export interface ScreenRectDto {
  x: number;
  y: number;
  width: number;
  height: number;
}

/**
 * The part of the picture that fits in `bounds`, as fractions of the picture:
 * what ScreenSurface reports to a flow machine as Screen.V1.View, mirroring iOS tellView().
 */
export function screenViewportFraction(picture: ScreenRectDto, bounds: ScreenRectDto): ScreenRectDto | null {
  if (picture.width <= 0 || picture.height <= 0 || bounds.width <= 0 || bounds.height <= 0) return null;
  const left = Math.max(picture.x, bounds.x);
  const top = Math.max(picture.y, bounds.y);
  const right = Math.min(picture.x + picture.width, bounds.x + bounds.width);
  const bottom = Math.min(picture.y + picture.height, bounds.y + bounds.height);
  if (right <= left || bottom <= top) return null;
  return {
    x: (left - picture.x) / picture.width,
    y: (top - picture.y) / picture.height,
    width: (right - left) / picture.width,
    height: (bottom - top) / picture.height,
  };
}

/**
 * Newly committed key-bar text: any non-empty append after the previous committed value,
 * not only the single-character increment the old streaming path accepted.
 */
export function screenKeyBarInsertDelta(previous: string, next: string): string {
  if (next.length > previous.length && next.startsWith(previous)) {
    return next.slice(previous.length);
  }
  return "";
}
