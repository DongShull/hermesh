// Hermesh custom non-Material visual design palette (Light & Dark modes), haptic feedback,
// clipboard helper, and unified vector icon & brand primitives matching iOS Components.swift.

import { pasteboard } from '@kit.BasicServicesKit';
import { AppStore } from '../model/AppModel';

export interface HermeshPalette {
  isDark: boolean;
  bg: string;
  surface: string;
  surfaceElevated: string;
  surfaceCode: string;
  ink: string;
  inkSecondary: string;
  inkTertiary: string;
  border: string;
  borderSubtle: string;
  separator: string;
  fill: string;
  fill2: string;
  fill3: string;
  accent: string;
  accentSoft: string;
  accentText: string;
  brandAccent: string;
  brandAccentSoft: string;
  bubble: string;
  bubbleText: string;
  indicatorOrange: string;
  success: string;
  successSoft: string;
  warning: string;
  warningSoft: string;
  danger: string;
  dangerSoft: string;
  diffAddBg: string;
  diffAddFg: string;
  diffDelBg: string;
  diffDelFg: string;
  gitAdd: string;
  gitDel: string;
  gitMerged: string;
  gitDirty: string;
  mathArgb: number;
}

export const LIGHT_PALETTE: HermeshPalette = {
  isDark: false,
  bg: '#F2F2F7',
  surface: '#FFFFFF',
  surfaceElevated: '#F4F4F7',
  surfaceCode: '#F6F7FA',
  ink: '#111113',
  inkSecondary: '#636366',
  inkTertiary: '#8E8E93',
  border: '#E2E2E8',
  borderSubtle: '#ECECF0',
  separator: '#E5E5EA',
  fill: '#0C000000',
  fill2: '#14000000',
  fill3: '#20000000',
  accent: '#18181B',
  accentSoft: '#E8E8ED',
  accentText: '#2D4AE6',
  brandAccent: '#3D5BFF',
  brandAccentSoft: '#1A3D5BFF',
  bubble: '#3D5BFF',
  bubbleText: '#FFFFFF',
  indicatorOrange: '#FF9500',
  success: '#16794B',
  successSoft: '#E6F6EE',
  warning: '#B45309',
  warningSoft: '#FFF3DC',
  danger: '#C81E1E',
  dangerSoft: '#FEE6E6',
  diffAddBg: '#E7F6EC',
  diffAddFg: '#14532D',
  diffDelBg: '#FCE8E8',
  diffDelFg: '#7F1D1D',
  gitAdd: '#2F7D4A',
  gitDel: '#9F323B',
  gitMerged: '#6E4AC8',
  gitDirty: '#B56812',
  mathArgb: 0xff111113,
};

export const DARK_PALETTE: HermeshPalette = {
  isDark: true,
  bg: '#0B0B0D',
  surface: '#17171A',
  surfaceElevated: '#222227',
  surfaceCode: '#18181B',
  ink: '#F5F5F7',
  inkSecondary: '#98989F',
  inkTertiary: '#636368',
  border: '#2C2C32',
  borderSubtle: '#222227',
  separator: '#2A2A30',
  fill: '#0EFFFFFF',
  fill2: '#17FFFFFF',
  fill3: '#24FFFFFF',
  accent: '#F5F5F7',
  accentSoft: '#2A2A30',
  accentText: '#8FA2FF',
  brandAccent: '#4A66FF',
  brandAccentSoft: '#295B79FF',
  bubble: '#4A66FF',
  bubbleText: '#FFFFFF',
  indicatorOrange: '#FF9F0A',
  success: '#34D399',
  successSoft: '#132B21',
  warning: '#FBBF24',
  warningSoft: '#2D220D',
  danger: '#F87171',
  dangerSoft: '#2E1618',
  diffAddBg: '#0E291B',
  diffAddFg: '#86EFAC',
  diffDelBg: '#2F1215',
  diffDelFg: '#FCA5A5',
  gitAdd: '#70A365',
  gitDel: '#DC848A',
  gitMerged: '#A88CE8',
  gitDirty: '#E29D46',
  mathArgb: 0xfff5f5f7,
};

export function paletteForMode(darkMode: boolean): HermeshPalette {
  return darkMode ? DARK_PALETTE : LIGHT_PALETTE;
}

export { triggerHaptic } from './Haptic';

export function copyTextToClipboard(text: string): void {
  try {
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
    const sysBoard = pasteboard.getSystemPasteboard();
    sysBoard.setData(data).catch(() => {
      // Best-effort clipboard write
    });
  } catch {
    // Best-effort clipboard write
  }
}

const hostedAgentDomains: Map<string, string[]> = new Map<string, string[]>([
  ['Muse', ['meta.ai']],
  ['ChatGPT', ['chatgpt.com']],
  ['Claude', ['claude.ai']],
  ['Grok Bot', ['cursor.com', 'anysphere.cursor-mcp']],
  ['Cursor', ['cursor.com']]
]);

export function normalizeAgentKey(agentId: string): string {
  let name = agentId.trim();
  const open = name.lastIndexOf(' (');
  if (open > 0 && name.endsWith(')')) {
    const host = name.slice(open + 2, -1);
    const app = name.slice(0, open);
    const domains = hostedAgentDomains.get(app);
    if (!domains || !/^[a-z0-9-]+(\.[a-z0-9-]+)*$/.test(host) ||
      !domains.some((domain: string) => host === domain || host.endsWith('.' + domain))) {
      return name;
    }
    name = app;
  }
  return name.toLowerCase().replace(/[\s_]+/g, '-');
}

export function rawfileIconForAgent(agentId: string): string {
  const clean: string = normalizeAgentKey(agentId);
  if (clean === 'claude' || clean === 'claude-code' || clean === 'anthropic') return 'icons/logo_claude.png';
  if (clean === 'codex' || clean === 'openai' || clean === 'chatgpt') return 'icons/logo_codex.png';
  if (clean === 'antigravity') return 'icons/logo_antigravity.png';
  if (clean === 'gemini' || clean === 'google' || clean === 'gemini-cli') return 'icons/logo_gemini.png';
  if (clean === 'cursor' || clean === 'cursor-agent') return 'icons/logo_cursor.png';
  if (clean === 'copilot' || clean === 'github-copilot') return 'icons/logo_copilot.svg';
  if (clean === 'deepseek') return 'icons/logo_deepseek.png';
  if (clean === 'grok' || clean === 'xai') return 'icons/logo_grok.png';
  if (clean === 'grokbot' || clean === 'grok-bot') return 'icons/logo_grokbot.png';
  if (clean === 'kimi' || clean === 'moonshot' || clean === 'kimi-cli') return 'icons/logo_kimi.png';
  if (clean === 'kiro') return 'icons/logo_kiro.png';
  if (clean === 'minimax') return 'icons/logo_minimax.png';
  if (clean === 'muse') return 'icons/logo_muse.png';
  if (clean === 'omp') return 'icons/logo_omp.png';
  if (clean === 'openclaw') return 'icons/logo_openclaw.png';
  if (clean === 'opencode' || clean === 'opencode-go') return 'icons/logo_opencode.png';
  if (clean === 'qoder' || clean === 'qoder-cn') return 'icons/logo_qoder.png';
  if (clean === 'qwen' || clean === 'qwen-code' || clean === 'bailian' || clean === 'dashscope') return 'icons/logo_qwen.svg';
  if (clean === 'qwenpaw') return 'icons/logo_qwenpaw.png';
  if (clean === 'auggie' || clean === 'augment') return 'icons/logo_auggie.svg';
  if (clean === 'codebuddy') return 'icons/logo_codebuddy.png';
  if (clean === 'goose') return 'icons/logo_goose.svg';
  return '';
}

function hsvToHex(hDeg: number, s: number, v: number): string {
  const c: number = v * s;
  const hh: number = ((hDeg % 360) + 360) % 360 / 60;
  const x: number = c * (1 - Math.abs((hh % 2) - 1));
  const m: number = v - c;
  let r1: number = 0;
  let g1: number = 0;
  let b1: number = 0;
  if (hh < 1) {
    r1 = c; g1 = x; b1 = 0;
  } else if (hh < 2) {
    r1 = x; g1 = c; b1 = 0;
  } else if (hh < 3) {
    r1 = 0; g1 = c; b1 = x;
  } else if (hh < 4) {
    r1 = 0; g1 = x; b1 = c;
  } else if (hh < 5) {
    r1 = x; g1 = 0; b1 = c;
  } else {
    r1 = c; g1 = 0; b1 = x;
  }
  const r: number = Math.min(255, Math.max(0, Math.round((r1 + m) * 255)));
  const g: number = Math.min(255, Math.max(0, Math.round((g1 + m) * 255)));
  const b: number = Math.min(255, Math.max(0, Math.round((b1 + m) * 255)));
  const rh: string = r.toString(16).padStart(2, '0');
  const gh: string = g.toString(16).padStart(2, '0');
  const bh: string = b.toString(16).padStart(2, '0');
  return `#${rh}${gh}${bh}`;
}

export function agentFallbackColorHex(agentId: string): string {
  const key: string = normalizeAgentKey(agentId);
  let hash: number = 5381;
  for (let i = 0; i < key.length; i++) {
    hash = ((hash << 5) + hash + key.charCodeAt(i)) & 0x7fffffff;
  }
  const hue: number = hash % 360;
  return hsvToHex(hue, 0.55, 0.78);
}

export function agentInitialText(agentId: string): string {
  const trimmed: string = agentId.trim();
  if (trimmed.length === 0) return 'A';
  for (let i = 0; i < trimmed.length; i++) {
    const ch: string = trimmed.charAt(i);
    if ((ch >= 'A' && ch <= 'Z') || (ch >= 'a' && ch <= 'z') || (ch >= '0' && ch <= '9') || trimmed.charCodeAt(i) > 127) {
      return ch.toUpperCase();
    }
  }
  return trimmed.charAt(0).toUpperCase();
}

export function rawfileIconForConnector(connectorId: string): string {
  const clean: string = connectorId.trim().toLowerCase().replace(/-/g, '_');
  const known: Array<string> = [
    'airtable', 'amplitude', 'apify', 'aws_knowledge', 'canva',
    'cloudflare_docs', 'context7', 'deepwiki', 'exa', 'fireflies',
    'github', 'gitmcp', 'granola', 'huggingface', 'jina',
    'linear', 'microsoft_learn', 'monday', 'neon', 'notion',
    'posthog', 'sentry', 'tavily', 'todoist', 'vercel',
  ];
  for (let i = 0; i < known.length; i++) {
    if (clean === known[i] || clean.includes(known[i])) {
      return `icons/connector_${known[i]}.png`;
    }
  }
  return '';
}

export function rawfileIconForChannel(kind: string): string {
  const clean: string = kind.trim().toLowerCase();
  if (clean === 'feishu' || clean === 'lark') return 'icons/channel_feishu.svg';
  if (clean === 'weixin' || clean === 'wechat') return 'icons/channel_weixin.svg';
  if (clean === 'telegram') return 'icons/channel_telegram.svg';
  return '';
}

function drawRoundedRectPath(
  ctx: CanvasRenderingContext2D,
  x: number,
  y: number,
  w: number,
  h: number,
  r: number
): void {
  const cr: number = Math.max(0, Math.min(r, Math.min(w, h) / 2));
  ctx.beginPath();
  ctx.moveTo(x + cr, y);
  ctx.lineTo(x + w - cr, y);
  ctx.arcTo(x + w, y, x + w, y + cr, cr);
  ctx.lineTo(x + w, y + h - cr);
  ctx.arcTo(x + w, y + h, x + w - cr, y + h, cr);
  ctx.lineTo(x + cr, y + h);
  ctx.arcTo(x, y + h, x, y + h - cr, cr);
  ctx.lineTo(x, y + cr);
  ctx.arcTo(x, y, x + cr, y, cr);
  ctx.closePath();
}

// --- Signature 3-Beam Hermesh Mark (Components.swift:423-448) ---

@Component
export struct HermeshMarkView {
  @Prop @Watch('redraw') sizeVp: number = 22;
  @Prop @Watch('redraw') mono: boolean = false;
  @Prop @Watch('redraw') monoHex: string = '#8E8E93';
  @Prop @Watch('redraw') isDark: boolean = false;

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;

  redraw(): void {
    if (this.ready) {
      this.drawMark();
    }
  }

  private drawMark(): void {
    const s: number = Math.max(10, this.sizeVp);
    this.ctx.clearRect(0, 0, s, s);
    this.ctx.save();
    this.ctx.translate(s / 2.0, s / 2.0);
    const k: number = s / 104.0;
    this.ctx.scale(k, k);
    this.ctx.lineCap = 'round';
    this.ctx.lineWidth = 12.0;

    for (let i = 0; i < 3; i++) {
      const a: number = (i * Math.PI) / 3.0;
      const dx: number = Math.cos(a);
      const dy: number = Math.sin(a);
      const nx: number = -dy;
      const ny: number = dx;
      const mx: number = nx * 10.0;
      const my: number = ny * 10.0;
      const x0: number = mx - dx * 37.0;
      const y0: number = my - dy * 37.0;
      const x1: number = mx + dx * 37.0;
      const y1: number = my + dy * 37.0;

      if (this.mono) {
        this.ctx.globalCompositeOperation = 'source-over';
        this.ctx.strokeStyle = this.monoHex;
        this.ctx.globalAlpha = i === 1 ? 0.68 : 0.88;
      } else {
        this.ctx.globalCompositeOperation = this.isDark ? 'lighter' : 'multiply';
        const g = this.ctx.createLinearGradient(x0, y0, x1, y1);
        if (this.isDark) {
          g.addColorStop(0, '#22E1C9');
          g.addColorStop(0.5, '#3E7BFF');
          g.addColorStop(1, '#7B61FF');
          this.ctx.globalAlpha = 0.66;
        } else {
          g.addColorStop(0, '#0891B2');
          g.addColorStop(0.5, '#2F6BF0');
          g.addColorStop(1, '#6D3CF0');
          this.ctx.globalAlpha = 0.78;
        }
        this.ctx.strokeStyle = g;
      }
      this.ctx.beginPath();
      this.ctx.moveTo(x0, y0);
      this.ctx.lineTo(x1, y1);
      this.ctx.stroke();
    }

    this.ctx.restore();
  }

  build() {
    Canvas(this.ctx)
      .width(this.sizeVp)
      .height(this.sizeVp)
      .onReady(() => {
        this.ready = true;
        this.drawMark();
      })
  }
}

// --- Animated 3-Beam Hermesh MovingMark (Loading.swift:22-134) ---

@Component
export struct MovingMarkView {
  @Prop @Watch('redraw') sizeVp: number = 22;
  @Prop @Watch('redraw') motion: string = 'pulse'; // 'pulse' | 'seq' | 'wait'
  @Prop @Watch('redraw') isDark: boolean = false;
  @Prop @Watch('redraw') mono: boolean = false;
  @Prop @Watch('redraw') monoHex: string = '#8E8E93';

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;
  private timerId: number = -1;
  private elapsedMs: number = 0;
  private backgroundPaused: boolean = false;
  private storeUnsub: (() => void) | null = null;

  aboutToAppear(): void {
    this.backgroundPaused = AppStore.instance.isBackgrounded;
    if (!this.backgroundPaused) this.startTimer();
    this.storeUnsub = AppStore.instance.subscribe(() => {
      const paused = AppStore.instance.isBackgrounded;
      if (paused === this.backgroundPaused) return;
      this.backgroundPaused = paused;
      if (paused) this.stopTimer();
      else this.startTimer();
    });
  }

  aboutToDisappear(): void {
    this.stopTimer();
    if (this.storeUnsub !== null) {
      this.storeUnsub();
      this.storeUnsub = null;
    }
  }

  private startTimer(): void {
    this.stopTimer();
    if (this.backgroundPaused) return;
    this.timerId = setInterval(() => {
      this.elapsedMs += 45;
      if (this.elapsedMs > 600000) {
        this.elapsedMs = 0;
      }
      if (this.ready) {
        this.drawMoving();
      }
    }, 45);
  }

  private stopTimer(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  redraw(): void {
    if (this.ready) {
      this.drawMoving();
    }
  }

  private ease(x: number): number {
    return x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2;
  }

  private strokeBeam(
    dx: number,
    dy: number,
    nx: number,
    ny: number,
    from: number,
    to: number,
    opacity: number,
    shift: number
  ): void {
    const mx: number = nx * (10.0 + shift);
    const my: number = ny * (10.0 + shift);
    const x0: number = mx - dx * 37.0;
    const y0: number = my - dy * 37.0;
    const x1: number = mx + dx * 37.0;
    const y1: number = my + dy * 37.0;
    const sx: number = x0 + (x1 - x0) * from;
    const sy: number = y0 + (y1 - y0) * from;
    const ex: number = x0 + (x1 - x0) * to;
    const ey: number = y0 + (y1 - y0) * to;
    this.ctx.globalAlpha = opacity;
    if (this.mono) {
      this.ctx.strokeStyle = this.monoHex;
    } else {
      const g = this.ctx.createLinearGradient(sx, sy, ex, ey);
      if (this.isDark) {
        g.addColorStop(0, '#22E1C9');
        g.addColorStop(0.5, '#3E7BFF');
        g.addColorStop(1, '#7B61FF');
      } else {
        g.addColorStop(0, '#0891B2');
        g.addColorStop(0.5, '#2F6BF0');
        g.addColorStop(1, '#6D3CF0');
      }
      this.ctx.strokeStyle = g;
    }
    this.ctx.beginPath();
    this.ctx.moveTo(sx, sy);
    this.ctx.lineTo(ex, ey);
    this.ctx.stroke();
  }

  private drawMoving(): void {
    const s: number = Math.max(10, this.sizeVp);
    this.ctx.clearRect(0, 0, s, s);
    this.ctx.save();
    this.ctx.translate(s / 2.0, s / 2.0);
    const k: number = s / 104.0;
    this.ctx.scale(k, k);
    this.ctx.lineCap = 'round';
    this.ctx.lineWidth = 12.0;
    const base: number = this.mono ? 1.0 : this.isDark ? 0.6 : 0.72;
    const t: number = this.elapsedMs / 1000.0;
    const mode: string = this.motion === 'seq' || this.motion === 'wait' ? this.motion : 'pulse';

    for (let i = 0; i < 3; i++) {
      const a: number = (i * Math.PI) / 3.0;
      const dx: number = Math.cos(a);
      const dy: number = Math.sin(a);
      const nx: number = -dy;
      const ny: number = dx;
      if (mode === 'pulse') {
        // A bright pulse runs along each beam over 1.6 s.
        this.strokeBeam(dx, dy, nx, ny, 0, 1, this.mono ? 0.28 : 0.26, 0);
        const p: number = (t / 1.6) % 1;
        const start: number = -0.28 + 1.3 * this.ease(p);
        const from: number = Math.max(0, start);
        const to: number = Math.min(1, start + 0.26);
        if (to > from) this.strokeBeam(dx, dy, nx, ny, from, to, 1, 0);
      } else if (mode === 'seq') {
        // Beams light up in turn over 1.2 s.
        let p: number = ((t - 0.4 * i) / 1.2) % 1;
        if (p < 0) p += 1;
        const lit: number = p < 0.3 ? p / 0.3 : p < 0.6 ? (0.6 - p) / 0.3 : 0;
        const opacity: number = (0.28 + 0.72 * Math.max(0, lit)) * (this.mono ? 1 : base / 0.72);
        this.strokeBeam(dx, dy, nx, ny, 0, 1, opacity, 0);
      } else {
        // Waiting: the beams hover apart and breathe over 4.8 s.
        let p: number = (t / 2.4) % 2;
        if (p > 1) p = 2 - p;
        const e: number = this.ease(p);
        const opacity: number = base * (0.6 + 0.4 * e);
        this.strokeBeam(dx, dy, nx, ny, 0, 1, opacity, 9 * (1 - 0.65 * e));
      }
    }
    this.ctx.restore();
  }

  build() {
    Canvas(this.ctx)
      .width(this.sizeVp)
      .height(this.sizeVp)
      .onReady(() => {
        this.ready = true;
        this.drawMoving();
      })
  }
}

// --- Her Small Cat (monochrome outline OR full-color shaded lavender plush cat, DrawerView.swift & HerAvatar.swift) ---

@Component
export struct HerSmallCatView {
  @Prop @Watch('redraw') sizeVp: number = 20;
  @Prop @Watch('redraw') strokeHex: string = '#111113';
  @Prop @Watch('redraw') filled: boolean = false;

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;

  redraw(): void {
    if (this.ready) {
      this.drawCat();
    }
  }

  private drawCat(): void {
    const s: number = Math.max(10, this.sizeVp);
    this.ctx.clearRect(0, 0, s, s);
    this.ctx.save();
    this.ctx.lineCap = 'round';
    this.ctx.lineJoin = 'round';

    if (this.filled) {
      // Exact 120-grid small HerCat matching Android HerAvatar.kt:179-189
      const k: number = s / 104.0;
      this.ctx.scale(k, k);
      this.ctx.translate(-8.0, -16.0);

      // Left & right rounded-join triangular ears
      this.ctx.fillStyle = '#CBD3FB';
      this.ctx.strokeStyle = '#CBD3FB';
      this.ctx.lineWidth = 8.0;
      this.ctx.lineCap = 'butt';
      this.ctx.lineJoin = 'round';
      for (let side = 0; side < 2; side++) {
        this.ctx.save();
        if (side === 1) {
          this.ctx.translate(120.0, 0.0);
          this.ctx.scale(-1.0, 1.0);
        }
        this.ctx.beginPath();
        this.ctx.moveTo(30.0, 53.0);
        this.ctx.lineTo(26.0, 25.0);
        this.ctx.lineTo(50.0, 37.0);
        this.ctx.closePath();
        this.ctx.fill();
        this.ctx.stroke();
        this.ctx.restore();
      }

      // Body coat radial gradient (#F1F3FF -> #D7DDFF -> #B3BCF2)
      const coat = this.ctx.createRadialGradient(44.0, 50.0, 0.0, 44.0, 50.0, 72.0);
      coat.addColorStop(0, '#F1F3FF');
      coat.addColorStop(0.55, '#D7DDFF');
      coat.addColorStop(1, '#B3BCF2');
      this.ctx.fillStyle = coat;
      this.ctx.beginPath();
      this.ctx.moveTo(60.0, 30.0);
      this.ctx.bezierCurveTo(84.0, 30.0, 100.0, 48.0, 103.0, 72.0);
      this.ctx.bezierCurveTo(106.0, 96.0, 92.0, 110.0, 60.0, 110.0);
      this.ctx.bezierCurveTo(28.0, 110.0, 14.0, 96.0, 17.0, 72.0);
      this.ctx.bezierCurveTo(20.0, 48.0, 36.0, 30.0, 60.0, 30.0);
      this.ctx.closePath();
      this.ctx.fill();

      // Face patch (#FAFBFF)
      this.ctx.fillStyle = '#FAFBFF';
      this.ctx.beginPath();
      this.ctx.moveTo(46.0, 47.0);
      this.ctx.lineTo(74.0, 47.0);
      this.ctx.bezierCurveTo(86.0, 47.0, 92.0, 55.0, 92.0, 65.5);
      this.ctx.bezierCurveTo(92.0, 80.0, 82.0, 88.0, 60.0, 88.0);
      this.ctx.bezierCurveTo(38.0, 88.0, 28.0, 80.0, 28.0, 65.5);
      this.ctx.bezierCurveTo(28.0, 55.0, 34.0, 47.0, 46.0, 47.0);
      this.ctx.closePath();
      this.ctx.fill();

      // Larger oval dark plum eyes (#3C2F3A)
      this.ctx.fillStyle = '#3C2F3A';
      this.ctx.beginPath();
      this.ctx.ellipse(47.5, 64.0, 5.2, 5.9, 0, 0, Math.PI * 2);
      this.ctx.fill();
      this.ctx.beginPath();
      this.ctx.ellipse(72.5, 64.0, 5.2, 5.9, 0, 0, Math.PI * 2);
      this.ctx.fill();
    } else {
      // Crisp monochrome cat outline matching Android CustomSymbols.kt:23-49 (20-unit grid)
      const k: number = s / 20.0;
      this.ctx.scale(k, k);
      this.ctx.strokeStyle = this.strokeHex;
      this.ctx.fillStyle = this.strokeHex;
      this.ctx.lineWidth = 1.65;

      this.ctx.beginPath();
      this.ctx.moveTo(5.2, 7.2);
      this.ctx.lineTo(4.3, 3.4);
      this.ctx.lineTo(7.9, 5.4);
      this.ctx.quadraticCurveTo(10.0, 4.85, 12.1, 5.4);
      this.ctx.lineTo(15.7, 3.4);
      this.ctx.lineTo(14.8, 7.2);
      this.ctx.quadraticCurveTo(16.35, 9.1, 16.6, 12.0);
      this.ctx.bezierCurveTo(16.6, 15.1, 14.0, 16.8, 10.0, 16.8);
      this.ctx.bezierCurveTo(6.0, 16.8, 3.4, 15.1, 3.4, 12.0);
      this.ctx.quadraticCurveTo(3.65, 9.1, 5.2, 7.2);
      this.ctx.closePath();
      this.ctx.stroke();

      this.ctx.beginPath();
      this.ctx.arc(7.8, 11.3, 1.05, 0, Math.PI * 2);
      this.ctx.arc(12.2, 11.3, 1.05, 0, Math.PI * 2);
      this.ctx.fill();
    }

    this.ctx.restore();
  }

  build() {
    Canvas(this.ctx)
      .width(this.sizeVp)
      .height(this.sizeVp)
      .onReady(() => {
        this.ready = true;
        this.drawCat();
      })
  }
}

// --- Full-Bleed AgentLogoView (Components.swift:71-136) ---

@Component
export struct AgentLogoView {
  @Prop agentId: string = '';
  @Prop sizeVp: number = 24;
  @Prop @Watch('onOrbitStyleChanged') isDark: boolean = false;
  @Prop @Watch('onOrbitStyleChanged') running: boolean = false;
  @Prop elevatedShadow: boolean = false;
  @State private orbitAngle: number = 0;
  private orbitSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private orbitCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.orbitSettings);
  private orbitReady: boolean = false;
  private orbitStarted: boolean = false;

  private radiusVp(): number {
    return Math.max(4, Math.round(this.sizeVp * 0.26));
  }

  private isHer(): boolean {
    return normalizeAgentKey(this.agentId) === 'her';
  }

  private iconPath(): string {
    return rawfileIconForAgent(this.agentId);
  }

  private onOrbitStyleChanged(): void {
    if (!this.running) {
      this.orbitStarted = false;
      return;
    }
    if (this.orbitReady) this.drawOrbitRing();
    this.startOrbit();
  }

  private startOrbit(): void {
    if (!this.running || this.orbitStarted) return;
    this.orbitStarted = true;
    this.orbitAngle = 0;
    this.getUIContext().animateTo(
      { duration: 1650, iterations: -1, curve: Curve.Linear },
      () => {
        this.orbitAngle = 360;
      }
    );
  }

  private drawOrbitRing(): void {
    const canvasSize: number = this.sizeVp + 4;
    const lineWidth: number = 1.35;
    const outset: number = 1.25;
    const center: number = canvasSize / 2;
    const ringSize: number = this.sizeVp + outset * 2;
    const ringRadius: number = Math.max(1, this.radiusVp() + outset);
    const ctx = this.orbitCtx;
    ctx.clearRect(0, 0, canvasSize, canvasSize);
    const x: number = (canvasSize - ringSize) / 2;
    const y: number = (canvasSize - ringSize) / 2;
    // Track ring under the moving light.
    ctx.beginPath();
    ctx.roundRect(x, y, ringSize, ringSize, ringRadius);
    ctx.lineWidth = lineWidth;
    ctx.strokeStyle = this.isDark ? 'rgba(245,245,247,0.07)' : 'rgba(17,17,19,0.05)';
    ctx.stroke();
    // A brand-blue light orbits the logo (AgentLogo running ring).
    const accent: number[] = this.isDark ? [74, 102, 255] : [61, 91, 255];
    const crest: number[] = this.isDark ? [184, 199, 255] : [3, 133, 199];
    const rgba = (rgb: number[], alpha: number): string =>
      `rgba(${rgb[0]},${rgb[1]},${rgb[2]},${alpha})`;
    const grad = ctx.createConicGradient(-Math.PI / 2, center, center);
    grad.addColorStop(0, rgba(accent, 0));
    grad.addColorStop(0.12, rgba(accent, 0.18));
    grad.addColorStop(0.27, rgba(accent, 0.65));
    grad.addColorStop(0.34, rgba(crest, 1));
    grad.addColorStop(0.36, rgba(accent, 1));
    grad.addColorStop(0.38, rgba(accent, 0));
    grad.addColorStop(1, rgba(accent, 0));
    ctx.beginPath();
    ctx.roundRect(x, y, ringSize, ringSize, ringRadius);
    ctx.lineWidth = lineWidth;
    ctx.strokeStyle = grad;
    ctx.stroke();
  }

  @Builder
  renderLogoBody() {
    if (this.isHer()) {
      Stack({ alignContent: Alignment.Center }) {
        HerSmallCatView({
          sizeVp: this.sizeVp,
          filled: true,
        })
      }
      .width(this.sizeVp)
      .height(this.sizeVp)
    } else if (this.iconPath().length > 0) {
      Stack({ alignContent: Alignment.Center }) {
        Image($rawfile(this.iconPath()))
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Contain)
      }
      .width(this.sizeVp)
      .height(this.sizeVp)
      .borderRadius(this.radiusVp())
      .clip(true)
      .shadow(
        this.elevatedShadow
          ? { radius: 8, color: this.isDark ? '#40000000' : '#18000000', offsetX: 0, offsetY: 3 }
          : { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 }
      )
    } else {
      Stack({ alignContent: Alignment.Center }) {
        Text(agentInitialText(this.agentId))
          .fontSize(Math.max(9, Math.round(this.sizeVp * 0.5)))
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .textAlign(TextAlign.Center)
      }
      .width(this.sizeVp)
      .height(this.sizeVp)
      .backgroundColor(agentFallbackColorHex(this.agentId))
      .borderRadius(this.radiusVp())
      .clip(true)
      .border({
        width: 0.5,
        color: this.isDark ? '#26FFFFFF' : '#14000000',
      })
      .shadow(
        this.elevatedShadow
          ? { radius: 8, color: this.isDark ? '#40000000' : '#18000000', offsetX: 0, offsetY: 3 }
          : { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 }
      )
    }
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      this.renderLogoBody()
      if (this.running) {
        Canvas(this.orbitCtx)
          .width(this.sizeVp + 4)
          .height(this.sizeVp + 4)
          .hitTestBehavior(HitTestMode.None)
          .rotate({ angle: this.orbitAngle })
          .onReady(() => {
            this.orbitReady = true;
            this.drawOrbitRing();
            this.startOrbit();
          })
      }
    }
    .width(this.sizeVp)
    .height(this.sizeVp)
    .clip(false)
  }
}

// --- EnvironmentBadgeView: Lit/Unlit MacBook, Mac Studio/mini, Desktop, Linux Rack, Windows (EnvironmentBadge.swift) ---

@Component
export struct EnvironmentBadgeView {
  @Prop @Watch('redraw') platform: string = 'macos';
  @Prop @Watch('redraw') machineName: string = '';
  @Prop @Watch('redraw') online: boolean = true;
  @Prop @Watch('redraw') connectionState: string = '';
  @Prop @Watch('redraw') sizeVp: number = 34;
  @Prop @Watch('redraw') tiled: boolean = true;
  @Prop @Watch('redraw') showDot: boolean = true;
  @Prop @Watch('redraw') isDark: boolean = false;

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;
  private dotTimerId: number = -1;
  private dotPhase: number = 0;
  private backgroundPaused: boolean = false;
  private storeUnsub: (() => void) | null = null;

  aboutToAppear(): void {
    this.backgroundPaused = AppStore.instance.isBackgrounded;
    this.syncDotTimer();
    this.storeUnsub = AppStore.instance.subscribe(() => {
      const paused = AppStore.instance.isBackgrounded;
      if (paused === this.backgroundPaused) return;
      this.backgroundPaused = paused;
      this.syncDotTimer();
    });
  }

  aboutToDisappear(): void {
    this.stopDotTimer();
    if (this.storeUnsub !== null) {
      this.storeUnsub();
      this.storeUnsub = null;
    }
  }

  redraw(): void {
    if (this.ready) {
      this.drawBadge();
      this.syncDotTimer();
    }
  }

  private stopDotTimer(): void {
    if (this.dotTimerId !== -1) {
      clearInterval(this.dotTimerId);
      this.dotTimerId = -1;
    }
  }

  private syncDotTimer(): void {
    const shouldPulse = this.visualState() === 'connecting' && !this.backgroundPaused && this.showDot;
    if (!shouldPulse) {
      this.stopDotTimer();
      if (this.ready) this.drawBadge();
      return;
    }
    if (this.dotTimerId !== -1) return;
    this.dotTimerId = setInterval(() => {
      this.dotPhase = (this.dotPhase + 0.11) % (Math.PI * 2);
      if (this.ready) this.drawBadge();
    }, 40);
  }

  private detectKind(): string {
    const plat: string = this.platform.trim().toLowerCase();
    const name: string = this.machineName.trim().toLowerCase();
    const combined: string = `${plat} ${name}`;
    if (name.includes('windows') || plat === 'windows' || plat === 'win32' || plat === 'win' || plat === 'win64') {
      return 'windows';
    }
    if (
      combined.includes('linux') ||
      combined.includes('ubuntu') ||
      combined.includes('debian') ||
      combined.includes('arch') ||
      combined.includes('nix') ||
      combined.includes('server') ||
      combined.includes('vps') ||
      combined.includes('cloud')
    ) {
      if (combined.includes('ubuntu')) return 'linux_ubuntu';
      if (combined.includes('debian')) return 'linux_debian';
      if (combined.includes('nixos') || combined.includes('nix')) return 'linux_nixos';
      if (combined.includes('archlinux') || combined.includes('arch')) return 'linux_arch';
      return 'linux';
    }
    if (name.includes('studio') || plat === 'macstudio') return 'mac_studio';
    if (name.includes('mini') || plat === 'macmini') return 'mac_mini';
    if (name.includes('mac pro') || name.includes('macpro') || name.includes('mac_pro') || plat === 'macpro') return 'mac_pro';
    if (name.includes('imac') || name.includes('desktop') || plat === 'desktop' || (name.includes('pro') && name.includes('desk'))) return 'desktop';
    return 'macbook';
  }

  private visualState(): string {
    if (this.connectionState.length > 0) return this.connectionState;
    return this.online ? 'online' : 'offline';
  }

  private isLitVisual(): boolean {
    const st: string = this.visualState();
    return st === 'online' || st === 'slow' || st === 'connecting' || st === 'paused';
  }

  private drawBadge(): void {
    const s: number = Math.max(14, this.sizeVp);
    this.ctx.clearRect(0, 0, s, s);
    this.ctx.save();
    const k: number = s / 36.0;
    this.ctx.scale(k, k);
    const lit: boolean = this.isLitVisual();
    const state: string = this.visualState();
    const oldAlpha: number = this.ctx.globalAlpha;
    if (state === 'connecting' || state === 'paused') this.ctx.globalAlpha = 0.9;

    const tileBgCutout: string = this.isDark ? '#17171A' : '#FFFFFF';
    if (this.tiled) {
      drawRoundedRectPath(this.ctx, 1.0, 1.0, 34.0, 34.0, 9.5);
      if (lit) {
        const g = this.ctx.createLinearGradient(18, 1, 18, 35);
        if (this.isDark) {
          g.addColorStop(0, '#282A34');
          g.addColorStop(1, '#1C1D24');
        } else {
          g.addColorStop(0, '#FFFFFF');
          g.addColorStop(1, '#EDF2FA');
        }
        this.ctx.fillStyle = g;
      } else {
        this.ctx.fillStyle = this.isDark ? '#1D1D22' : '#F3F3F7';
      }
      this.ctx.fill();

      this.ctx.strokeStyle = this.isDark ? (lit ? '#3A3D4A' : '#2A2A32') : (lit ? '#D5DCE8' : '#E3E3E9');
      this.ctx.lineWidth = 0.8;
      this.ctx.stroke();
    }

    const fg: string = lit
      ? (this.isDark ? '#E8ECF6' : '#273042')
      : (this.isDark ? '#787882' : '#8E8E96');
    const screenFill: string = lit
      ? (this.isDark ? '#3B5BDB' : '#4C6EF5')
      : 'transparent';

    this.ctx.strokeStyle = fg;
    this.ctx.fillStyle = fg;
    this.ctx.lineWidth = 1.65;
    this.ctx.lineCap = 'round';
    this.ctx.lineJoin = 'round';

    const kind: string = this.detectKind();
    if (kind === 'linux_ubuntu') {
      this.ctx.fillStyle = lit ? '#E95420' : (this.isDark ? '#3D3D44' : '#C9C9D1');
      this.ctx.beginPath();
      this.ctx.arc(18.0, 18.0, 10.8, 0, Math.PI * 2);
      this.ctx.fill();
      this.ctx.strokeStyle = lit ? '#FFFFFF' : (this.isDark ? '#8E8E96' : '#F3F3F7');
      this.ctx.lineWidth = 1.7;
      this.ctx.beginPath();
      this.ctx.arc(18.0, 18.0, 7.0, 0, Math.PI * 2);
      this.ctx.stroke();
      this.ctx.fillStyle = lit ? '#FFFFFF' : (this.isDark ? '#8E8E96' : '#F3F3F7');
      for (let i = 0; i < 3; i++) {
        const a = (i * Math.PI * 2) / 3 - Math.PI / 2;
        this.ctx.beginPath();
        this.ctx.arc(18.0 + Math.cos(a) * 7.0, 18.0 + Math.sin(a) * 7.0, 1.8, 0, Math.PI * 2);
        this.ctx.fill();
      }
    } else if (kind === 'linux_debian') {
      this.ctx.fillStyle = lit ? '#D70A53' : (this.isDark ? '#3D3D44' : '#C9C9D1');
      this.ctx.beginPath();
      this.ctx.arc(18.0, 18.0, 10.8, 0, Math.PI * 2);
      this.ctx.fill();
      this.ctx.strokeStyle = lit ? '#FFFFFF' : (this.isDark ? '#8E8E96' : '#F3F3F7');
      this.ctx.lineWidth = 1.8;
      this.ctx.beginPath();
      this.ctx.arc(18.0, 18.0, 6.4, -Math.PI * 0.85, Math.PI * 0.85);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.arc(18.0, 18.0, 3.2, Math.PI * 0.1, Math.PI * 1.5);
      this.ctx.stroke();
    } else if (kind === 'linux_arch') {
      this.ctx.fillStyle = lit ? '#1793D1' : (this.isDark ? '#3D3D44' : '#C9C9D1');
      this.ctx.beginPath();
      this.ctx.arc(18.0, 18.0, 10.8, 0, Math.PI * 2);
      this.ctx.fill();
      this.ctx.fillStyle = lit ? '#FFFFFF' : (this.isDark ? '#A6A6AE' : '#F3F3F7');
      this.ctx.beginPath();
      this.ctx.moveTo(18.0, 9.6);
      this.ctx.lineTo(26.0, 26.0);
      this.ctx.lineTo(20.8, 23.4);
      this.ctx.lineTo(18.0, 26.8);
      this.ctx.lineTo(15.2, 23.4);
      this.ctx.lineTo(10.0, 26.0);
      this.ctx.closePath();
      this.ctx.fill();
    } else if (kind === 'linux_nixos') {
      this.ctx.fillStyle = lit ? '#5277C3' : (this.isDark ? '#3D3D44' : '#C9C9D1');
      this.ctx.beginPath();
      this.ctx.arc(18.0, 18.0, 10.8, 0, Math.PI * 2);
      this.ctx.fill();
      this.ctx.strokeStyle = lit ? '#FFFFFF' : (this.isDark ? '#A6A6AE' : '#F3F3F7');
      this.ctx.lineWidth = 1.8;
      for (let i = 0; i < 3; i++) {
        const a = (i * Math.PI) / 3 + Math.PI / 6;
        this.ctx.beginPath();
        this.ctx.moveTo(18.0 - Math.cos(a) * 7.0, 18.0 - Math.sin(a) * 7.0);
        this.ctx.lineTo(18.0 + Math.cos(a) * 7.0, 18.0 + Math.sin(a) * 7.0);
        this.ctx.stroke();
      }
    } else if (kind === 'linux') {
      // Stacked dual server chassis with lit/unlit LEDs.
      drawRoundedRectPath(this.ctx, 8.5, 9.5, 19.0, 7.2, 2.2);
      this.ctx.stroke();
      drawRoundedRectPath(this.ctx, 8.5, 19.3, 19.0, 7.2, 2.2);
      this.ctx.stroke();
      this.ctx.fillStyle = lit ? '#22C55E' : fg;
      this.ctx.beginPath();
      this.ctx.arc(12.2, 13.1, 1.1, 0, Math.PI * 2);
      this.ctx.fill();
      this.ctx.fillStyle = lit ? '#22D3EE' : fg;
      this.ctx.beginPath();
      this.ctx.arc(12.2, 22.9, 1.1, 0, Math.PI * 2);
      this.ctx.fill();
      this.ctx.strokeStyle = fg;
      this.ctx.beginPath();
      this.ctx.moveTo(20.5, 13.1);
      this.ctx.lineTo(24.2, 13.1);
      this.ctx.moveTo(20.5, 22.9);
      this.ctx.lineTo(24.2, 22.9);
      this.ctx.stroke();
    } else if (kind === 'windows') {
      // Monitor with 4-pane window grid.
      drawRoundedRectPath(this.ctx, 8.5, 9.0, 19.0, 13.5, 2.2);
      this.ctx.stroke();
      this.ctx.lineWidth = 1.2;
      this.ctx.beginPath();
      this.ctx.moveTo(18.0, 11.8);
      this.ctx.lineTo(18.0, 19.7);
      this.ctx.moveTo(12.5, 15.75);
      this.ctx.lineTo(23.5, 15.75);
      this.ctx.stroke();
      this.ctx.lineWidth = 1.65;
      this.ctx.beginPath();
      this.ctx.moveTo(18.0, 22.5);
      this.ctx.lineTo(18.0, 26.2);
      this.ctx.moveTo(13.5, 26.2);
      this.ctx.lineTo(22.5, 26.2);
      this.ctx.stroke();
    } else if (kind === 'mac_studio') {
      // Sleek aluminum Mac Studio chassis + front slot & status LED.
      drawRoundedRectPath(this.ctx, 7.4, 12.2, 21.2, 11.2, 3.2);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.moveTo(11.0, 17.8);
      this.ctx.lineTo(16.2, 17.8);
      this.ctx.stroke();
      this.ctx.fillStyle = lit ? '#22C55E' : fg;
      this.ctx.beginPath();
      this.ctx.arc(23.8, 17.8, 1.15, 0, Math.PI * 2);
      this.ctx.fill();
    } else if (kind === 'mac_mini') {
      // Compact square Mac mini with top light and front LED.
      drawRoundedRectPath(this.ctx, 8.6, 12.8, 18.8, 10.4, 2.4);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.arc(18.0, 16.4, 1.6, 0, Math.PI * 2);
      this.ctx.stroke();
      this.ctx.fillStyle = lit ? '#22C55E' : fg;
      this.ctx.beginPath();
      this.ctx.arc(24.2, 19.6, 0.95, 0, Math.PI * 2);
      this.ctx.fill();
    } else if (kind === 'mac_pro') {
      // Mac Pro tower with cheese-grater grid and top LED.
      drawRoundedRectPath(this.ctx, 10.4, 7.2, 15.2, 21.6, 3.0);
      this.ctx.stroke();
      this.ctx.lineWidth = 1.05;
      for (let r = 0; r < 3; r++) {
        for (let c = 0; c < 2; c++) {
          this.ctx.beginPath();
          this.ctx.arc(15.2 + c * 5.6, 14.0 + r * 4.2, 1.35, 0, Math.PI * 2);
          this.ctx.stroke();
        }
      }
      this.ctx.fillStyle = lit ? '#22C55E' : fg;
      this.ctx.beginPath();
      this.ctx.arc(18.0, 10.0, 1.0, 0, Math.PI * 2);
      this.ctx.fill();
    } else if (kind === 'desktop') {
      // iMac / desktop display with lit screen and stand.
      this.ctx.save();
      this.ctx.fillStyle = lit ? screenFill : 'transparent';
      drawRoundedRectPath(this.ctx, 9.2, 8.2, 17.6, 12.0, 2.2);
      this.ctx.fill();
      this.ctx.restore();
      drawRoundedRectPath(this.ctx, 8.6, 7.6, 18.8, 13.2, 2.4);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.moveTo(18.0, 20.8);
      this.ctx.lineTo(18.0, 24.6);
      this.ctx.moveTo(13.4, 24.8);
      this.ctx.lineTo(22.6, 24.8);
      this.ctx.stroke();
    } else {
      // Default MacBook silhouette with lit screen.
      if (lit && this.tiled) {
        this.ctx.save();
        this.ctx.globalAlpha = this.isDark ? 0.25 : 0.14;
        this.ctx.fillStyle = screenFill;
        drawRoundedRectPath(this.ctx, 9.8, 10.3, 16.4, 11.2, 1.6);
        this.ctx.fill();
        this.ctx.restore();
      }
      drawRoundedRectPath(this.ctx, 9.2, 9.8, 17.6, 12.2, 2.0);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.moveTo(6.4, 24.4);
      this.ctx.lineTo(29.6, 24.4);
      this.ctx.stroke();
    }
    this.ctx.globalAlpha = oldAlpha;

    if (this.showDot) {
      const cx: number = this.tiled ? 30.2 : 29.5;
      const cy: number = this.tiled ? 30.2 : 29.5;
      // Cutout halo
      this.ctx.fillStyle = tileBgCutout;
      this.ctx.beginPath();
      this.ctx.arc(cx, cy, 5.2, 0, Math.PI * 2);
      this.ctx.fill();

      if (state === 'online') {
        this.ctx.fillStyle = '#22C55E';
        this.ctx.beginPath();
        this.ctx.arc(cx, cy, 3.6, 0, Math.PI * 2);
        this.ctx.fill();
      } else if (state === 'slow' || state === 'paused') {
        this.ctx.fillStyle = '#F59E0B';
        this.ctx.beginPath();
        this.ctx.arc(cx, cy, 3.6, 0, Math.PI * 2);
        this.ctx.fill();
      } else if (state === 'connecting') {
        // Pulsing connecting dot (halo grows and fades; core breathes), paused with the app.
        const pulse: number = this.backgroundPaused ? 0.5 : (0.5 + 0.5 * Math.sin(this.dotPhase));
        const haloR: number = 3.6 * (1.0 + 0.715 * pulse);
        this.ctx.save();
        this.ctx.globalAlpha = 0.34 * (1.0 - pulse);
        this.ctx.fillStyle = '#F59E0B';
        this.ctx.beginPath();
        this.ctx.arc(cx, cy, haloR, 0, Math.PI * 2);
        this.ctx.fill();
        this.ctx.globalAlpha = 0.48 + 0.52 * pulse;
        this.ctx.beginPath();
        this.ctx.arc(cx, cy, 3.6, 0, Math.PI * 2);
        this.ctx.fill();
        this.ctx.restore();
      } else if (state === 'unreachable') {
        this.ctx.fillStyle = '#DC2626';
        this.ctx.beginPath();
        this.ctx.arc(cx, cy, 3.6, 0, Math.PI * 2);
        this.ctx.fill();
      } else {
        this.ctx.strokeStyle = this.isDark ? '#6E6E77' : '#9A9AA2';
        this.ctx.lineWidth = 1.6;
        this.ctx.beginPath();
        this.ctx.arc(cx, cy, 3.0, 0, Math.PI * 2);
        this.ctx.stroke();
      }
    }

    this.ctx.restore();
  }

  build() {
    Canvas(this.ctx)
      .width(this.sizeVp)
      .height(this.sizeVp)
      .onReady(() => {
        this.ready = true;
        this.drawBadge();
        this.syncDotTimer();
      })
  }
}

// --- TrustedShieldGlyphView (checkmark.shield.fill) ---

@Component
export struct TrustedShieldGlyphView {
  @Prop sizeVp: number = 18;
  @Prop color: string = '#16794B';
  @Prop checkColor: string = '#FFFFFF';

  build() {
    SymbolGlyph($r('sys.symbol.checkmark_shield_fill'))
      .fontSize(this.sizeVp)
      .renderingStrategy(SymbolRenderingStrategy.MULTIPLE_COLOR)
      .fontColor([this.color, this.checkColor])
  }
}

// --- FolderBadgeIconView (FolderBrowser.swift:225-244) ---

@Component
export struct FolderBadgeIconView {
  @Prop @Watch('redraw') sizeVp: number = 22;
  @Prop @Watch('redraw') color: string = '#3D5BFF';
  @Prop @Watch('redraw') badge: string = ''; // '' | 'git' | 'lock'
  @Prop @Watch('redraw') cutoutHex: string = '#FFFFFF';

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;

  redraw(): void {
    if (this.ready) {
      this.drawFolder();
    }
  }

  private drawFolder(): void {
    const s: number = Math.max(12, this.sizeVp);
    this.ctx.clearRect(0, 0, s, s);
    this.ctx.save();
    const k: number = s / 24.0;
    this.ctx.scale(k, k);

    this.ctx.fillStyle = this.color;
    this.ctx.beginPath();
    this.ctx.moveTo(3.0, 6.5);
    this.ctx.quadraticCurveTo(3.0, 4.5, 5.0, 4.5);
    this.ctx.lineTo(9.4, 4.5);
    this.ctx.lineTo(11.4, 6.8);
    this.ctx.lineTo(19.0, 6.8);
    this.ctx.quadraticCurveTo(21.0, 6.8, 21.0, 8.8);
    this.ctx.lineTo(21.0, 17.5);
    this.ctx.quadraticCurveTo(21.0, 19.5, 19.0, 19.5);
    this.ctx.lineTo(5.0, 19.5);
    this.ctx.quadraticCurveTo(3.0, 19.5, 3.0, 17.5);
    this.ctx.closePath();
    this.ctx.fill();

    if (this.badge.length > 0) {
      this.ctx.fillStyle = this.cutoutHex;
      this.ctx.beginPath();
      this.ctx.arc(18.2, 17.2, 5.2, 0, Math.PI * 2);
      this.ctx.fill();

      this.ctx.strokeStyle = this.color;
      this.ctx.fillStyle = this.color;
      this.ctx.lineWidth = 1.5;
      this.ctx.lineCap = 'round';
      if (this.badge === 'lock') {
        drawRoundedRectPath(this.ctx, 15.8, 17.0, 4.8, 3.6, 0.9);
        this.ctx.fill();
        this.ctx.beginPath();
        this.ctx.arc(18.2, 17.0, 1.5, Math.PI, 0);
        this.ctx.stroke();
      } else {
        // git branch mini glyph
        this.ctx.beginPath();
        this.ctx.moveTo(16.6, 14.8);
        this.ctx.lineTo(16.6, 19.6);
        this.ctx.moveTo(19.8, 15.6);
        this.ctx.quadraticCurveTo(19.8, 17.5, 16.6, 17.8);
        this.ctx.stroke();
        this.ctx.beginPath();
        this.ctx.arc(16.6, 14.8, 1.0, 0, Math.PI * 2);
        this.ctx.arc(19.8, 15.6, 1.0, 0, Math.PI * 2);
        this.ctx.arc(16.6, 19.6, 1.0, 0, Math.PI * 2);
        this.ctx.fill();
      }
    }

    this.ctx.restore();
  }

  build() {
    if (this.badge.length === 0) {
      SymbolGlyph($r('sys.symbol.folder_fill'))
        .fontSize(this.sizeVp)
        .fontColor([this.color])
    } else {
      Canvas(this.ctx)
        .width(this.sizeVp)
        .height(this.sizeVp)
        .onReady(() => {
          this.ready = true;
          this.drawFolder();
        })
    }
  }
}

// --- SharedGitDeliveryGlyphView (Octicon Git PR / Merged / Pushed / Unpushed / Branch) ---

@Component
export struct SharedGitDeliveryGlyphView {
  @Prop @Watch('redraw') state: string = 'branch'; // 'merged' | 'pr_open' | 'pushed' | 'unpushed' | 'dirty' | 'branch'
  @Prop @Watch('redraw') sizeVp: number = 15;
  @Prop @Watch('redraw') color: string = '';
  @Prop @Watch('redraw') isDark: boolean = false;

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;

  redraw(): void {
    if (this.ready) {
      this.drawGit();
    }
  }

  private resolvedColor(): string {
    if (this.color.length > 0) return this.color;
    const p: HermeshPalette = this.isDark ? DARK_PALETTE : LIGHT_PALETTE;
    if (this.state === 'merged') return p.gitMerged;
    if (this.state === 'pr_open' || this.state === 'open' || this.state === 'pushed') return p.gitAdd;
    if (this.state === 'unpushed' || this.state === 'dirty' || this.state === 'ahead') return p.gitDirty;
    if (this.state === 'closed') return p.gitDel;
    return p.inkSecondary;
  }

  private drawGit(): void {
    const s: number = Math.max(11, this.sizeVp);
    this.ctx.clearRect(0, 0, s, s);
    this.ctx.save();
    const k: number = s / 16.0;
    this.ctx.scale(k, k);

    const col: string = this.resolvedColor();
    this.ctx.strokeStyle = col;
    this.ctx.fillStyle = col;
    this.ctx.lineWidth = 1.45;
    this.ctx.lineCap = 'round';
    this.ctx.lineJoin = 'round';

    if (this.state === 'merged') {
      this.ctx.beginPath();
      this.ctx.arc(4.2, 3.6, 1.7, 0, Math.PI * 2);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.arc(4.2, 12.4, 1.7, 0, Math.PI * 2);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.arc(11.8, 8.8, 1.7, 0, Math.PI * 2);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.moveTo(4.2, 5.3);
      this.ctx.lineTo(4.2, 10.7);
      this.ctx.moveTo(4.2, 5.3);
      this.ctx.quadraticCurveTo(4.5, 8.8, 10.1, 8.8);
      this.ctx.stroke();
    } else if (this.state === 'pr_open' || this.state === 'open') {
      this.ctx.beginPath();
      this.ctx.arc(4.2, 3.6, 1.7, 0, Math.PI * 2);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.arc(4.2, 12.4, 1.7, 0, Math.PI * 2);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.arc(11.8, 12.4, 1.7, 0, Math.PI * 2);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.moveTo(4.2, 5.3);
      this.ctx.lineTo(4.2, 10.7);
      this.ctx.moveTo(11.8, 10.7);
      this.ctx.lineTo(11.8, 5.6);
      this.ctx.quadraticCurveTo(11.8, 3.6, 9.8, 3.6);
      this.ctx.lineTo(7.8, 3.6);
      this.ctx.moveTo(9.3, 2.1);
      this.ctx.lineTo(7.6, 3.6);
      this.ctx.lineTo(9.3, 5.1);
      this.ctx.stroke();
    } else if (this.state === 'unpushed' || this.state === 'ahead' || this.state === 'dirty') {
      // Git commit node with upward push arrow
      this.ctx.beginPath();
      this.ctx.arc(8.0, 10.6, 2.2, 0, Math.PI * 2);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.moveTo(8.0, 8.4);
      this.ctx.lineTo(8.0, 2.6);
      this.ctx.moveTo(5.4, 5.1);
      this.ctx.lineTo(8.0, 2.5);
      this.ctx.lineTo(10.6, 5.1);
      this.ctx.stroke();
    } else {
      // Standard git branch Octicon
      this.ctx.beginPath();
      this.ctx.arc(4.5, 3.5, 1.7, 0, Math.PI * 2);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.arc(4.5, 12.5, 1.7, 0, Math.PI * 2);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.arc(11.5, 5.2, 1.7, 0, Math.PI * 2);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.moveTo(4.5, 5.2);
      this.ctx.lineTo(4.5, 10.8);
      this.ctx.moveTo(11.5, 6.9);
      this.ctx.quadraticCurveTo(11.5, 9.4, 4.5, 9.6);
      this.ctx.stroke();
    }

    this.ctx.restore();
  }

  build() {
    Canvas(this.ctx)
      .width(this.sizeVp)
      .height(this.sizeVp)
      .onReady(() => {
        this.ready = true;
        this.drawGit();
      })
  }
}

// --- SessionFileIconView: Extension-Aware 20x20 Vector File & Folder Icons (SessionFiles.swift:1020-1242) ---

@Component
export struct SessionFileIconView {
  @Prop @Watch('redraw') name: string = '';
  @Prop @Watch('redraw') isDir: boolean = false;
  @Prop @Watch('redraw') sizeVp: number = 18;
  @Prop @Watch('redraw') isDark: boolean = false;

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;

  redraw(): void {
    if (this.ready) {
      this.drawFileIcon();
    }
  }

  private lowerName(): string {
    const clean: string = this.name.trim().toLowerCase();
    const slashIdx: number = clean.lastIndexOf('/');
    return slashIdx >= 0 ? clean.slice(slashIdx + 1) : clean;
  }

  private ext(): string {
    const base: string = this.lowerName();
    const dotIdx: number = base.lastIndexOf('.');
    return dotIdx >= 0 ? base.slice(dotIdx + 1) : '';
  }

  private drawFileIcon(): void {
    const s: number = Math.max(12, this.sizeVp);
    this.ctx.clearRect(0, 0, s, s);
    this.ctx.save();
    const k: number = s / 20.0;
    this.ctx.scale(k, k);
    this.ctx.lineCap = 'round';
    this.ctx.lineJoin = 'round';

    const base: string = this.lowerName();
    const e: string = this.ext();

    if (this.isDir) {
      const isTestDir: boolean = base === 'test' || base === 'tests' || base === '__tests__' || base === 'spec';
      const col: string = isTestDir
        ? (this.isDark ? '#56C8D8' : '#0F8A9E')
        : (this.isDark ? '#6EA8FE' : '#356EE0');
      this.ctx.fillStyle = col;
      this.ctx.strokeStyle = col;
      this.ctx.lineWidth = 1.5;

      this.ctx.globalAlpha = this.isDark ? 0.22 : 0.14;
      this.ctx.beginPath();
      this.ctx.moveTo(2.4, 5.5);
      this.ctx.quadraticCurveTo(2.4, 4.0, 3.9, 4.0);
      this.ctx.lineTo(7.8, 4.0);
      this.ctx.lineTo(9.4, 5.8);
      this.ctx.lineTo(16.1, 5.8);
      this.ctx.quadraticCurveTo(17.6, 5.8, 17.6, 7.3);
      this.ctx.lineTo(17.6, 14.7);
      this.ctx.quadraticCurveTo(17.6, 16.2, 16.1, 16.2);
      this.ctx.lineTo(3.9, 16.2);
      this.ctx.quadraticCurveTo(2.4, 16.2, 2.4, 14.7);
      this.ctx.closePath();
      this.ctx.fill();

      this.ctx.globalAlpha = 1.0;
      this.ctx.stroke();
      this.ctx.restore();
      return;
    }

    const isImg: boolean = e === 'png' || e === 'jpg' || e === 'jpeg' || e === 'webp' || e === 'gif' || e === 'svg' || e === 'heic';
    const isCode: boolean = e === 'ts' || e === 'tsx' || e === 'ets' || e === 'js' || e === 'jsx' || e === 'mjs' || e === 'swift' || e === 'kt' || e === 'py' || e === 'go' || e === 'rs' || e === 'c' || e === 'cpp' || e === 'h' || e === 'java' || e === 'html' || e === 'css';
    const isConfig: boolean = e === 'json' || e === 'json5' || e === 'yaml' || e === 'yml' || e === 'toml' || e === 'xml';
    const isMd: boolean = e === 'md' || e === 'mdx';
    const isShell: boolean = e === 'sh' || e === 'zsh' || e === 'bash' || base === 'makefile' || base === 'dockerfile';
    const isPdf: boolean = e === 'pdf';
    const isOffice: boolean = e === 'docx' || e === 'doc' || e === 'pptx' || e === 'xlsx' || e === 'xls' || e === 'csv';

    let col: string = this.isDark ? '#98989F' : '#636366';
    if (isImg) col = this.isDark ? '#5EEAD4' : '#0D9488';
    else if (isCode) col = (e === 'swift' || e === 'rs' || e === 'html') ? (this.isDark ? '#FB923C' : '#D95D16') : (this.isDark ? '#78B8FF' : '#2E69C4');
    else if (isConfig) col = this.isDark ? '#C084FC' : '#7E3AF2';
    else if (isMd) col = this.isDark ? '#78B8FF' : '#2E69C4';
    else if (isShell) col = this.isDark ? '#4ADE80' : '#16794B';
    else if (isPdf) col = this.isDark ? '#F87171' : '#CF333D';
    else if (isOffice) col = e === 'xlsx' || e === 'xls' || e === 'csv' ? (this.isDark ? '#4ADE80' : '#16794B') : (this.isDark ? '#78B8FF' : '#2E69C4');

    this.ctx.strokeStyle = col;
    this.ctx.fillStyle = col;
    this.ctx.lineWidth = 1.45;

    if (isImg) {
      drawRoundedRectPath(this.ctx, 2.8, 3.2, 14.4, 13.6, 2.6);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.arc(7.0, 7.4, 1.3, 0, Math.PI * 2);
      this.ctx.fill();
      this.ctx.beginPath();
      this.ctx.moveTo(3.6, 14.6);
      this.ctx.lineTo(8.3, 10.2);
      this.ctx.lineTo(11.4, 13.0);
      this.ctx.lineTo(13.8, 10.8);
      this.ctx.lineTo(16.5, 14.6);
      this.ctx.stroke();
    } else if (isCode) {
      // Crisp < / > code brackets
      this.ctx.lineWidth = 1.6;
      this.ctx.beginPath();
      this.ctx.moveTo(6.6, 6.5);
      this.ctx.lineTo(3.2, 10.0);
      this.ctx.lineTo(6.6, 13.5);
      this.ctx.moveTo(13.4, 6.5);
      this.ctx.lineTo(16.8, 10.0);
      this.ctx.lineTo(13.4, 13.5);
      this.ctx.moveTo(11.2, 5.2);
      this.ctx.lineTo(8.8, 14.8);
      this.ctx.stroke();
    } else if (isConfig) {
      // Curly braces { }
      this.ctx.lineWidth = 1.55;
      this.ctx.beginPath();
      this.ctx.moveTo(7.4, 4.5);
      this.ctx.quadraticCurveTo(5.4, 4.5, 5.4, 6.5);
      this.ctx.lineTo(5.4, 8.6);
      this.ctx.quadraticCurveTo(5.4, 10.0, 3.8, 10.0);
      this.ctx.quadraticCurveTo(5.4, 10.0, 5.4, 11.4);
      this.ctx.lineTo(5.4, 13.5);
      this.ctx.quadraticCurveTo(5.4, 15.5, 7.4, 15.5);

      this.ctx.moveTo(12.6, 4.5);
      this.ctx.quadraticCurveTo(14.6, 4.5, 14.6, 6.5);
      this.ctx.lineTo(14.6, 8.6);
      this.ctx.quadraticCurveTo(14.6, 10.0, 16.2, 10.0);
      this.ctx.quadraticCurveTo(14.6, 10.0, 14.6, 11.4);
      this.ctx.lineTo(14.6, 13.5);
      this.ctx.quadraticCurveTo(14.6, 15.5, 12.6, 15.5);
      this.ctx.stroke();
    } else if (isShell) {
      drawRoundedRectPath(this.ctx, 2.6, 3.6, 14.8, 12.8, 2.5);
      this.ctx.stroke();
      this.ctx.beginPath();
      this.ctx.moveTo(5.8, 7.6);
      this.ctx.lineTo(8.4, 10.0);
      this.ctx.lineTo(5.8, 12.4);
      this.ctx.moveTo(10.2, 12.4);
      this.ctx.lineTo(13.8, 12.4);
      this.ctx.stroke();
    } else {
      // Dog-eared document outline
      this.ctx.beginPath();
      this.ctx.moveTo(4.2, 2.6);
      this.ctx.lineTo(11.8, 2.6);
      this.ctx.lineTo(15.8, 6.6);
      this.ctx.lineTo(15.8, 16.2);
      this.ctx.quadraticCurveTo(15.8, 17.4, 14.6, 17.4);
      this.ctx.lineTo(5.4, 17.4);
      this.ctx.quadraticCurveTo(4.2, 17.4, 4.2, 16.2);
      this.ctx.closePath();
      this.ctx.stroke();

      this.ctx.beginPath();
      this.ctx.moveTo(11.6, 2.8);
      this.ctx.lineTo(11.6, 6.8);
      this.ctx.lineTo(15.6, 6.8);
      this.ctx.stroke();

      if (isMd) {
        this.ctx.lineWidth = 1.25;
        this.ctx.beginPath();
        this.ctx.moveTo(6.8, 13.6);
        this.ctx.lineTo(6.8, 9.8);
        this.ctx.lineTo(8.6, 11.8);
        this.ctx.lineTo(10.4, 9.8);
        this.ctx.lineTo(10.4, 13.6);
        this.ctx.moveTo(13.0, 9.8);
        this.ctx.lineTo(13.0, 13.6);
        this.ctx.stroke();
      } else {
        this.ctx.lineWidth = 1.25;
        this.ctx.beginPath();
        this.ctx.moveTo(7.0, 10.2);
        this.ctx.lineTo(13.0, 10.2);
        this.ctx.moveTo(7.0, 13.2);
        this.ctx.lineTo(11.4, 13.2);
        this.ctx.stroke();
      }
    }

    this.ctx.restore();
  }

  build() {
    Canvas(this.ctx)
      .width(this.sizeVp)
      .height(this.sizeVp)
      .onReady(() => {
        this.ready = true;
        this.drawFileIcon();
      })
  }
}

@Component
export struct RunningTitleView {
  @Prop title: string;
  @Prop titleSize: number;
  @Prop ink: string;
  @Prop accent: string;
  @State shineX: string = '-100%';

  build() {
    Stack({ alignContent: Alignment.Start }) {
      Text(this.title).fontSize(this.titleSize).fontColor(this.ink).maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Row().width('100%').height(24)
        .linearGradient({ direction: GradientDirection.Right, colors: [[Color.Transparent, 0], [this.accent, 0.5], [Color.Transparent, 1]] })
        .translate({ x: this.shineX })
        .blendMode(BlendMode.SRC_ATOP)
        .onAppear(() => {
          this.getUIContext().animateTo({ duration: 1800, iterations: -1, curve: Curve.Linear }, () => {
            this.shineX = '100%';
          });
        })
    }.clip(true).blendMode(BlendMode.SRC_OVER, BlendApplyType.OFFSCREEN)
  }
}

// --- RunningWaveDotsView: Continuous 1.2s 120-degree Sine-Wave 3-Dot Indicator ---

// --- ActivityBarView: declarative sweeping activity bar (Overview running tile, 1.7s loop) ---

@Component
export struct ActivityBarView {
  @Prop @Watch('onPausedChanged') paused: boolean = false;
  @Prop trackColor: string = '#F4F4F7';
  @Prop fillColor: string = '#5F6B85';
  @State runX: string = '50%';
  private started: boolean = false;
  private startTimer: number = -1;

  aboutToAppear(): void {
    this.onPausedChanged();
  }

  aboutToDisappear(): void {
    if (this.startTimer >= 0) {
      clearTimeout(this.startTimer);
      this.startTimer = -1;
    }
    this.started = false;
  }

  private onPausedChanged(): void {
    if (this.paused) {
      this.started = false;
      if (this.startTimer >= 0) {
        clearTimeout(this.startTimer);
        this.startTimer = -1;
      }
      this.runX = '50%';
      return;
    }
    this.startLoop();
  }

  private startLoop(): void {
    if (this.started) return;
    this.started = true;
    if (this.startTimer >= 0) clearTimeout(this.startTimer);
    this.runX = '-38%';
    this.startTimer = setTimeout(() => {
      this.startTimer = -1;
      if (this.paused) {
        this.started = false;
        return;
      }
      this.getUIContext().animateTo(
        { duration: 1700, iterations: -1, curve: Curve.EaseInOut },
        () => {
          this.runX = '100%';
        }
      );
    }, 16);
  }

  build() {
    Row() {
      Row()
        .width('38%')
        .height(3)
        .borderRadius(1.5)
        .backgroundColor(this.fillColor)
        .margin({ left: this.runX })
    }
    .width('100%')
    .height(3)
    .borderRadius(1.5)
    .backgroundColor(this.trackColor)
    .clip(true)
  }
}

@Component
export struct RunningWaveDotsView {
  @Prop @Watch('redraw') widthVp: number = 18;
  @Prop @Watch('redraw') heightVp: number = 12;
  @Prop @Watch('redraw') dotSizeVp: number = 3.8;
  @Prop @Watch('redraw') color: string = '#FF9500';

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;
  private timerId: number = -1;
  private phase: number = 0;
  private backgroundPaused: boolean = false;
  private storeUnsub: (() => void) | null = null;

  aboutToAppear(): void {
    this.backgroundPaused = AppStore.instance.isBackgrounded;
    if (!this.backgroundPaused) this.startTimer();
    this.storeUnsub = AppStore.instance.subscribe(() => {
      const paused = AppStore.instance.isBackgrounded;
      if (paused === this.backgroundPaused) return;
      this.backgroundPaused = paused;
      if (paused) this.stopTimer();
      else this.startTimer();
    });
  }

  aboutToDisappear(): void {
    this.stopTimer();
    if (this.storeUnsub !== null) {
      this.storeUnsub();
      this.storeUnsub = null;
    }
  }

  private startTimer(): void {
    this.stopTimer();
    if (this.backgroundPaused) return;
    this.timerId = setInterval(() => {
      this.phase += 0.24;
      if (this.phase > Math.PI * 200) {
        this.phase = 0;
      }
      if (this.ready) {
        this.drawDots();
      }
    }, 45);
  }

  private stopTimer(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  redraw(): void {
    if (this.ready) {
      this.drawDots();
    }
  }

  private drawDots(): void {
    const w: number = Math.max(12, this.widthVp);
    const h: number = Math.max(8, this.heightVp);
    const r: number = Math.max(1.4, this.dotSizeVp / 2.0);
    this.ctx.clearRect(0, 0, w, h);
    this.ctx.save();
    this.ctx.fillStyle = this.color;

    const gap: number = (w - r * 2) / 2.0;
    const cyBase: number = h / 2.0;
    const amp: number = Math.min(2.4, (h - r * 2) * 0.45);
    for (let i = 0; i < 3; i++) {
      const ang: number = this.phase - (i * Math.PI * 2.0) / 3.0;
      const dy: number = Math.sin(ang) * amp;
      const alpha: number = 0.45 + 0.55 * (0.5 + 0.5 * Math.sin(ang));
      this.ctx.globalAlpha = alpha;
      this.ctx.beginPath();
      this.ctx.arc(r + i * gap, cyBase + dy, r, 0, Math.PI * 2);
      this.ctx.fill();
    }
    this.ctx.restore();
  }

  build() {
    Canvas(this.ctx)
      .width(this.widthVp)
      .height(this.heightVp)
      .onReady(() => {
        this.ready = true;
        this.drawDots();
      })
  }
}

// Maps Hermesh symbol names to native HarmonyOS `sys.symbol.*` resources (verified against OHOS SDK sysResource.js).
function resolveSystemSymbol(rawName: string): Resource | null {
  const n: string = rawName.trim().toLowerCase();
  switch (n) {
    case 'arrow.clockwise':
    case 'refresh':
      return $r('sys.symbol.arrow_clockwise');
    case 'arrow.counterclockwise':
      return $r('sys.symbol.arrow_counterclockwise');
    case 'arrow.uturn.backward':
    case 'undo':
      return $r('sys.symbol.undo');
    case 'arrow.left.arrow.right':
      return $r('sys.symbol.arrow_left_arrow_right');
    case 'arrow.up':
      return $r('sys.symbol.arrow_up');
    case 'arrow.down':
      return $r('sys.symbol.arrow_down');
    case 'arrow.left':
      return $r('sys.symbol.arrow_left');
    case 'arrow.right':
      return $r('sys.symbol.arrow_right');
    case 'arrow.up.right':
      return $r('sys.symbol.arrow_up_right');
    case 'arrow.up.right.square':
      return $r('sys.symbol.arrow_right_up_and_square');
    case 'arrow.down.right.and.arrow.up.left':
    case 'collapse.diagonal':
      return $r('sys.symbol.arrow_down_right_and_arrow_up_left');
    case 'arrow.up.left.and.arrow.down.right':
    case 'expand.diagonal':
      return $r('sys.symbol.arrow_up_left_and_arrow_down_right');
    case 'arrowshape.turn.up.left':
    case 'reply':
      return $r('sys.symbol.arrowshape_turn_up_left');
    case 'chevron.left':
      return $r('sys.symbol.chevron_left');
    case 'chevron.right':
      return $r('sys.symbol.chevron_right');
    case 'chevron.up':
      return $r('sys.symbol.chevron_up');
    case 'chevron.down':
      return $r('sys.symbol.chevron_down');
    case 'sidebar.left':
    case 'sidebar.right':
      return $r('sys.symbol.open_sidebar');
    case 'sidebar.menu':
    case 'menu':
      return $r('sys.symbol.line_3_horizontal');
    case 'ellipsis':
    case 'more':
      return $r('sys.symbol.more');
    case 'magnifyingglass':
    case 'search':
      return $r('sys.symbol.magnifyingglass');
    case 'xmark':
    case 'close':
      return $r('sys.symbol.xmark');
    case 'xmark.circle.fill':
      return $r('sys.symbol.xmark_circle_fill');
    case 'plus':
      return $r('sys.symbol.plus');
    case 'minus':
      return $r('sys.symbol.minus');
    case 'checkmark':
      return $r('sys.symbol.checkmark');
    case 'checkmark.circle':
      return $r('sys.symbol.checkmark_circle');
    case 'checkmark.circle.fill':
      return $r('sys.symbol.checkmark_circle_fill');
    case 'checkmark.shield':
      return $r('sys.symbol.checkmark_shield');
    case 'checkmark.square':
      return $r('sys.symbol.checkmark_square');
    case 'shield':
      return $r('sys.symbol.security_shield');
    case 'shield.check.fill':
      return $r('sys.symbol.checkmark_shield_fill');
    case 'trash':
      return $r('sys.symbol.trash');
    case 'archivebox':
      return $r('sys.symbol.archivebox');
    case 'pencil':
      return $r('sys.symbol.pencil_line');
    case 'compose':
    case 'square.and.pencil':
      return $r('sys.symbol.square_and_pencil');
    case 'doc.on.doc':
    case 'copy':
      return $r('sys.symbol.rectangle_on_rectangle');
    case 'doc':
      return $r('sys.symbol.doc');
    case 'doc.text':
      return $r('sys.symbol.doc_text');
    case 'folder':
      return $r('sys.symbol.folder');
    case 'folder.fill':
      return $r('sys.symbol.folder_fill');
    case 'gear':
    case 'gearshape':
    case 'settings':
      return $r('sys.symbol.gearshape');
    case 'bell':
      return $r('sys.symbol.bell');
    case 'bell.slash':
      return $r('sys.symbol.bell_slash');
    case 'pin':
      return $r('sys.symbol.pin');
    case 'pin.fill':
      return $r('sys.symbol.pin_fill');
    case 'pin.slash':
      return $r('sys.symbol.pin_slash');
    case 'link':
      return $r('sys.symbol.link');
    case 'lock':
      return $r('sys.symbol.lock');
    case 'lock.fill':
      return $r('sys.symbol.lock_fill');
    case 'key':
      return $r('sys.symbol.key');
    case 'key.fill':
      return $r('sys.symbol.key_fill');
    case 'eye':
      return $r('sys.symbol.eye');
    case 'eye.slash':
      return $r('sys.symbol.eye_slash');
    case 'paperclip':
      return $r('sys.symbol.paperclip');
    case 'photo':
    case 'image':
      return $r('sys.symbol.picture');
    case 'qrcode':
      return $r('sys.symbol.qrcode');
    case 'qrcode.viewfinder':
    case 'viewfinder':
      return $r('sys.symbol.barcode_viewfinder');
    case 'wifi':
      return $r('sys.symbol.wifi');
    case 'wifi.slash':
      return $r('sys.symbol.wifi_slash');
    case 'share':
    case 'square.and.arrow.up':
      return $r('sys.symbol.share');
    case 'tray':
      return $r('sys.symbol.inbox');
    case 'play.fill':
      return $r('sys.symbol.play_fill');
    case 'play.circle':
      return $r('sys.symbol.play_circle');
    case 'pause.circle.fill':
      return $r('sys.symbol.pause_circle_fill');
    case 'stop.circle':
      return $r('sys.symbol.stop_circle');
    case 'stop.fill':
      return $r('sys.symbol.square_fill');
    case 'square':
      return $r('sys.symbol.square');
    case 'person':
      return $r('sys.symbol.person');
    case 'person.fill':
      return $r('sys.symbol.person_fill');
    case 'person.2':
      return $r('sys.symbol.person_2');
    case 'person.2.fill':
      return $r('sys.symbol.person_2_fill');
    case 'person.badge.plus':
      return $r('sys.symbol.person_badge_plus');
    case 'person.crop.circle':
      return $r('sys.symbol.person_crop_circle_fill');
    case 'delete.left':
    case 'backspace':
      return $r('sys.symbol.delete_left');
    case 'return':
      return $r('sys.symbol.return_down_left');
    case 'keyboard':
      return $r('sys.symbol.keyboard');
    case 'display':
      return $r('sys.symbol.display');
    case 'desktopcomputer':
      return $r('sys.symbol.desktop');
    case 'laptopcomputer':
      return $r('sys.symbol.pc');
    case 'laptopcomputer.and.iphone':
      return $r('sys.symbol.pc_and_phone_fill');
    case 'iphone':
      return $r('sys.symbol.phone');
    case 'externaldrive':
      return $r('sys.symbol.externaldrive');
    case 'safari':
      return $r('sys.symbol.compass');
    case 'bubble.left':
    case 'chat':
    case 'text.bubble':
      return $r('sys.symbol.ellipsis_message');
    case 'line.3.horizontal.decrease':
    case 'filter':
      return $r('sys.symbol.funnel');
    case 'list.bullet.clipboard':
      return $r('sys.symbol.text_clipboard');
    case 'checklist':
      return $r('sys.symbol.list_checkmask');
    case 'gauge':
      return $r('sys.symbol.gauge_with_dots_needle_33percent');
    case 'layers':
    case 'square.stack.3d.up':
      return $r('sys.symbol.square_stack_3d');
    case 'highlighter':
      return $r('sys.symbol.highlighter_line');
    case 'hand.raised':
      return $r('sys.symbol.hand_raised_fingers_spread');
    case 'hand.tap':
    case 'touch':
      return $r('sys.symbol.hand_point_up_tap');
    case 'trackpad':
      return $r('sys.symbol.touchpad');
    case 'puzzle':
    case 'puzzlepiece':
    case 'puzzlepiece.extension':
      return $r('sys.symbol.puzzle');
    case 'connector':
    case 'powerplug':
      return $r('sys.symbol.powercord');
    case 'biometric':
      return $r('sys.symbol.touchid');
    case 'appearance':
    case 'circle.lefthalf.filled':
      return $r('sys.symbol.contrast');
    case 'clock':
      return $r('sys.symbol.clock');
    case 'waveform':
      return $r('sys.symbol.waveform');
    case 'chart.bar':
      return $r('sys.symbol.histogram');
    case 'wifi.exclamationmark':
      return $r('sys.symbol.wifi_badge_exclamationmark');
    case 'book':
      return $r('sys.symbol.book');
    case 'bookmark':
      return $r('sys.symbol.bookmark');
    case 'bolt':
      return $r('sys.symbol.bolt');
    case 'bolt.fill':
      return $r('sys.symbol.bolt_fill');
    case 'bolt.circle.fill':
      return $r('sys.symbol.bolt_circle_fill');
    case 'cloud':
      return $r('sys.symbol.cloud');
    case 'cloud.fill':
      return $r('sys.symbol.cloud_fill');
    case 'icloud.slash':
      return $r('sys.symbol.icloud_slash');
    case 'envelope':
    case 'mail':
      return $r('sys.symbol.envelope');
    case 'hash':
    case 'number':
      return $r('sys.symbol.hash');
    case 'info.circle':
      return $r('sys.symbol.info_circle');
    case 'info.circle.fill':
      return $r('sys.symbol.info_circle_fill');
    case 'questionmark.circle':
      return $r('sys.symbol.questionmark_circle');
    case 'exclamationmark.circle':
      return $r('sys.symbol.exclamationmark_circle');
    case 'exclamationmark.circle.fill':
      return $r('sys.symbol.exclamationmark_circle_fill');
    case 'exclamationmark.triangle':
      return $r('sys.symbol.exclamationmark_triangle');
    case 'exclamationmark.triangle.fill':
      return $r('sys.symbol.exclamationmark_triangle_fill');
    default:
      return null;
  }
}

// --- Unified Crisp Vector Icon Component: HermeshSymbol (Native HarmonyOS SymbolGlyph + minimal Canvas fallback) ---

@Component
export struct HermeshSymbol {
  @Prop @Watch('redraw') name: string = '';
  @Prop @Watch('redraw') sizeVp: number = 18;
  @Prop @Watch('redraw') color: string = '#111113';
  @Prop @Watch('redraw') strokeWidth: number = 1.75;

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;

  redraw(): void {
    if (this.ready && resolveSystemSymbol(this.name) === null) {
      this.drawSymbol();
    }
  }

  private drawSymbol(): void {
    const s: number = Math.max(8, this.sizeVp);
    const ctx = this.ctx;
    ctx.clearRect(0, 0, s, s);
    ctx.save();
    const k: number = s / 24.0;
    ctx.scale(k, k);
    ctx.strokeStyle = this.color;
    ctx.fillStyle = this.color;
    ctx.lineWidth = this.strokeWidth * (24.0 / Math.max(15.0, Math.min(24.0, s)));
    ctx.lineCap = 'round';
    ctx.lineJoin = 'round';

    const n: string = this.name.trim().toLowerCase();

    if (n === 'faceid') {
      ctx.beginPath();
      ctx.moveTo(4.2, 8.2); ctx.lineTo(4.2, 5.8); ctx.quadraticCurveTo(4.2, 4.2, 5.8, 4.2); ctx.lineTo(8.2, 4.2);
      ctx.moveTo(15.8, 4.2); ctx.lineTo(18.2, 4.2); ctx.quadraticCurveTo(19.8, 4.2, 19.8, 5.8); ctx.lineTo(19.8, 8.2);
      ctx.moveTo(19.8, 15.8); ctx.lineTo(19.8, 18.2); ctx.quadraticCurveTo(19.8, 19.8, 18.2, 19.8); ctx.lineTo(15.8, 19.8);
      ctx.moveTo(8.2, 19.8); ctx.lineTo(5.8, 19.8); ctx.quadraticCurveTo(4.2, 19.8, 4.2, 18.2); ctx.lineTo(4.2, 15.8);
      ctx.moveTo(9.0, 9.2); ctx.lineTo(9.0, 11.0);
      ctx.moveTo(15.0, 9.2); ctx.lineTo(15.0, 11.0);
      ctx.moveTo(12.0, 9.4); ctx.lineTo(12.0, 13.0); ctx.lineTo(11.0, 13.0);
      ctx.moveTo(9.0, 15.4); ctx.quadraticCurveTo(12.0, 17.6, 15.0, 15.4);
      ctx.stroke();
    } else if (n === 'globe') {
      ctx.beginPath();
      ctx.arc(12.0, 12.0, 8.6, 0, Math.PI * 2);
      ctx.stroke();
      ctx.beginPath();
      ctx.ellipse(12.0, 12.0, 4.0, 8.6, 0, 0, Math.PI * 2);
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(3.6, 12.0); ctx.lineTo(20.4, 12.0);
      ctx.stroke();
    } else if (n === 'brain') {
      ctx.beginPath();
      ctx.moveTo(12.0, 5.2); ctx.lineTo(12.0, 19.0);
      ctx.moveTo(12.0, 6.0);
      ctx.quadraticCurveTo(7.4, 4.6, 6.4, 8.6);
      ctx.quadraticCurveTo(4.2, 10.6, 5.6, 14.0);
      ctx.quadraticCurveTo(5.4, 18.4, 9.6, 18.8);
      ctx.quadraticCurveTo(11.4, 19.0, 12.0, 17.8);
      ctx.moveTo(12.0, 6.0);
      ctx.quadraticCurveTo(16.6, 4.6, 17.6, 8.6);
      ctx.quadraticCurveTo(19.8, 10.6, 18.4, 14.0);
      ctx.quadraticCurveTo(18.6, 18.4, 14.4, 18.8);
      ctx.quadraticCurveTo(12.6, 19.0, 12.0, 17.8);
      ctx.stroke();
    } else if (n === 'git.branch' || n === 'arrow.triangle.branch') {
      ctx.beginPath();
      ctx.arc(7.0, 5.6, 2.2, 0, Math.PI * 2);
      ctx.stroke();
      ctx.beginPath();
      ctx.arc(7.0, 18.4, 2.2, 0, Math.PI * 2);
      ctx.stroke();
      ctx.beginPath();
      ctx.arc(17.0, 8.0, 2.2, 0, Math.PI * 2);
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(7.0, 7.8); ctx.lineTo(7.0, 16.2);
      ctx.moveTo(17.0, 10.2); ctx.quadraticCurveTo(17.0, 14.0, 7.0, 14.2);
      ctx.stroke();
    } else if (n === 'arrow.up.arrow.down') {
      ctx.beginPath();
      ctx.moveTo(8.0, 18.5); ctx.lineTo(8.0, 5.5);
      ctx.moveTo(4.8, 8.8); ctx.lineTo(8.0, 5.5); ctx.lineTo(11.2, 8.8);
      ctx.moveTo(16.0, 5.5); ctx.lineTo(16.0, 18.5);
      ctx.moveTo(12.8, 15.2); ctx.lineTo(16.0, 18.5); ctx.lineTo(19.2, 15.2);
      ctx.stroke();
    } else if (n === 'plusminus') {
      ctx.beginPath();
      ctx.moveTo(12.0, 4.8); ctx.lineTo(12.0, 13.2);
      ctx.moveTo(7.8, 9.0); ctx.lineTo(16.2, 9.0);
      ctx.moveTo(7.8, 18.0); ctx.lineTo(16.2, 18.0);
      ctx.stroke();
    } else if (n === 'server.rack' || n === 'server') {
      drawRoundedRectPath(ctx, 4.0, 5.0, 16.0, 5.8, 1.8);
      ctx.stroke();
      drawRoundedRectPath(ctx, 4.0, 13.2, 16.0, 5.8, 1.8);
      ctx.stroke();
      ctx.beginPath();
      ctx.arc(7.4, 7.9, 1.0, 0, Math.PI * 2);
      ctx.arc(7.4, 16.1, 1.0, 0, Math.PI * 2);
      ctx.fill();
      ctx.beginPath();
      ctx.moveTo(13.5, 7.9); ctx.lineTo(16.8, 7.9);
      ctx.moveTo(13.5, 16.1); ctx.lineTo(16.8, 16.1);
      ctx.stroke();
    } else if (n === 'tray.and.arrow.up') {
      drawRoundedRectPath(ctx, 3.6, 6.0, 16.8, 13.0, 2.6);
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(3.8, 14.0); ctx.lineTo(8.6, 14.0);
      ctx.quadraticCurveTo(9.4, 16.4, 12.0, 16.4);
      ctx.quadraticCurveTo(14.6, 16.4, 15.4, 14.0);
      ctx.lineTo(20.2, 14.0);
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(12.0, 12.2); ctx.lineTo(12.0, 4.2);
      ctx.moveTo(9.2, 6.8); ctx.lineTo(12.0, 4.0); ctx.lineTo(14.8, 6.8);
      ctx.stroke();
    } else if (n === 'macwindow' || n === 'browser') {
      drawRoundedRectPath(ctx, 3.4, 4.8, 17.2, 14.4, 2.6);
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(3.6, 9.2); ctx.lineTo(20.4, 9.2);
      ctx.stroke();
      ctx.beginPath();
      ctx.arc(6.4, 7.0, 0.8, 0, Math.PI * 2);
      ctx.arc(9.0, 7.0, 0.8, 0, Math.PI * 2);
      ctx.fill();
    } else if (n === 'sparkles') {
      ctx.beginPath();
      ctx.moveTo(12.0, 3.6);
      ctx.quadraticCurveTo(12.4, 10.6, 19.4, 11.2);
      ctx.quadraticCurveTo(12.4, 11.8, 12.0, 18.8);
      ctx.quadraticCurveTo(11.6, 11.8, 4.6, 11.2);
      ctx.quadraticCurveTo(11.6, 10.6, 12.0, 3.6);
      ctx.closePath();
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(18.2, 4.0); ctx.lineTo(18.2, 7.2);
      ctx.moveTo(16.6, 5.6); ctx.lineTo(19.8, 5.6);
      ctx.stroke();
    } else if (n === 'clock.arrow.circlepath' || n === 'clock.badge.xmark') {
      ctx.beginPath();
      ctx.arc(12.0, 12.0, 8.6, 0, Math.PI * 2);
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(12.0, 7.2); ctx.lineTo(12.0, 12.2); ctx.lineTo(15.6, 14.4);
      ctx.stroke();
    } else if (n === 'code') {
      ctx.beginPath();
      ctx.moveTo(8.0, 7.6); ctx.lineTo(3.8, 12.0); ctx.lineTo(8.0, 16.4);
      ctx.moveTo(16.0, 7.6); ctx.lineTo(20.2, 12.0); ctx.lineTo(16.0, 16.4);
      ctx.moveTo(13.6, 6.0); ctx.lineTo(10.4, 18.0);
      ctx.stroke();
    } else if (n === 'terminal') {
      drawRoundedRectPath(ctx, 3.6, 4.8, 16.8, 14.4, 2.6);
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(7.2, 9.2); ctx.lineTo(10.2, 12.0); ctx.lineTo(7.2, 14.8);
      ctx.moveTo(12.2, 14.8); ctx.lineTo(16.4, 14.8);
      ctx.stroke();
    } else if (n === 'cursor.motion' || n === 'cursorarrow.motionlines') {
      ctx.beginPath();
      ctx.moveTo(6.5, 4.8);
      ctx.lineTo(6.5, 17.6);
      ctx.lineTo(10.2, 14.2);
      ctx.lineTo(13.0, 19.4);
      ctx.lineTo(15.2, 18.3);
      ctx.lineTo(12.4, 13.2);
      ctx.lineTo(17.2, 13.2);
      ctx.closePath();
      ctx.stroke();
    } else if (n === 'keyboard.chevron.down') {
      const topY: number = 4.4;
      drawRoundedRectPath(ctx, 3.2, topY, 17.6, 11.4, 2.4);
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(6.6, topY + 3.6); ctx.lineTo(8.0, topY + 3.6);
      ctx.moveTo(11.3, topY + 3.6); ctx.lineTo(12.7, topY + 3.6);
      ctx.moveTo(16.0, topY + 3.6); ctx.lineTo(17.4, topY + 3.6);
      ctx.moveTo(8.0, topY + 7.6); ctx.lineTo(16.0, topY + 7.6);
      ctx.moveTo(9.2, 18.4); ctx.lineTo(12.0, 21.0); ctx.lineTo(14.8, 18.4);
      ctx.stroke();
    } else {
      // Clean fallback circle dot so unknown symbol names never look broken
      ctx.beginPath();
      ctx.arc(12.0, 12.0, 5.0, 0, Math.PI * 2);
      ctx.stroke();
    }

    ctx.restore();
  }

  private hasCutout(): boolean {
    return ['xmark.circle.fill', 'checkmark.circle.fill', 'info.circle.fill', 'exclamationmark.circle.fill',
      'exclamationmark.triangle.fill', 'shield.check.fill'].includes(this.name.trim().toLowerCase());
  }

  build() {
    if (resolveSystemSymbol(this.name) !== null) {
      SymbolGlyph(resolveSystemSymbol(this.name)!)
        .fontSize(this.sizeVp)
        .renderingStrategy(this.hasCutout() ? SymbolRenderingStrategy.MULTIPLE_COLOR : SymbolRenderingStrategy.SINGLE)
        .fontColor(this.hasCutout() ? [this.color, '#FFFFFF'] : [this.color])
        .fontWeight(this.strokeWidth >= 1.75 ? FontWeight.Medium : FontWeight.Regular)
    } else {
      Canvas(this.ctx)
        .width(this.sizeVp)
        .height(this.sizeVp)
        .onReady(() => {
          this.ready = true;
          this.drawSymbol();
        })
    }
  }
}
