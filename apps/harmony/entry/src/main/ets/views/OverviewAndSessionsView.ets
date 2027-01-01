import { SheetPersonAvatar } from './SessionMigrationAndShareSheets';
import { SessionActions, SessionRowContextMenu, ArchiveConfirmModal, sessionDeleteMessage } from './SessionActions';
// Drawer/Rail Navigation, Overview Hub (NeedsDeck, RunningTiles, Declarative LinkMapView, Recently Finished / Through),
// Usage & Limits Sheet (Agent Limits + Stacked Bar Charts + 18x7 Weeks Heatmap), and Sessions Hub for HarmonyOS NEXT.

import { MachineMenuItems, launchRemoteDesktopForMachine, machineSupportsRemoteDesktop } from './EnvironmentsGrantsAccountView';
import { AnimatorOptions, AnimatorResult, SymbolGlyphModifier, uiMaterial } from '@kit.ArkUI';
import { notificationManager } from '@kit.NotificationKit';
import {
  ActivityBarView,
  AgentLogoView,
  EnvironmentBadgeView,
  hermeshBarBlurOptions,
  hermeshImmersiveMaterial,
  HermeshMarkView,
  HermeshPalette,
  hermeshPointLightEffect,
  HermeshSegmentControl,
  HermeshSymbol,
  HerSmallCatView,
  LIGHT_PALETTE,
  MovingMarkView,
  NativeConfirmDialogHost,
  rawfileIconForChannel,
  rawfileIconForAgent,
  RunningWaveDotsView,
  RunningTitleView,
  SharedGitDeliveryGlyphView,
} from '../design/Theme';
import {
  AgentLimitBarDto,
  AgentLimitCardDto,
  ArchiveCheckResultDto,
  archiveKeptToastText,
  archiveToastText,
  arrivedNeed,
  codingAgentTitle,
  currentBcp47Locale,
  currentLanguage,
  deckFrontIndex,
  L,
  LinkMapBezierDto,
  LinkMapDto,
  LinkMapEdgeDto,
  LinkMapNodeDto,
  MachineDto,
  NeedCardDto,
  NeedLinkFocusDto,
  needLinkFocus,
  OverviewNeedsOptionsDto,
  PendingAcceptedShareDto,
  QuestionStepAnswerInputDto,
  SCRATCH_PROJECT,
  SessionCardDto,
  SessionListOptionsDto,
  SessionSectionDto,
  sessionsL,
  SessionTreeRowDto,
  SharedWithMeItemDto,
  SharingOverviewDto,
  UnreachableBannerDto,
  UsageBucketDto,
  UsageChoiceItemDto,
  UsageFactDto,
  UsageHeatmapCellDto,
  UsageMachineChoiceDto,
  UsageMeasureDto,
  UsagePartDto,
  UsageViewDto,
  WorldSnapshotDto,
  SECTION_INITIAL_LIMIT,
  SECTION_EXPAND_STEP,
} from '../gen/hermesh_sdk';
import {
  AppRouteEntry,
  AppSheetEntry,
  AppStore,
  createRouteEntry,
  createSheetEntry,
  SessionMigrationJobState,
} from '../model/AppModel';

interface StringChoiceSpec {
  id: string;
  labelKey: string;
}

interface DrawerArchiveDialogState {
  row: SessionTreeRowDto;
  check: ArchiveCheckResultDto;
}

interface TokenUnitScale {
  scale: number;
  suffix: string;
}

const ZH_TOKEN_UNITS: Array<TokenUnitScale> = [
  { scale: 1000, suffix: '千' },
  { scale: 10000, suffix: '万' },
  { scale: 100000000, suffix: '亿' },
  { scale: 1000000000000, suffix: '万亿' },
];

const JA_TOKEN_UNITS: Array<TokenUnitScale> = [
  { scale: 1000, suffix: '千' },
  { scale: 10000, suffix: '万' },
  { scale: 100000000, suffix: '億' },
  { scale: 1000000000000, suffix: '兆' },
];

const KO_TOKEN_UNITS: Array<TokenUnitScale> = [
  { scale: 10000, suffix: '만' },
  { scale: 100000000, suffix: '억' },
  { scale: 1000000000000, suffix: '조' },
];

const DE_TOKEN_UNITS: Array<TokenUnitScale> = [
  { scale: 1000000, suffix: ' Mio.' },
  { scale: 1000000000, suffix: ' Mrd.' },
  { scale: 1000000000000, suffix: ' Bio.' },
];

const EN_TOKEN_UNITS: Array<TokenUnitScale> = [
  { scale: 1000000, suffix: 'M' },
  { scale: 1000000000, suffix: 'B' },
  { scale: 1000000000000, suffix: 'T' },
];

const SESSION_GROUP_SPECS: Array<StringChoiceSpec> = [
  { id: 'status', labelKey: 'By Status' },
  { id: 'date', labelKey: 'By Date' },
  { id: 'project', labelKey: 'By Project' },
  { id: 'agent', labelKey: 'By Agent' },
  { id: 'machine', labelKey: 'By Machine' },
];

const USAGE_RANGE_SPECS: Array<StringChoiceSpec> = [
  { id: 'today', labelKey: 'Today' },
  { id: 'week', labelKey: '7 Days' },
  { id: 'month', labelKey: '30 Days' },
];

const HOUR_AXIS_MARKS: Array<number> = [0, 6, 12, 18, 24];

interface ActiveAgentRailGroup {
  agent: string;
  title: string;
  monogram: string;
  hasWaiting: boolean;
  hasFailed: boolean;
  hasRunning: boolean;
  isSelected: boolean;
  sessions: Array<SessionCardDto>;
}

interface SessionGridRowPair {
  key: string;
  first: SessionCardDto;
  second: SessionCardDto | null;
}

interface BezierPoint2D {
  x: number;
  y: number;
}

interface ActiveFilterChipSpec {
  id: string;
  label: string;
}

interface StackedSegmentSpec {
  id: string;
  colorHex: string;
  heightVp: number;
}

function monogramForAgent(agent: string): string {
  const clean: string = agent.trim().toLowerCase();
  if (clean === 'claude' || clean === 'claude-code') return 'C';
  if (clean === 'codex') return 'Cx';
  if (clean === 'antigravity') return 'A';
  if (clean === 'cursor') return 'Cu';
  if (clean === 'opencode') return 'Oc';
  if (clean === 'her') return 'H';
  return agent.trim().length > 0 ? agent.trim().slice(0, 1).toUpperCase() : 'H';
}

function resolveAgentIconPath(rawIdOrLabel: string): string {
  const trimmed: string = rawIdOrLabel.trim();
  if (trimmed.length === 0) {
    return '';
  }
  const direct: string = rawfileIconForAgent(trimmed);
  if (direct.length > 0) {
    return direct;
  }
  const firstWord: string = trimmed.split(/[\s/._-]+/)[0] ?? '';
  if (firstWord.length > 0) {
    return rawfileIconForAgent(firstWord);
  }
  return '';
}

function formatLocalizedTokensText(rawCount: number): string {
  const n: number = Math.max(0, Math.trunc(rawCount));
  if (n < 1000) {
    return `${n}`;
  }
  const rawLang: string = currentLanguage().toLowerCase();
  const dashIdx: number = rawLang.search(/[-_]/);
  const lang: string = dashIdx > 0 ? rawLang.slice(0, dashIdx) : rawLang;
  if (lang === 'ko' && n < 10000) {
    return `${Math.trunc(n / 1000)},${`${n % 1000}`.padStart(3, '0')}`;
  }
  let cjkUnits: Array<TokenUnitScale> | null = null;
  if (lang === 'zh') {
    cjkUnits = ZH_TOKEN_UNITS;
  } else if (lang === 'ja') {
    cjkUnits = JA_TOKEN_UNITS;
  } else if (lang === 'ko') {
    cjkUnits = KO_TOKEN_UNITS;
  }
  if (cjkUnits === null && n < 1000000) {
    return `${Math.trunc(n / 1000)}K`;
  }
  const units: Array<TokenUnitScale> =
    cjkUnits !== null ? cjkUnits : lang === 'de' ? DE_TOKEN_UNITS : EN_TOKEN_UNITS;
  let chosen: TokenUnitScale = units[0];
  for (let i: number = 0; i < units.length; i++) {
    const next: TokenUnitScale = units[i];
    if (n < next.scale - Math.trunc(chosen.scale / 20)) {
      break;
    }
    chosen = next;
  }
  if (chosen.suffix === 'M' || chosen.suffix === ' Mio.') {
    const numStr: string = (
      n % 1000000 === 250000 ? `${Math.trunc(n / 1000000)}.2` : (n / 1000000).toFixed(1)
    ).replace(/\.0$/, '');
    return `${lang === 'de' ? numStr.replace('.', ',') : numStr}${chosen.suffix}`;
  }
  const tenths: number = Math.trunc(
    (n + Math.trunc(chosen.scale / 20)) / Math.trunc(chosen.scale / 10)
  );
  const formatted: string = `${tenths / 10}`;
  return `${lang === 'de' ? formatted.replace('.', ',') : formatted}${chosen.suffix}`;
}

function formatDayAxisMonthDay(
  bucketIdx: number,
  totalBuckets: number,
  fallbackLabel: string
): string {
  const now: Date = new Date();
  const d: Date = new Date(
    now.getFullYear(),
    now.getMonth(),
    now.getDate() - (Math.max(1, totalBuckets) - 1 - bucketIdx)
  );
  try {
    return new Intl.DateTimeFormat(currentBcp47Locale(), {
      month: 'short',
      day: 'numeric',
    }).format(d);
  } catch {
    const commaIdx: number = fallbackLabel.indexOf(',');
    if (commaIdx > 0) {
      return fallbackLabel.slice(0, commaIdx).trim();
    }
    return fallbackLabel;
  }
}

function formatSessionPlaceLine(projectId: string, machineName: string): string {
  const projLabel: string =
    projectId === SCRATCH_PROJECT ? L('Temporary Workspace') : projectId.trim();
  if (projLabel.length > 0 && machineName.trim().length > 0) {
    return `${projLabel} · ${machineName}`;
  }
  if (projLabel.length > 0) {
    return projLabel;
  }
  return machineName;
}

const HEATMAP_LEVEL_ALPHAS: Array<number> = [0.1, 0.3, 0.5, 0.75, 1.0];

function linkBezierPathCommands(c: LinkMapBezierDto): string {
  return `M${c.fromX.toFixed(2)} ${c.fromY.toFixed(2)} C${c.c1X.toFixed(2)} ${c.c1Y.toFixed(2)} ${c.c2X.toFixed(2)} ${c.c2Y.toFixed(2)} ${c.toX.toFixed(2)} ${c.toY.toFixed(2)}`;
}

interface LinkMapCometDotSpec {
  key: string;
  x: number;
  y: number;
  radius: number;
  opacity: number;
}

@Component
struct LinkMapCometsLayer {
  @Prop @Watch('syncAnimator') edges: Array<LinkMapEdgeDto> = [];
  @Prop widthVp: number = 340;
  @Prop heightVp: number = 132;
  @Prop liveHex: string = '#3D5BFF';
  @Prop @Watch('syncAnimator') liveAwake: boolean = false;
  @Prop @Watch('syncAnimator') anyAtWork: boolean = false;

  @State private cometClockSec: number = 0;
  private cometAnimator: AnimatorResult | null = null;
  private lastFrameMs: number = 0;
  private appeared: boolean = false;

  aboutToDisappear(): void {
    this.appeared = false;
    this.stopCometAnimator();
  }

  private hasVisibleCometEdge(): boolean {
    for (let i: number = 0; i < this.edges.length; i++) {
      if (this.edges[i].cometVisible) return true;
    }
    return false;
  }

  private stopCometAnimator(): void {
    if (this.cometAnimator !== null) {
      try {
        this.cometAnimator.cancel();
      } catch {
        // Best-effort cleanup
      }
      this.cometAnimator = null;
    }
    this.lastFrameMs = 0;
  }

  private syncAnimator(): void {
    if (!this.appeared || !this.liveAwake || !this.anyAtWork || !this.hasVisibleCometEdge()) {
      this.stopCometAnimator();
      return;
    }
    if (this.cometAnimator !== null) return;
    const opts: AnimatorOptions = {
      duration: 10000,
      easing: 'linear',
      delay: 0,
      fill: 'none',
      direction: 'normal',
      iterations: -1,
      begin: 0,
      end: 1,
    };
    try {
      const anim: AnimatorResult = this.getUIContext().createAnimator(opts);
      this.lastFrameMs = Date.now();
      anim.onFrame = () => {
        if (!this.liveAwake || !this.anyAtWork || !this.hasVisibleCometEdge()) {
          this.stopCometAnimator();
          return;
        }
        const now: number = Date.now();
        const dtSec: number = this.lastFrameMs > 0 ? Math.min(0.1, Math.max(0, (now - this.lastFrameMs) / 1000)) : 0.016;
        this.lastFrameMs = now;
        this.cometClockSec += dtSec;
      };
      this.cometAnimator = anim;
      anim.play();
    } catch {
      this.cometAnimator = null;
    }
  }

  private computeCometDots(): Array<LinkMapCometDotSpec> {
    const dots: Array<LinkMapCometDotSpec> = [];
    let atWorkIdx: number = 0;
    for (let i: number = 0; i < this.edges.length; i++) {
      const edge: LinkMapEdgeDto = this.edges[i];
      if (!edge.cometVisible) {
        continue;
      }
      const lap: number = 4.2 + atWorkIdx * 0.6;
      atWorkIdx += 1;
      for (let comet: number = 0; comet < 2; comet++) {
        for (let tail: number = 0; tail < 4; tail++) {
          const radius: number = 2.6 - 0.32 * tail;
          const baseOp: number = tail === 0 ? 1.0 : 0.45 - 0.1 * tail;
          const rawPhase: number =
            ((((this.cometClockSec - tail * 0.05 + (comet * lap) / 2) % lap) + lap) % lap) / lap;
          let fadeOp: number = baseOp;
          if (rawPhase < 0.1) {
            fadeOp = baseOp * (rawPhase / 0.1);
          } else if (rawPhase > 0.9) {
            fadeOp = baseOp * ((1 - rawPhase) / 0.1);
          }
          const pt: BezierPoint2D = evalWayPoint(edge.toHub, edge.fromHub, rawPhase);
          dots.push({
            key: `cm-${i}-${comet}-${tail}`,
            x: pt.x,
            y: pt.y,
            radius: radius,
            opacity: fadeOp,
          });
        }
      }
    }
    return dots;
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.anyAtWork && this.hasVisibleCometEdge()) {
        ForEach(
          this.computeCometDots(),
          (dot: LinkMapCometDotSpec) => {
            Circle()
              .width(dot.radius * 2)
              .height(dot.radius * 2)
              .fill(this.liveHex)
              .opacity(dot.opacity)
              .position({ x: dot.x - dot.radius, y: dot.y - dot.radius })
          },
          (dot: LinkMapCometDotSpec) => dot.key
        )
      }
    }
    .width(this.widthVp)
    .height(this.heightVp)
    .hitTestBehavior(HitTestMode.None)
    .onAppear(() => {
      this.appeared = true;
      this.syncAnimator();
    })
  }
}

@Component
struct LinkMapGraphicLayer {
  @Prop map: LinkMapDto = {
    widthVp: 340,
    heightVp: 132,
    hubX: 170,
    hubY: 56,
    hubRadius: 25,
    anyAtWork: false,
    pickedNodeId: '',
    pickedNodeTitle: '',
    senders: [],
    environments: [],
    nodes: [],
    edges: [],
    filteredSessionIds: [],
  };
  @Prop liveHex: string = '#3D5BFF';
  @Prop inkHex: string = '#111113';
  @Prop liveAwake: boolean = false;

  private activeCurveColor(n: LinkMapNodeDto): string {
    const segAlpha: number = Math.min(0.8, 0.58 + 0.06 * Math.max(0, n.activeCount - 1));
    return hexWithAlpha(this.liveHex, n.activeSegmentOpacity * segAlpha);
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // Radial hub glow when any edge is actively working (matching LinkMapView.swift:36-40)
      if (this.map.anyAtWork) {
        Row()
          .width(104)
          .height(104)
          .borderRadius(52)
          .radialGradient({
            center: ['50%', '50%'],
            radius: 52,
            colors: [
              [hexWithAlpha(this.liveHex, 0.22), 0.0],
              [hexWithAlpha(this.liveHex, 0.0), 1.0],
            ],
          })
          .position({ x: this.map.hubX - 52, y: this.map.hubY - 52 })
          .hitTestBehavior(HitTestMode.None)
      }

      // Cubic Bezier base & active weighted session curves via native Shape + Path
      Shape() {
        ForEach(
          this.map.nodes,
          (n: LinkMapNodeDto) => {
            Path()
              .commands(linkBezierPathCommands(n.hubCurve))
              .fill(Color.Transparent)
              .stroke(hexWithAlpha(this.inkHex, 0.13 * n.baseLinkOpacity))
              .strokeWidth(1)
              .strokeDashArray(n.kind === 'more' ? [2, 5] : [])
          },
          (n: LinkMapNodeDto) =>
            `lmb-${n.id}-${n.kind}-${n.baseLinkOpacity.toFixed(2)}-${n.hubCurve.fromX.toFixed(1)}-${n.hubCurve.fromY.toFixed(1)}-${n.hubCurve.toX.toFixed(1)}-${n.hubCurve.toY.toFixed(1)}-${this.inkHex}`
        )
        ForEach(
          this.map.nodes.filter((n: LinkMapNodeDto) => n.activeStrokeWidth > 0),
          (n: LinkMapNodeDto) => {
            Path()
              .commands(linkBezierPathCommands(n.hubCurve))
              .fill(Color.Transparent)
              .stroke(this.activeCurveColor(n))
              .strokeWidth(n.activeStrokeWidth)
              .strokeLineCap(LineCapStyle.Round)
          },
          (n: LinkMapNodeDto) =>
            `lma-${n.id}-${n.activeStrokeWidth.toFixed(2)}-${n.activeSegmentOpacity.toFixed(2)}-${n.activeCount}-${n.hubCurve.fromX.toFixed(1)}-${n.hubCurve.fromY.toFixed(1)}-${n.hubCurve.toX.toFixed(1)}-${n.hubCurve.toY.toFixed(1)}-${this.liveHex}`
        )
      }
      .viewPort({
        x: 0,
        y: 0,
        width: Math.max(1, this.map.widthVp),
        height: Math.max(1, this.map.heightVp),
      })
      .width(this.map.widthVp)
      .height(this.map.heightVp)
      .hitTestBehavior(HitTestMode.None)

      // Animated comet dots driven by native AnimatorResult (isolated leaf layer)
      LinkMapCometsLayer({
        edges: this.map.edges,
        widthVp: this.map.widthVp,
        heightVp: this.map.heightVp,
        liveHex: this.liveHex,
        liveAwake: this.liveAwake,
        anyAtWork: this.map.anyAtWork,
      })
    }
    .width(this.map.widthVp)
    .height(this.map.heightVp)
    .hitTestBehavior(HitTestMode.None)
  }
}

function formatTimerClock(totalSeconds: number): string {
  const safe: number = Math.max(0, Math.floor(totalSeconds));
  const hrs: number = Math.floor(safe / 3600);
  const mins: number = Math.floor((safe % 3600) / 60);
  const secs: number = safe % 60;
  const secStr: string = secs < 10 ? `0${secs}` : `${secs}`;
  if (hrs > 0) {
    const minStr: string = mins < 10 ? `0${mins}` : `${mins}`;
    return `${hrs}:${minStr}:${secStr}`;
  }
  return `${mins}:${secStr}`;
}

function evalCubicBezier(curve: LinkMapBezierDto, t: number): BezierPoint2D {
  const u: number = 1 - t;
  const tt: number = t * t;
  const uu: number = u * u;
  const uuu: number = uu * u;
  const ttt: number = tt * t;
  const x: number =
    uuu * curve.fromX + 3 * uu * t * curve.c1X + 3 * u * tt * curve.c2X + ttt * curve.toX;
  const y: number =
    uuu * curve.fromY + 3 * uu * t * curve.c1Y + 3 * u * tt * curve.c2Y + ttt * curve.toY;
  const pt: BezierPoint2D = { x: x, y: y };
  return pt;
}

function evalWayPoint(toHub: LinkMapBezierDto, fromHub: LinkMapBezierDto, phase: number): BezierPoint2D {
  const clamped: number = Math.max(0, Math.min(1, phase));
  if (clamped < 0.46) {
    return evalCubicBezier(toHub, clamped / 0.46);
  }
  if (clamped <= 0.54) {
    const k: number = (clamped - 0.46) / 0.08;
    const pt: BezierPoint2D = {
      x: toHub.toX + (fromHub.fromX - toHub.toX) * k,
      y: toHub.toY + (fromHub.fromY - toHub.toY) * k,
    };
    return pt;
  }
  return evalCubicBezier(fromHub, (clamped - 0.54) / 0.46);
}

function hexWithAlpha(hexColor: string, alpha: number): string {
  const clean: string = hexColor.startsWith('#') ? hexColor.slice(1) : hexColor;
  const rgb: string = clean.length === 8 ? clean.slice(2) : clean;
  if (rgb.length !== 6) {
    return hexColor;
  }
  const r: number = Number.parseInt(rgb.slice(0, 2), 16);
  const g: number = Number.parseInt(rgb.slice(2, 4), 16);
  const b: number = Number.parseInt(rgb.slice(4, 6), 16);
  const a: number = Math.max(0, Math.min(1, alpha));
  return `rgba(${r}, ${g}, ${b}, ${a.toFixed(3)})`;
}

function hasAnyHerMachine(world: WorldSnapshotDto): boolean {
  for (let i: number = 0; i < world.machines.length; i++) {
    if (world.machines[i].herEnabled) {
      return true;
    }
  }
  return false;
}

function computeHerUnreadCount(): number {
  const opts = AppStore.instance.herState.availableMachines;
  let total: number = 0;
  for (let i: number = 0; i < opts.length; i++) {
    total += opts[i].unreadCount;
  }
  return total;
}

function accountSubtitleLine(world: WorldSnapshotDto): string {
  const who: string =
    world.status.hosted && world.status.account.length > 0
      ? world.status.account
      : world.status.hosted
        ? L('Hermesh service')
        : L('Your own server');
  const conn: string = world.status.relayConnected ? L('Connected') : L('Not connected');
  return `${who} · ${conn}`;
}

function lowestAgentLimitSubtitle(): string {
  const eng = AppStore.instance.getEngine();
  if (eng === null) {
    return '';
  }
  const cards: Array<AgentLimitCardDto> = eng.getAgentLimits();
  let bestCard: AgentLimitCardDto | null = null;
  for (let i: number = 0; i < cards.length; i++) {
    if (cards[i].hasLowWindow) {
      if (bestCard === null || cards[i].lowestLeftPercent < bestCard.lowestLeftPercent) {
        bestCard = cards[i];
      }
    }
  }
  if (bestCard === null) {
    return '';
  }
  return L('%@ %lld%% left', bestCard.agentTitle, bestCard.lowestLeftPercent);
}

function hostedAccountInitial(world: WorldSnapshotDto): string {
  const acc: string = world.status.account.trim();
  if (acc.length > 0) {
    return acc.slice(0, 1).toUpperCase();
  }
  return '';
}

function personInitialText(name: string): string {
  const trimmed: string = name.trim();
  if (trimmed.length > 0) {
    return trimmed.slice(0, 1).toUpperCase();
  }
  return '?';
}

@Component
struct AccountAvatarBadgeView {
  @Prop world: WorldSnapshotDto = AppStore.instance.world;
  @Prop sizeVp: number = 44;
  @Prop palette: HermeshPalette = LIGHT_PALETTE;

  build() {
    Stack({ alignContent: Alignment.Center }) {
      // iOS AccountPicture 3-stop cyan-blue-purple linear gradient (#0891B2 -> #2E6BF0 -> #6E3DF0)
      Row()
        .width(this.sizeVp)
        .height(this.sizeVp)
        .borderRadius(this.sizeVp / 2)
        .linearGradient({
          direction: GradientDirection.RightBottom,
          colors: [
            ['#0891B2', 0.0],
            ['#2E6BF0', 0.5],
            ['#6E3DF0', 1.0],
          ],
        })

      if (this.world.status.hosted) {
        if (hostedAccountInitial(this.world).length > 0) {
          Text(hostedAccountInitial(this.world))
            .fontSize(Math.round(this.sizeVp * 0.4))
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.fixed_light_content'))
        } else {
          HermeshSymbol({
            name: 'person.fill',
            sizeVp: Math.round(this.sizeVp * 0.46),
            color: this.palette.fixedLight,
          })
        }

        if (this.world.status.accountAvatarUrl.startsWith('https://')) {
          Image(this.world.status.accountAvatarUrl)
            .width(this.sizeVp)
            .height(this.sizeVp)
            .borderRadius(this.sizeVp / 2)
            .objectFit(ImageFit.Cover)
        }
      } else {
        HermeshSymbol({
          name: 'server.rack',
          sizeVp: Math.round(this.sizeVp * 0.46),
          color: this.palette.fixedLight,
        })
      }
    }
    .width(this.sizeVp)
    .height(this.sizeVp)
    .borderRadius(this.sizeVp / 2)
    .clip(true)
  }
}

// ============================================================================
// 1. DrawerSidebarView
// ============================================================================

interface DrawerFlatItem {
  kind: 'secHeader' | 'secEmpty' | 'row' | 'secMore';
  id: string;
  sig: string;
  ver: number;
  section?: SessionSectionDto;
  row?: SessionTreeRowDto;
}

class DrawerFlatDataSource implements IDataSource {
  private items: Array<DrawerFlatItem> = [];
  private listeners: Array<DataChangeListener> = [];

  totalCount(): number {
    return this.items.length;
  }

  getData(index: number): DrawerFlatItem {
    return this.items[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener);
    }
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const idx = this.listeners.indexOf(listener);
    if (idx >= 0) {
      this.listeners.splice(idx, 1);
    }
  }

  sync(nextRaw: Array<DrawerFlatItem>): void {
    const prevById: Map<string, DrawerFlatItem> = new Map<string, DrawerFlatItem>();
    for (let i = 0; i < this.items.length; i++) {
      prevById.set(this.items[i].id, this.items[i]);
    }
    let sameShape = nextRaw.length === this.items.length;
    const changedIndices: Array<number> = [];
    const next: Array<DrawerFlatItem> = [];
    for (let i = 0; i < nextRaw.length; i++) {
      const candidate = nextRaw[i];
      const prev = prevById.get(candidate.id);
      const ver = prev === undefined ? 0 : prev.sig === candidate.sig ? prev.ver : prev.ver + 1;
      const item: DrawerFlatItem = {
        kind: candidate.kind,
        id: candidate.id,
        sig: candidate.sig,
        ver,
        section: candidate.section,
        row: candidate.row,
      };
      next.push(item);
      if (sameShape) {
        if (this.items[i].id !== item.id) {
          sameShape = false;
        } else if (this.items[i].ver !== item.ver) {
          changedIndices.push(i);
        }
      }
    }
    this.items = next;
    if (sameShape) {
      for (let c = 0; c < changedIndices.length; c++) {
        const idx = changedIndices[c];
        for (let l = 0; l < this.listeners.length; l++) {
          this.listeners[l].onDataChange(idx);
        }
      }
    } else {
      for (let l = 0; l < this.listeners.length; l++) {
        this.listeners[l].onDataReloaded();
      }
    }
  }
}

@Component
export struct DrawerSidebarView {
  @Prop @Watch('onWorldOrPaletteChanged') world: WorldSnapshotDto = AppStore.instance.world;
  @Prop @Watch('onWorldOrPaletteChanged') palette: HermeshPalette = LIGHT_PALETTE;

  @State rootName: string = AppStore.instance.root;
  @State routeDepth: number = AppStore.instance.routeStack.length;
  @State selectedSessionId: string = AppStore.instance.selectedSessionId;
  @State wideLayout: boolean = AppStore.instance.wideLayout;
  @State sidebarExpanded: boolean = AppStore.instance.isSidebarExpanded();
  @State herUnreadCount: number = computeHerUnreadCount();
  @State attentionCount: number = AppStore.instance.attentionCount();

  // View Options persisted in AppStore prefs (unified with SessionsHubView)
  @State grouping: string = 'status';
  @State sortBase: string = 'default';
  @State newestFirst: boolean = true;
  @State showMetadata: boolean = false;
  @State nestSubtasks: boolean = true;
  @State showArchived: boolean = false;
  @State topInsetVp: number = AppStore.instance.topInsetVp;
  @State bottomInsetVp: number = AppStore.instance.workspaceBottomVp;
  @State viewMenuOpen: boolean = false;
  @State accountMenuOpen: boolean = false;

  @State collapsedSections: Array<string> = [];
  private sectionLimits: Record<string, number> = {};
  @State expandedParents: Array<string> = [];
  @State loadingOlder: boolean = false;

  // Long-press / context menu & confirmation dialogs for Drawer session rows
  @State actionMenuRow: SessionTreeRowDto | null = null;
  @State renameModalRow: SessionTreeRowDto | null = null;
  @State renameDraftTitle: string = '';
  @State archiveDialog: DrawerArchiveDialogState | null = null;
  @State @Watch('onWorldOrPaletteChanged') checkingArchiveId: string = '';
  @State deleteConfirmRow: SessionTreeRowDto | null = null;
  @State drawerSectionCount: number = 0;

  private unsubscribeStore: (() => void) | null = null;
  private cachedSections: Array<SessionSectionDto> = [];
  private cachedSectionsWorldRef: WorldSnapshotDto | null = null;
  private cachedSectionsStamp: string = '';
  private readonly drawerDataSource: DrawerFlatDataSource = new DrawerFlatDataSource();
  private gitRefreshRequested: boolean = false;

  aboutToAppear(): void {
    const legacyGroup: string = AppStore.instance.getPref('sessions.group', 'status');
    const unifiedGroup: string = AppStore.instance.getPref('sessions.grouping', legacyGroup);
    if (
      unifiedGroup === 'status' ||
      unifiedGroup === 'date' ||
      unifiedGroup === 'project' ||
      unifiedGroup === 'agent' ||
      unifiedGroup === 'machine'
    ) {
      this.grouping = unifiedGroup;
    }
    this.parseSavedSort(AppStore.instance.getPref('sessions.sort', 'default'));
    this.showMetadata = AppStore.instance.getBoolPref('sessions.drawerMetadata', false);
    this.nestSubtasks = AppStore.instance.getBoolPref('sessions.nest', true);
    this.showArchived = AppStore.instance.getBoolPref('sessions.showArchived', false);
    this.syncStoreState();
    this.refreshDrawerData();
    this.requestGitRefresh();
    this.unsubscribeStore = AppStore.instance.subscribe(() => {
      this.syncStoreState();
      this.refreshDrawerData();
      this.requestGitRefresh();
    });
  }

  private requestGitRefresh(): void {
    if (this.gitRefreshRequested || !this.world.loaded) return;
    const eng = AppStore.instance.getEngine();
    if (eng === null) return;
    this.gitRefreshRequested = true;
    eng.refreshGitStatus().catch(() => {});
  }

  private onWorldOrPaletteChanged(): void {
    this.refreshDrawerData();
    this.requestGitRefresh();
  }

  aboutToDisappear(): void {
    if (this.unsubscribeStore !== null) {
      this.unsubscribeStore();
      this.unsubscribeStore = null;
    }
  }

  private drawerBgHex(): string {
    return this.palette.sidebar;
  }

  private openSearchSheet(): void {
    const searchSheet: AppSheetEntry = createSheetEntry('Search');
    AppStore.instance.openSheet(searchSheet);
  }

  private openUsageLimitsSheet(): void {
    this.accountMenuOpen = false;
    const sheet: AppSheetEntry = createSheetEntry('UsageLimits');
    AppStore.instance.openSheet(sheet);
  }

  private requestDeleteFromActionMenu(row: SessionTreeRowDto): void {
    const target: SessionTreeRowDto = row;
    this.actionMenuRow = null;
    this.deleteConfirmRow = target;
  }

  private parseSavedSort(raw: string): void {
    const clean: string = raw.trim().toLowerCase();
    const isAsc: boolean = clean.endsWith('_asc');
    const base: string = clean.replace(/_(asc|desc)$/, '');
    if (base === 'created' || base === 'updated' || base === 'default') {
      this.sortBase = base;
    } else {
      this.sortBase = 'default';
    }
    this.newestFirst = !isAsc;
  }

  private effectiveSortPrefValue(): string {
    return this.newestFirst ? this.sortBase : `${this.sortBase}_asc`;
  }

  private syncStoreState(): void {
    if (!AppStore.instance.isDemo) this.showArchived = AppStore.instance.getBoolPref('sessions.showArchived', false);
    const folds = AppStore.instance.sessionFolds('collapsed');
    for (const id of folds) this.sectionLimits[id] = SECTION_INITIAL_LIMIT;
    this.collapsedSections = folds;
    this.expandedParents = AppStore.instance.sessionFolds('parents');
    const s: AppStore = AppStore.instance;
    this.rootName = s.root;
    this.routeDepth = s.routeStack.length;
    this.selectedSessionId = s.selectedSessionId;
    this.wideLayout = s.wideLayout;
    this.sidebarExpanded = s.isSidebarExpanded();
    this.herUnreadCount = computeHerUnreadCount();
    this.attentionCount = s.attentionCount();
    this.topInsetVp = s.topInsetVp;
    this.bottomInsetVp = s.workspaceBottomVp;
    const latestGroup: string = s.getPref('sessions.grouping', this.grouping);
    if (
      (latestGroup === 'status' ||
        latestGroup === 'date' ||
        latestGroup === 'project' ||
        latestGroup === 'agent' ||
        latestGroup === 'machine') &&
      latestGroup !== this.grouping
    ) {
      this.grouping = latestGroup;
    }
    const latestSort: string = s.getPref('sessions.sort', this.effectiveSortPrefValue());
    const hasSortDirection: boolean =
      latestSort.trim().toLowerCase().endsWith('_asc') ||
      latestSort.trim().toLowerCase().endsWith('_desc');
    this.parseSavedSort(latestSort);
    if (!hasSortDirection) {
      this.newestFirst = s.getBoolPref('sessions.newestFirst', this.newestFirst);
    }
    this.nestSubtasks = s.getBoolPref('sessions.nest', this.nestSubtasks);
  }

  private setGroupingMode(mode: string): void {
    this.grouping = mode;
    this.sectionLimits = {};
    AppStore.instance.setPref('sessions.grouping', mode);
    this.refreshDrawerData();
  }

  private setSortBaseMode(mode: string): void {
    this.sortBase = mode;
    AppStore.instance.setPref('sessions.sort', this.effectiveSortPrefValue());
    AppStore.instance.setBoolPref('sessions.newestFirst', this.newestFirst);
    this.refreshDrawerData();
  }

  private setSortNewestFirst(newest: boolean): void {
    this.newestFirst = newest;
    AppStore.instance.setPref('sessions.sort', this.effectiveSortPrefValue());
    AppStore.instance.setBoolPref('sessions.newestFirst', this.newestFirst);
    this.refreshDrawerData();
  }

  private toggleDrawerMetadata(): void {
    const next: boolean = !this.showMetadata;
    this.showMetadata = next;
    AppStore.instance.setBoolPref('sessions.drawerMetadata', next);
    this.refreshDrawerData();
  }

  private toggleNestSubtasks(): void {
    const next: boolean = !this.nestSubtasks;
    this.nestSubtasks = next;
    AppStore.instance.setBoolPref('sessions.nest', next);
    this.refreshDrawerData();
  }

  private toggleShowArchived(): void {
    const next: boolean = !this.showArchived;
    this.showArchived = next;
    AppStore.instance.setBoolPref('sessions.showArchived', next);
    this.refreshDrawerData();
  }

  private sortLabel(id: string): string {
    if (id === 'created') return L('Created');
    if (id === 'updated') return L('Last Active');
    return this.grouping === 'status'
      ? L('Default (In Progress by Created)')
      : L('Default (by Last Active)');
  }

  private sessionSections(): Array<SessionSectionDto> {
    const eng = AppStore.instance.getEngine();
    if (eng === null) {
      this.cachedSections = [];
      this.cachedSectionsWorldRef = this.world;
      this.cachedSectionsStamp = '';
      return this.cachedSections;
    }
    const sortVal: string = this.effectiveSortPrefValue();
    const stamp: string =
      `${this.grouping}|${sortVal}|${this.newestFirst}|${this.nestSubtasks}|${this.showArchived}|` +
      `${JSON.stringify(this.sectionLimits)}|${this.expandedParents.join(',')}|${this.selectedSessionId}`;
    if (this.cachedSectionsWorldRef === this.world && this.cachedSectionsStamp === stamp) {
      return this.cachedSections;
    }
    const opts: SessionListOptionsDto = {
      sectionLimits: this.sectionLimits,
      sectionOrder: AppStore.instance.sessionOrders(),
      grouping: this.grouping,
      sort: sortVal,
      sortMode: sortVal,
      newestFirst: this.newestFirst,
      nest: this.nestSubtasks,
      showArchived: this.showArchived,
    };
    this.cachedSections = eng.getSessionSections(
      opts,
      [],
      this.expandedParents,
      this.selectedSessionId
    );
    this.cachedSectionsWorldRef = this.world;
    this.cachedSectionsStamp = stamp;
    return this.cachedSections;
  }

  private refreshDrawerData(): void {
    const secs = this.sessionSections();
    this.drawerSectionCount = secs.length;
    const flat: Array<DrawerFlatItem> = [];
    const darkFlag = this.palette.isDark ? '1' : '0';
    for (let s = 0; s < secs.length; s++) {
      const sec = secs[s];
      const open = this.isSectionOpen(sec.id);
      flat.push({
        kind: 'secHeader',
        id: `sec-hdr:${sec.id}`,
        sig:
          `${sec.title}|${open ? 1 : 0}|${sec.urgentMark}|${sec.canStartScoped ? 1 : 0}|` +
          `${this.isMachineSectionOnline(sec) ? 1 : 0}|${darkFlag}`,
        ver: 0,
        section: sec,
      });
      if (!open) continue;
      if (sec.rows.length === 0) {
        flat.push({
          kind: 'secEmpty',
          id: `sec-empty:${sec.id}`,
          sig: darkFlag,
          ver: 0,
          section: sec,
        });
      } else {
        for (let r = 0; r < sec.rows.length; r++) {
          const row = sec.rows[r];
          flat.push({
            kind: 'row',
            id: `row:${sec.id}:${row.sessionId}`,
            sig:
              `${row.title}|${row.subtitle}|${row.timeText}|${row.status}|${row.unread ? 1 : 0}|` +
              `${row.pinned ? 1 : 0}|${row.indentLevel}|${row.childCount}|${row.moreChildrenAfter ?? 0}|` +
              `${row.collapsedMark}|${row.gitMarkKind}|${row.gitPrState}|${JSON.stringify(row.pullRequests)}|${row.cloud}|${row.pendingProposals}|` +
              `${row.isFailed ? 1 : 0}|${row.isActive ? 1 : 0}|${this.isMachineOffline(row.machineId) ? 1 : 0}|` +
              `${this.showMetadata ? 1 : 0}|${this.nestSubtasks ? 1 : 0}|` +
              `${this.isParentTreeShut(row.sessionId) ? 1 : 0}|` +
              `${this.selectedSessionId === row.sessionId ? 1 : 0}|` +
              `${this.checkingArchiveId === row.sessionId ? 1 : 0}|${darkFlag}`,
            ver: 0,
            section: sec,
            row,
          });
        }
      }
      if (sec.hiddenCount > 0) {
        flat.push({
          kind: 'secMore',
          id: `sec-more:${sec.id}`,
          sig: `${sec.hiddenCount}|${darkFlag}`,
          ver: 0,
          section: sec,
        });
      }
    }
    this.drawerDataSource.sync(flat);
  }

  private sharingOverview(): SharingOverviewDto | null {
    const eng = AppStore.instance.getEngine();
    if (eng === null) {
      return null;
    }
    const ov: SharingOverviewDto = eng.getSharingOverview();
    if (ov.sharedWithMe.length === 0 && ov.pendingAccepted.length === 0) {
      return null;
    }
    return ov;
  }

  private isSectionOpen(sectionKey: string): boolean {
    return this.collapsedSections.indexOf(sectionKey) < 0;
  }

  private toggleSectionCollapsed(id: string): void {
    const folds = this.collapsedSections.includes(id)
      ? this.collapsedSections.filter((key: string) => key !== id)
      : this.collapsedSections.concat([id]);
    AppStore.instance.saveSessionFolds('collapsed', folds);
  }

  private expandSectionMore(sec: SessionSectionDto): void {
    this.sectionLimits[sec.id] = (this.sectionLimits[sec.id] ?? SECTION_INITIAL_LIMIT) + SECTION_EXPAND_STEP;
    this.refreshDrawerData();
    if (sec.hiddenCount <= SECTION_EXPAND_STEP && this.world.hasMoreSessions) this.handleLoadOlderSessions();
  }

  private isParentTreeShut(sessionId: string): boolean {
    return this.expandedParents.indexOf(`collapsed:${sessionId}`) >= 0;
  }

  private toggleParentTree(sessionId: string): void {
    const tag: string = `collapsed:${sessionId}`;
    const idx: number = this.expandedParents.indexOf(tag);
    if (idx >= 0) {
      const next: Array<string> = [];
      for (let i: number = 0; i < this.expandedParents.length; i++) {
        if (i !== idx) {
          next.push(this.expandedParents[i]);
        }
      }
      this.expandedParents = next;
    } else {
      const next: Array<string> = [];
      for (let i: number = 0; i < this.expandedParents.length; i++) {
        if (this.expandedParents[i] !== sessionId) {
          next.push(this.expandedParents[i]);
        }
      }
      next.push(tag);
      this.expandedParents = next;
    }
    AppStore.instance.saveSessionFolds('parents', this.expandedParents);
  }

  private expandParentChildren(sessionId: string): void {
    if (this.expandedParents.indexOf(sessionId) < 0) {
      this.expandedParents = this.expandedParents.concat([sessionId]);
      AppStore.instance.saveSessionFolds('parents', this.expandedParents);
    }
  }

  private async handleLoadOlderSessions(): Promise<void> {
    const eng = AppStore.instance.getEngine();
    if (eng === null || this.loadingOlder) {
      return;
    }
    this.loadingOlder = true;
    try {
      await eng.loadOlderSessions();
    } catch {
      // Best-effort older page load
    } finally {
      this.loadingOlder = false;
    }
  }

  private openTreeRow(row: SessionTreeRowDto): void {
    AppStore.instance.openSessionById(row.sessionId, row.machineId, true);
  }

  private isMachineOffline(machineId: string): boolean {
    for (let i: number = 0; i < this.world.machines.length; i++) {
      if (this.world.machines[i].machineId === machineId) {
        return !this.world.machines[i].online && !this.world.machines[i].local;
      }
    }
    return true;
  }

  private urgentDotColor(mark: string): string {
    if (mark === 'waiting') return this.palette.indicatorOrange;
    if (mark === 'failed') return this.palette.danger;
    if (mark === 'unread') return this.palette.brandAccent;
    return this.palette.brandAccent;
  }

  private findMachineById(machineId: string): MachineDto | null {
    for (let i: number = 0; i < this.world.machines.length; i++) {
      if (this.world.machines[i].machineId === machineId) {
        return this.world.machines[i];
      }
    }
    return null;
  }

  private machinePlatformForSection(sec: SessionSectionDto): string {
    const m: MachineDto | null = this.findMachineById(sec.key);
    return m !== null && m.platform.length > 0 ? m.platform : 'macos';
  }

  private isMachineSectionOnline(sec: SessionSectionDto): boolean {
    const m: MachineDto | null = this.findMachineById(sec.key);
    return m !== null ? m.online || m.local : false;
  }

  private rowGitGlyphState(row: SessionTreeRowDto): string {
    if (row.gitPrState === 'merged') {
      return 'merged';
    }
    if (row.gitMarkKind === 'pr') {
      return 'pr_open';
    }
    return 'pushed';
  }

  private rowGitGlyphColor(row: SessionTreeRowDto): string {
    if (row.gitPrState === 'merged') {
      return this.palette.gitMerged;
    }
    if (row.gitPrState === 'draft' || row.gitPrState === 'closed') {
      return this.palette.inkSecondary;
    }
    return this.palette.gitAdd;
  }

  private sharedItemSubtitle(item: SharedWithMeItemDto): string {
    const parts: Array<string> = [];
    if (item.sharerName.trim().length > 0) {
      parts.push(item.sharerName.trim());
    }
    if (item.projectId.trim().length > 0) {
      parts.push(
        item.projectId === SCRATCH_PROJECT ? L('Temporary Workspace') : item.projectId.trim()
      );
    }
    if (!item.online) {
      parts.push(L('Offline'));
    }
    return parts.join(' · ');
  }

  private async toggleRowPin(row: SessionTreeRowDto): Promise<void> {
    this.actionMenuRow = null;
    const eng = AppStore.instance.getEngine();
    if (eng === null) return;
    try {
      await eng.setSessionPinned(row.machineId, row.sessionId, !row.pinned);
    } catch (err) {
      AppStore.instance.showToast(err instanceof Error ? err.message : String(err));
    }
  }

  private openRenameDialog(row: SessionTreeRowDto): void {
    this.actionMenuRow = null;
    this.renameDraftTitle = row.title;
    this.renameModalRow = row;
  }

  private async submitRenameRow(): Promise<void> {
    const target: SessionTreeRowDto | null = this.renameModalRow;
    const nextTitle: string = this.renameDraftTitle.trim();
    this.renameModalRow = null;
    if (target === null || nextTitle.length === 0 || nextTitle === target.title) {
      return;
    }
    const eng = AppStore.instance.getEngine();
    if (eng === null) return;
    try {
      await eng.updateSessionConfig(target.machineId, target.sessionId, nextTitle);
    } catch (err) {
      AppStore.instance.showToast(err instanceof Error ? err.message : String(err));
    }
  }

  private async handleArchiveRequest(row: SessionTreeRowDto): Promise<void> {
    this.actionMenuRow = null;
    const eng = AppStore.instance.getEngine();
    if (eng === null) return;

    if (row.status === 'archived') {
      try {
        await eng.archiveSessionTree(row.machineId, row.sessionId, false, 0, []);
        AppStore.instance.showToast(L('Unarchived “%@”', row.title));
      } catch (err) {
        AppStore.instance.showToast(err instanceof Error ? err.message : String(err));
      }
      return;
    }

    if (!row.isArchivable && row.isActive) {
      return;
    }

    this.checkingArchiveId = row.sessionId;
    try {
      const check: ArchiveCheckResultDto = await eng.checkSessionArchive(row.machineId, row.sessionId);
      this.checkingArchiveId = '';
      const childCount = Math.max(row.childCount, check.childCount);
      if (check.uncommittedFiles > 0 || check.localFiles.length > 0 || check.childCount > 0 || row.childCount > 0) {
        const dlg: DrawerArchiveDialogState = {
          row: row,
          check: check,
        };
        this.archiveDialog = dlg;
        return;
      }
      await this.executeArchive(row, [], childCount, false);
    } catch (err) {
      this.checkingArchiveId = '';
      AppStore.instance.showToast(err instanceof Error ? err.message : String(err));
    }
  }

  private async executeArchive(row: SessionTreeRowDto, deleteFiles: Array<string>, childCount: number = 0, keeps: boolean = false): Promise<void> {
    this.archiveDialog = null;
    const eng = AppStore.instance.getEngine();
    if (eng === null) return;
    const title = row.title;
    const resolvedChildCount = Math.max(childCount, row.childCount);
    try {
      const applied = await eng.archiveSessionTree(row.machineId, row.sessionId, true, 6, deleteFiles);
      const targetMachineId: string = row.machineId;
      const targetSessionId: string = row.sessionId;
      const undo = () => {
        const liveEng = AppStore.instance.getEngine();
        if (liveEng !== null) {
          liveEng.archiveSessionTree(targetMachineId, targetSessionId, false, 0, []);
        }
      };
      AppStore.instance.showToast(archiveToastText(title, true, resolvedChildCount, keeps), undo);
      if (applied === 'workspace_kept') {
        AppStore.instance.showToast(archiveKeptToastText(title, resolvedChildCount), undo);
      }
    } catch (err) {
      AppStore.instance.showToast(err instanceof Error ? err.message : String(err));
    }
  }

  private async confirmDeleteSession(row: SessionTreeRowDto): Promise<void> {
    this.deleteConfirmRow = null;
    const eng = AppStore.instance.getEngine();
    if (eng === null) return;
    try {
      await eng.deleteSession(row.machineId, row.sessionId);
    } catch (err) {
      AppStore.instance.showToast(err instanceof Error ? err.message : String(err));
    }
  }

  build() {
    Stack({ alignContent: Alignment.BottomStart }) {
      Column() {
        // Top row: Hermesh Mark + Wordmark + 44x44 Search button (+ 44x44 Collapse button on wide screens)
        Row({ space: 8 }) {
          Row({ space: 9.24 }) {
            Stack({ alignContent: Alignment.Center }) {
              HermeshMarkView({ sizeVp: 22 * 104 / 86, isDark: this.palette.isDark })
            }
            .width(22)
            .height(22)
            Image($rawfile('icons/brand_wordmark.svg'))
              .width(86.5)
              .height(15.44)
              .margin({ top: 4.25 })
              .fillColor(this.palette.ink)
              .objectFit(ImageFit.Contain)
          }
          .alignItems(VerticalAlign.Top)

          Blank()

          Button({ type: ButtonType.Circle, stateEffect: true }) {
            HermeshSymbol({
              name: 'magnifyingglass',
              sizeVp: 18,
              color: this.palette.ink,
            })
          }
          .padding(0)
          .width(44)
          .height(44)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .backgroundColor(this.palette.surfaceElevated)
          .border({ width: 0.5, color: this.palette.border })
          .accessibilityText(L('Search'))
          .onClick(() => {
            this.openSearchSheet();
          })

          if (this.wideLayout) {
            Button({ type: ButtonType.Circle, stateEffect: true }) {
              HermeshSymbol({
                name: 'sidebar.left',
                sizeVp: 18,
                color: this.palette.ink,
              })
            }
            .padding(0)
            .width(44)
            .height(44)
            .buttonStyle(ButtonStyleMode.NORMAL)
            .backgroundColor(this.palette.surfaceElevated)
            .border({ width: 0.5, color: this.palette.border })
            .onClick(() => {
              if (this.sidebarExpanded) {
                AppStore.instance.setMenuRail(true);
              } else {
                AppStore.instance.setDrawerOpen(false);
              }
            })
          }
        }
        .width('100%')
        .padding({ left: 24, right: 16, top: this.topInsetVp + 8, bottom: 14 })

        // Main virtualized scrollable navigation & sessions list (never bleeds behind pinned bottom footer)
        List({ space: 0 }) {
          ListItem() {
            Column({ space: 2 }) {
              // Root rows: New (hidden in wide side-by-side mode where '+' lives on bottom-right footer), Her, Overview
              if (!this.sidebarExpanded) {
              Row() {
                Button({ type: ButtonType.Capsule, stateEffect: true }) {
                  Row({ space: 12 }) {
                    Row() {
                      HermeshSymbol({
                        name: 'plus',
                        sizeVp: 18,
                        color: this.palette.ink,
                      })
                    }
                    .width(28)
                    .justifyContent(FlexAlign.Center)

                    Text(L('New'))
                      .fontSize(16)
                      .fontWeight(FontWeight.Regular)
                      .fontColor(this.palette.ink)
                      .layoutWeight(1)
                  }
                  .width('100%')
                }
                .width('100%')
                .height(48)
                .padding({ left: 16, right: 16 })
                .buttonStyle(ButtonStyleMode.NORMAL)
                .backgroundColor(
                  this.rootName === 'NewSession' && this.routeDepth === 0
                    ? this.palette.surfaceElevated
                    : Color.Transparent
                )
                .accessibilitySelected(this.rootName === 'NewSession' && this.routeDepth === 0)
                .onClick(() => {
                  AppStore.instance.openRoot('NewSession');
                })
              }
              .width('100%')
              .padding({ left: 10, right: 10 })
            }

            // Her root row (HerSmallCatView + brandAccent unread badge)
            Row() {
              Button({ type: ButtonType.Capsule, stateEffect: true }) {
                Row({ space: 12 }) {
                  Row() {
                    HerSmallCatView({ sizeVp: 20, strokeHex: this.palette.ink })
                  }
                  .width(28)
                  .justifyContent(FlexAlign.Center)

                  Text('Her')
                    .fontSize(16)
                    .fontWeight(FontWeight.Regular)
                    .fontColor(this.palette.ink)
                    .layoutWeight(1)

                  if (!hasAnyHerMachine(this.world)) {
                    Text(L('Not on'))
                      .fontSize(12.5)
                      .fontColor(this.palette.inkSecondary)
                  } else if (this.herUnreadCount > 0) {
                    Badge({
                      count: this.herUnreadCount,
                      maxCount: 99,
                      position: BadgePosition.Right,
                      style: {
                        color: this.palette.fixedLight,
                        fontSize: 11,
                        badgeSize: 18,
                        badgeColor: this.palette.brandAccent,
                      },
                    }) {
                      Row().width(1).height(18)
                    }
                    .margin({ right: 18 })
                  }
                }
                .width('100%')
              }
              .width('100%')
              .height(48)
              .padding({ left: 16, right: 16 })
              .buttonStyle(ButtonStyleMode.NORMAL)
              .backgroundColor(
                this.rootName === 'Her' && this.routeDepth === 0
                  ? this.palette.surfaceElevated
                  : Color.Transparent
              )
              .accessibilitySelected(this.rootName === 'Her' && this.routeDepth === 0)
              .onClick(() => {
                AppStore.instance.openRoot('Her');
              })
            }
            .width('100%')
            .padding({ left: 10, right: 10 })

            // Overview root row (gauge icon + indicatorOrange attention badge)
            Row() {
              Button({ type: ButtonType.Capsule, stateEffect: true }) {
                Row({ space: 12 }) {
                  Row() {
                    HermeshSymbol({
                      name: 'gauge',
                      sizeVp: 19,
                      color: this.palette.ink,
                    })
                  }
                  .width(28)
                  .justifyContent(FlexAlign.Center)

                  Text(L('Overview'))
                    .fontSize(16)
                    .fontWeight(FontWeight.Regular)
                    .fontColor(this.palette.ink)
                    .layoutWeight(1)

                  if (this.attentionCount > 0) {
                    Badge({
                      value: '',
                      position: BadgePosition.Right,
                      style: {
                        badgeSize: 9,
                        badgeColor: this.palette.indicatorOrange,
                      },
                    }) {
                      Row().width(1).height(9)
                    }
                    .margin({ right: 9 })
                  }
                }
                .width('100%')
              }
              .width('100%')
              .height(48)
              .padding({ left: 16, right: 16 })
              .buttonStyle(ButtonStyleMode.NORMAL)
              .backgroundColor(
                this.rootName === 'Overview' && this.routeDepth === 0
                  ? this.palette.surfaceElevated
                  : Color.Transparent
              )
              .accessibilitySelected(this.rootName === 'Overview' && this.routeDepth === 0)
              .onClick(() => {
                AppStore.instance.openRoot('Overview');
              })
            }
            .width('100%')
            .padding({ left: 10, right: 10 })

            // Sessions heading + plain borderless/backgroundless View Options button with native bindPopup
            Row() {
              Text(L('Sessions'))
                .fontSize(12.5)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.palette.inkSecondary)
                .layoutWeight(1)

              Button({ type: ButtonType.Circle, stateEffect: true }) {
                HermeshSymbol({
                  name: 'arrow.up.arrow.down',
                  sizeVp: 15,
                  color: this.viewMenuOpen ? this.palette.brandAccent : this.palette.inkSecondary,
                })
              }
              .buttonStyle(ButtonStyleMode.TEXTUAL)
              .backgroundColor(Color.Transparent)
              .padding(0)
              .width(44)
              .height(44)
              .accessibilityText(L('View Options'))
              .onClick(() => {
                this.viewMenuOpen = !this.viewMenuOpen;
                this.accountMenuOpen = false;
              })
              .bindPopup(this.viewMenuOpen, {
                builder: () => {
                  this.renderViewOptionsPanel();
                },
                placement: Placement.BottomRight,
                popupColor: this.palette.menu,
                backgroundBlurStyle: BlurStyle.NONE,
                enableArrow: false,
                mask: true,
                autoCancel: true,
                radius: 16,
                targetSpace: 6,
                shadow: this.palette.isDark
                  ? { radius: 0, color: Color.Transparent, offsetX: 0, offsetY: 0 }
                  : { radius: 22, color: 'rgba(0, 0, 0, 0.22)', offsetX: 0, offsetY: 6 },
                onStateChange: (e) => {
                  if (!e.isVisible && this.viewMenuOpen) {
                    this.viewMenuOpen = false;
                  }
                },
              })
            }
            .width('100%')
            .padding({ left: 26, right: 14, top: 4 })
            }
            .width('100%')
          }

          // Virtualized grouped & nested session rows
          LazyForEach(
            this.drawerDataSource,
            (item: DrawerFlatItem) => {
              ListItem() {
                if (item.kind === 'secHeader' && item.section !== undefined) {
                  Column({ space: 2 }) {
                    this.renderSessionSectionHeader(item.section)
                    if (item.section.grouping === 'machine' && this.isSectionOpen(item.section.id)) {
                      ForEach(
                        AppStore.instance.incomingMigrationsFor(item.section.key),
                        (job: SessionMigrationJobState) => {
                          this.renderIncomingMigrationRow(job)
                        },
                        (job: SessionMigrationJobState) => `dmig-${job.sourceSessionId}-${job.phase}-${job.progressPercent}`
                      )
                    }
                  }
                  .width('100%')
                } else if (item.kind === 'secEmpty') {
                  Text(item.section?.grouping === 'machine'
                    ? L('No tasks yet · Drop a task here to move it')
                    : L('None right now'))
                    .fontSize(13)
                    .fontColor(this.palette.inkTertiary)
                    .padding({ left: 26, right: 16, top: 6, bottom: 6 })
                    .width('100%')
                    .onDrop(() => {
                      if (item.section?.grouping === 'machine') this.dropRow(item.section, '');
                    })
                } else if (item.kind === 'row' && item.row !== undefined) {
                  Column({ space: 0 }) {
                    this.renderSessionTreeRow(item.section!, item.row)
                    if (item.row.moreChildrenAfter) {
                      this.renderShowMoreRow(item.row.moreChildrenAfter, true, () => {
                        this.expandParentChildren(item.row!.parentSessionId);
                      })
                    }
                  }
                  .width('100%')
                  .padding({ left: item.row.indentLevel > 0 ? 28 : 10, right: 10 })
                } else if (item.kind === 'secMore' && item.section !== undefined) {
                  this.renderShowMoreRow(item.section.hiddenCount, false, () => {
                    this.expandSectionMore(item.section!);
                  })
                }
              }
            },
            (item: DrawerFlatItem) => `${item.id}#${item.ver}`
          )

          ListItem() {
            Column({ space: 2 }) {
              // Shared with Me section
              if (this.sharingOverview() !== null) {
                this.renderSharedWithMeSection(this.sharingOverview()!)
              }

              // Empty / Older sessions footer
              this.renderSessionsFooter()
            }
            .width('100%')
            .padding({ bottom: 12 })
          }
        }
        .width('100%')
        .layoutWeight(1)
        .cachedCount(6)
        .scrollBar(BarState.Off)
        .onScrollStart(() => AppStore.instance.dismissKeyboard())
        .onReachEnd(() => {
          if (this.world.hasMoreSessions && !this.cachedSections.some((sec: SessionSectionDto) => sec.hiddenCount > 0)) {
            this.handleLoadOlderSessions();
          }
        })

        // Dedicated pinned bottom footer bar BELOW Scroll() so list rows never collide with avatar
        Row() {
          Button({ type: ButtonType.Circle, stateEffect: true }) {
            AccountAvatarBadgeView({ world: this.world, sizeVp: 44, palette: this.palette })
          }
          .padding(0)
          .width(44)
          .height(44)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .backgroundColor(Color.Transparent)
          .accessibilityText(L('Settings'))
          .onClick(() => {
            this.accountMenuOpen = !this.accountMenuOpen;
            this.viewMenuOpen = false;
          })
          .bindPopup(this.accountMenuOpen, {
            builder: () => {
              this.renderAccountPopupMenu();
            },
            placement: Placement.TopLeft,
            popupColor: this.palette.menu,
            backgroundBlurStyle: BlurStyle.NONE,
            enableArrow: false,
            mask: true,
            autoCancel: true,
            radius: 16,
            targetSpace: 8,
            shadow: this.palette.isDark
              ? { radius: 0, color: Color.Transparent, offsetX: 0, offsetY: 0 }
              : { radius: 20, color: 'rgba(0, 0, 0, 0.20)', offsetX: 0, offsetY: 6 },
            onStateChange: (e) => {
              if (!e.isVisible && this.accountMenuOpen) {
                this.accountMenuOpen = false;
              }
            },
          })

          Blank()

          if (this.sidebarExpanded) {
            Button({ type: ButtonType.Circle, stateEffect: true }) {
              HermeshSymbol({
                name: 'plus',
                sizeVp: 19,
                color:
                  this.rootName === 'NewSession' && this.routeDepth === 0
                    ? this.palette.brandAccent
                    : this.palette.ink,
                strokeWidth: 2.0,
              })
            }
            .padding(0)
            .width(44)
            .height(44)
            .buttonStyle(ButtonStyleMode.NORMAL)
            .backgroundColor(this.palette.surfaceElevated)
            .border({ width: 0.5, color: this.palette.border })
            .accessibilityText(L('New'))
            .onClick(() => {
              AppStore.instance.openRoot('NewSession');
            })
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: Math.max(10, this.bottomInsetVp) })
        .backgroundColor(this.drawerBgHex())
      }
      .width('100%')
      .height('100%')

      if (this.actionMenuRow !== null) {
        SessionActions({
          actionMenuRow: this.actionMenuRow, palette: this.palette,
          onClose: () => { this.actionMenuRow = null; },
          onAction: (id: string) => { this.handleRowActionSpecTap(id); },
        })
      }

      if (this.archiveDialog !== null) {
        ArchiveConfirmModal({
          title: this.archiveDialog.row.title, childCount: this.archiveDialog.row.childCount,
          check: this.archiveDialog.check, palette: this.palette,
          onClose: () => { this.archiveDialog = null; },
          onConfirm: (files: string[]) => {
            if (this.archiveDialog !== null) {
              const dlg = this.archiveDialog;
              this.executeArchive(
                dlg.row,
                files,
                Math.max(dlg.row.childCount, dlg.check.childCount),
                dlg.check.localFiles.length > 0 && files.length === 0
              );
            }
          },
        })
      }

      if (this.deleteConfirmRow !== null) {
        this.renderDrawerDeleteConfirmModal(this.deleteConfirmRow!)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.drawerBgHex())
    .bindSheet(this.renameModalRow !== null, this.renderDrawerRenameSheet(), {
      preferType: SheetType.CENTER,
      height: SheetSize.FIT_CONTENT,
      dragBar: false,
      showClose: false,
      backgroundColor: this.palette.surface,
      systemMaterial: hermeshImmersiveMaterial(this.palette.isDark, uiMaterial.ImmersiveStyle.THICK, false),
      onWillDismiss: (action: DismissSheetAction) => {
        this.renameModalRow = null;
        action.dismiss();
      },
    })
  }

  @Builder
  renderViewOptionsPanel() {
    Scroll() {
      Column({ space: 10 }) {
        Text(L('View Options'))
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.palette.inkSecondary)

        // Group options
        Text(L('Group'))
          .fontSize(11.5)
          .fontColor(this.palette.inkTertiary)
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(
            SESSION_GROUP_SPECS,
            (g: StringChoiceSpec) => {
              Button({ type: ButtonType.Capsule, stateEffect: true }) {
                Text(L(g.labelKey))
                  .fontSize(12)
                  .fontWeight(this.grouping === g.id ? FontWeight.Bold : FontWeight.Regular)
                  .fontColor(this.grouping === g.id ? this.palette.fixedLight : this.palette.ink)
              }
              .height(28)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .backgroundColor(
                this.grouping === g.id ? this.palette.brandAccent : this.palette.surfaceElevated
              )
              .border({
                width: 0.5,
                color: this.grouping === g.id ? this.palette.brandAccent : this.palette.border,
              })
              .padding({ left: 10, right: 10 })
              .margin({ right: 6, bottom: 6 })
              .accessibilitySelected(this.grouping === g.id)
              .onClick(() => {
                this.setGroupingMode(g.id);
              })
            },
            (g: StringChoiceSpec) => `grp-${g.id}-${this.grouping}`
          )
        }

        // Sort By options
        Text(L('Sort By'))
          .fontSize(11.5)
          .fontColor(this.palette.inkTertiary)
        Column({ space: 2 }) {
          Button({ type: ButtonType.Normal, stateEffect: true }) {
            Row() {
              Text(this.sortLabel('default'))
                .fontSize(13)
                .fontColor(this.palette.ink)
                .layoutWeight(1)
              if (this.sortBase === 'default') {
                HermeshSymbol({
                  name: 'checkmark',
                  sizeVp: 14,
                  color: this.palette.brandAccent,
                  strokeWidth: 2.2,
                })
              }
            }
            .width('100%')
          }
          .borderRadius(0)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .backgroundColor(Color.Transparent)
          .padding(0)
          .width('100%')
          .height(30)
          .accessibilitySelected(this.sortBase === 'default')
          .onClick(() => {
            this.setSortBaseMode('default');
          })

          Button({ type: ButtonType.Normal, stateEffect: true }) {
            Row() {
              Text(this.sortLabel('created'))
                .fontSize(13)
                .fontColor(this.palette.ink)
                .layoutWeight(1)
              if (this.sortBase === 'created') {
                HermeshSymbol({
                  name: 'checkmark',
                  sizeVp: 14,
                  color: this.palette.brandAccent,
                  strokeWidth: 2.2,
                })
              }
            }
            .width('100%')
          }
          .borderRadius(0)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .backgroundColor(Color.Transparent)
          .padding(0)
          .width('100%')
          .height(30)
          .accessibilitySelected(this.sortBase === 'created')
          .onClick(() => {
            this.setSortBaseMode('created');
          })

          Button({ type: ButtonType.Normal, stateEffect: true }) {
            Row() {
              Text(this.sortLabel('updated'))
                .fontSize(13)
                .fontColor(this.palette.ink)
                .layoutWeight(1)
              if (this.sortBase === 'updated') {
                HermeshSymbol({
                  name: 'checkmark',
                  sizeVp: 14,
                  color: this.palette.brandAccent,
                  strokeWidth: 2.2,
                })
              }
            }
            .width('100%')
          }
          .borderRadius(0)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .backgroundColor(Color.Transparent)
          .padding(0)
          .width('100%')
          .height(30)
          .accessibilitySelected(this.sortBase === 'updated')
          .onClick(() => {
            this.setSortBaseMode('updated');
          })
        }

        // Order options (Newest First / Oldest First via *_asc suffix)
        Text(L('Order'))
          .fontSize(11.5)
          .fontColor(this.palette.inkTertiary)
        Column({ space: 2 }) {
          Button({ type: ButtonType.Normal, stateEffect: true }) {
            Row() {
              Text(L('Newest First'))
                .fontSize(13)
                .fontColor(this.palette.ink)
                .layoutWeight(1)
              if (this.newestFirst) {
                HermeshSymbol({
                  name: 'checkmark',
                  sizeVp: 14,
                  color: this.palette.brandAccent,
                  strokeWidth: 2.2,
                })
              }
            }
            .width('100%')
          }
          .borderRadius(0)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .backgroundColor(Color.Transparent)
          .padding(0)
          .width('100%')
          .height(30)
          .accessibilitySelected(this.newestFirst)
          .onClick(() => {
            this.setSortNewestFirst(true);
          })

          Button({ type: ButtonType.Normal, stateEffect: true }) {
            Row() {
              Text(L('Oldest First'))
                .fontSize(13)
                .fontColor(this.palette.ink)
                .layoutWeight(1)
              if (!this.newestFirst) {
                HermeshSymbol({
                  name: 'checkmark',
                  sizeVp: 14,
                  color: this.palette.brandAccent,
                  strokeWidth: 2.2,
                })
              }
            }
            .width('100%')
          }
          .borderRadius(0)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .backgroundColor(Color.Transparent)
          .padding(0)
          .width('100%')
          .height(30)
          .accessibilitySelected(!this.newestFirst)
          .onClick(() => {
            this.setSortNewestFirst(false);
          })

          if (AppStore.instance.hasCustomSessionOrder()) {
            Divider().strokeWidth(0.5).color(this.palette.border)

            Button({ type: ButtonType.Normal, stateEffect: true }) {
              Row() {
                Text(L('Reset Custom Order'))
                  .fontSize(13)
                  .fontColor(this.palette.brandAccent)
                  .layoutWeight(1)
              }
              .width('100%')
            }
            .borderRadius(0)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .backgroundColor(Color.Transparent)
            .padding(0)
            .width('100%')
            .height(30)
            .onClick(() => {
              AppStore.instance.resetCustomSessionOrder();
              this.refreshDrawerData();
            })
          }
        }

        Divider().strokeWidth(0.5).color(this.palette.border)

        // Show options (Metadata default false, Nest subtasks, Show Archived)
        Text(L('Show'))
          .fontSize(11.5)
          .fontColor(this.palette.inkTertiary)

        Button({ type: ButtonType.Normal, stateEffect: true }) {
          Row() {
            Text(L('Metadata'))
              .fontSize(13)
              .fontColor(this.palette.ink)
              .layoutWeight(1)
            if (this.showMetadata) {
              HermeshSymbol({
                name: 'checkmark',
                sizeVp: 14,
                color: this.palette.brandAccent,
                strokeWidth: 2.2,
              })
            }
          }
          .width('100%')
        }
        .borderRadius(0)
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .backgroundColor(Color.Transparent)
        .padding(0)
        .width('100%')
        .height(30)
        .accessibilitySelected(this.showMetadata)
        .onClick(() => {
          this.toggleDrawerMetadata();
        })

        Button({ type: ButtonType.Normal, stateEffect: true }) {
          Row() {
            Text(L('Nest subtasks'))
              .fontSize(13)
              .fontColor(this.palette.ink)
              .layoutWeight(1)
            if (this.nestSubtasks) {
              HermeshSymbol({
                name: 'checkmark',
                sizeVp: 14,
                color: this.palette.brandAccent,
                strokeWidth: 2.2,
              })
            }
          }
          .width('100%')
        }
        .borderRadius(0)
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .backgroundColor(Color.Transparent)
        .padding(0)
        .width('100%')
        .height(30)
        .accessibilitySelected(this.nestSubtasks)
        .onClick(() => {
          this.toggleNestSubtasks();
        })

        Button({ type: ButtonType.Normal, stateEffect: true }) {
          Row() {
            Text(L('Show Archived'))
              .fontSize(13)
              .fontColor(this.palette.ink)
              .layoutWeight(1)
            if (this.showArchived) {
              HermeshSymbol({
                name: 'checkmark',
                sizeVp: 14,
                color: this.palette.brandAccent,
                strokeWidth: 2.2,
              })
            }
          }
          .width('100%')
        }
        .borderRadius(0)
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .backgroundColor(Color.Transparent)
        .padding(0)
        .width('100%')
        .height(30)
        .accessibilitySelected(this.showArchived)
        .onClick(() => {
          this.toggleShowArchived();
        })
      }
      .width('100%')
      .padding(14)
      .alignItems(HorizontalAlign.Start)
    }
    .width(276)
    .constraintSize({ maxHeight: 420 })
    .scrollBar(BarState.Off)
    .borderRadius(16)
    .border({ width: 0.5, color: this.palette.border })
  }

  private draggedSession: string = '';
  @State dragHoverKey: string = '';
  @State dragHoverBlocked: boolean = false;

  private updateDragHover(key: string, targetMachineId: string = ''): void {
    this.dragHoverKey = key;
    if (targetMachineId.length > 0 && this.draggedSession.length > 0) {
      const eng = AppStore.instance.getEngine();
      const pre = eng !== null ? eng.preflightSessionMigration(this.draggedSession, targetMachineId) : null;
      this.dragHoverBlocked = pre !== null && pre.level === 'blocked';
    } else {
      this.dragHoverBlocked = false;
    }
  }

  private clearDragHover(key: string): void {
    if (this.dragHoverKey === key) {
      this.dragHoverKey = '';
      this.dragHoverBlocked = false;
    }
  }

  private rowMigrationJob(sessionId: string): SessionMigrationJobState | null {
    const job = AppStore.instance.migrationJobFor(sessionId);
    if (job === null || job.phase === 'completed' || job.phase === 'cancelled') return null;
    return job;
  }

  private migrationSourceTitle(sessionId: string): string {
    const found = this.world.sessions.find((s: SessionCardDto) => s.sessionId === sessionId);
    return found !== undefined && found.title.length > 0 ? found.title : L('Session');
  }

  @Builder
  renderIncomingMigrationRow(job: SessionMigrationJobState) {
    Row({ space: 8 }) {
      LoadingProgress()
        .width(14)
        .height(14)
        .color(this.palette.brandAccent)
      Column({ space: 2 }) {
        Text(this.migrationSourceTitle(job.sourceSessionId))
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(
          job.progressPercent > 0
            ? `${L('Moving here…')} ${Math.round(job.progressPercent)}%`
            : L('Moving here…')
        )
          .fontSize(11.5)
          .fontColor(this.palette.brandAccent)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding({ left: 26, right: 16, top: 8, bottom: 8 })
    .opacity(0.85)
  }

  private dropRow(sec: SessionSectionDto, target: string): void {
    AppStore.instance.dropSession(this.draggedSession, sec, target);
    this.draggedSession = '';
    this.dragHoverKey = '';
    this.dragHoverBlocked = false;
    this.cachedSectionsStamp = ''; this.refreshDrawerData();
  }

  private sectionMachine(sec: SessionSectionDto): MachineDto | undefined {
    return AppStore.instance.world.machines.find((m: MachineDto) =>
      sec.grouping === 'machine' && sec.key === m.machineId);
  }

  @Builder
  renderSessionSectionHeader(sec: SessionSectionDto) {
    // Collapsible header + scoped '+' button
    Row({ space: 6 }) {
        Button({ type: ButtonType.Normal, stateEffect: true }) {
          Row({ space: 5 }) {
            if (sec.grouping === 'machine' && this.findMachineById(sec.key) !== null) {
              EnvironmentBadgeView({
                platform: this.machinePlatformForSection(sec),
                machineName: sec.title,
                online: this.isMachineSectionOnline(sec),
                sizeVp: 16,
                tiled: false,
                showDot: true,
                isDark: this.palette.isDark,
              })
            }

            Text(sec.title)
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.inkSecondary)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })

            Row() {
              HermeshSymbol({
                name: 'chevron.down',
                sizeVp: 11,
                color: this.palette.inkTertiary,
                strokeWidth: 2.1,
              })
            }
            .rotate({ angle: this.isSectionOpen(sec.id) ? 0 : -90 })
            .animation({ duration: 180, curve: Curve.FastOutSlowIn })

            if (!this.isSectionOpen(sec.id) && sec.urgentMark.length > 0) {
              Blank()
              if (sec.urgentMark === 'running') {
                RunningWaveDotsView({
                  widthVp: 15,
                  heightVp: 11,
                  dotSizeVp: 3.2,
                  color: this.palette.brandAccent,
                })
              } else {
                Row()
                  .width(8)
                  .height(8)
                  .borderRadius(4)
                  .backgroundColor(this.urgentDotColor(sec.urgentMark))
              }
            }
          }
          .width('100%')
        }
        .borderRadius(8)
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .backgroundColor(Color.Transparent)
        .padding(0)
        .layoutWeight(1)
        .height(32)
        .onClick(() => {
          this.toggleSectionCollapsed(sec.id);
        })

        if (this.sectionMachine(sec)) {
        Button({ type: ButtonType.Circle }) {
          SymbolGlyph($r('sys.symbol.more')).fontSize(16).fontColor([this.palette.inkSecondary])
        }.width(32).height(32).buttonStyle(ButtonStyleMode.TEXTUAL).backgroundColor(Color.Transparent).accessibilityText(L('More'))
          .bindMenu(MachineMenuItems(this.sectionMachine(sec)!, true, false))
      }
      if (sec.canStartScoped) {
          Button({ type: ButtonType.Normal, stateEffect: true }) {
            HermeshSymbol({
              name: 'plus',
              sizeVp: 13.5,
              color: this.palette.inkSecondary,
              strokeWidth: 2.0,
            })
          }
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .backgroundColor(Color.Transparent)
          .padding(0)
          .width(32)
          .height(32)
          .borderRadius(16)
          .accessibilityText(L('Add'))
          .onClick(() => {
            AppStore.instance.openRoot(
              'NewSession',
              sec.targetMachineId,
              sec.targetProjectId,
              sec.targetAgent,
              sec.targetAgent === 'her'
            );
          })
        }
      }
      .width('100%')
      .padding({ left: 26, right: 12, top: 8, bottom: 2 })
      .backgroundColor(
        this.dragHoverKey === `sec:${sec.id}`
          ? (this.dragHoverBlocked ? this.palette.warningSoft : this.palette.brandAccentSoft)
          : Color.Transparent
      )
      .borderRadius(12)
      .border({
        width: this.dragHoverKey === `sec:${sec.id}` ? 1.2 : 0,
        color: this.dragHoverBlocked ? this.palette.indicatorOrange : this.palette.brandAccent,
      })
      .onDragEnter(() => {
        if (this.draggedSession.length > 0 && (sec.grouping === 'machine' || sec.grouping === 'pinned')) {
          this.updateDragHover(`sec:${sec.id}`, sec.grouping === 'machine' ? sec.key : '');
        }
      })
      .onDragLeave(() => {
        this.clearDragHover(`sec:${sec.id}`);
      })
      .onDrop(() => {
        this.dropRow(sec, '');
      })
  }

  @Builder
  renderSessionTreeRow(sec: SessionSectionDto, row: SessionTreeRowDto) {
    // The border follows the measured row. A percentage-height child inside
    // the drawer Scroll would make the tree line participate in row sizing.
    Row() {
      // Main session pill (titles flush-left; parent subtask twist chevron on trailing right edge)
      Stack({ alignContent: this.showMetadata ? Alignment.TopEnd : Alignment.End }) {
        Column({ space: 2 }) {
          Row({ space: 8 }) {
            if (row.channelKind.length > 0 && rawfileIconForChannel(row.channelKind).length > 0 && !this.showMetadata) {
              Image($rawfile(rawfileIconForChannel(row.channelKind)))
                .width(row.indentLevel > 0 ? 17 : 19)
                .height(row.indentLevel > 0 ? 17 : 19)
                .objectFit(ImageFit.Contain)
            } else if (row.isHer && !this.showMetadata) {
              HerSmallCatView({
                sizeVp: row.indentLevel > 0 ? 17 : 19,
                strokeHex:
                  row.status === 'archived' ? this.palette.inkTertiary : this.palette.inkSecondary,
              })
            }

            if (row.status === 'running' || row.titleGenerating) {
              RunningTitleView({ title: row.title, titleSize: row.indentLevel > 0 ? 14 : 15, ink: this.palette.ink,
                accent: this.palette.brandAccent }).layoutWeight(1)
            } else {
              Text(row.title)
                .fontSize(row.indentLevel > 0 ? 14 : 15)
                .fontWeight(row.unread ? FontWeight.Medium : FontWeight.Regular)
                .fontColor(
                  row.status === 'archived' ? this.palette.inkSecondary : this.palette.ink
                )
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .layoutWeight(1)
            }

            if (row.pullRequests.length > 1) {
              Text(`#${row.gitPrNumber > 0 ? row.gitPrNumber : row.pullRequests[0].number} +${row.pullRequests.length - 1}`)
                .fontFamily('monospace')
                .fontSize(11)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.palette.inkSecondary)
                .padding({ left: 5, right: 5, top: 1, bottom: 1 })
                .backgroundColor(this.palette.fill2)
                .borderRadius(999)
            }
            if (row.cloud) {
              HermeshSymbol({ name: 'cloud', sizeVp: 13.5, color: this.palette.inkTertiary })
            }
            if (row.pendingProposals > 0) {
              Text(`${row.pendingProposals}`)
                .fontSize(11)
                .fontWeight(FontWeight.Bold)
                .fontFeature('"tnum" 1')
                .fontColor(this.palette.indicatorOrange)
                .padding({ left: 6, right: 6, top: 1, bottom: 1 })
                .backgroundColor(this.palette.warningSoft)
                .borderRadius(999)
            }

            if (this.checkingArchiveId === row.sessionId) {
              LoadingProgress()
                .width(14)
                .height(14)
                .color(this.palette.inkSecondary)
            } else {
              this.renderRowStatusMark(row)
            }

            if (row.indentLevel === 0 && row.childCount > 0 && this.nestSubtasks) {
              // Reserve trailing width for the right-edge twist chevron button
              Blank().width(18)
            }
          }
          .width('100%')

          if (this.rowMigrationJob(row.sessionId) !== null) {
            Text(
              this.rowMigrationJob(row.sessionId)!.phase === 'failed'
                ? L('Move failed')
                : L('Moving to “%@”…', this.rowMigrationJob(row.sessionId)!.targetMachineName)
            )
              .fontSize(11.5)
              .fontColor(
                this.rowMigrationJob(row.sessionId)!.phase === 'failed'
                  ? this.palette.danger
                  : this.palette.brandAccent
              )
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%')
          } else if (this.showMetadata) {
            Row({ space: 6 }) {
              if (row.channelKind.length > 0 && rawfileIconForChannel(row.channelKind).length > 0) {
                Image($rawfile(rawfileIconForChannel(row.channelKind)))
                  .width(13.5)
                  .height(13.5)
                  .objectFit(ImageFit.Contain)
              } else if (row.isHer) {
                HerSmallCatView({
                  sizeVp: 13.5,
                  strokeHex: this.palette.inkSecondary,
                })
              }

              Text(row.subtitle)
                .fontSize(11.5)
                .fontColor(row.isFailed ? this.palette.danger : this.palette.inkSecondary)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .layoutWeight(1)

              Text(row.timeText)
                .fontSize(11)
                .fontFeature('"tnum" 1')
                .fontColor(this.palette.inkTertiary)
            }
            .width('100%')
          }
        }
        .width('100%')
        .constraintSize({ minHeight: row.indentLevel > 0 ? 38 : 44 })
        .justifyContent(FlexAlign.Center)
        .padding({
          left: row.indentLevel > 0 ? 12 : 16,
          right: 16,
          top: this.showMetadata ? 7 : 9,
          bottom: this.showMetadata ? 7 : 9,
        })
        .backgroundColor(
          this.selectedSessionId === row.sessionId ? this.palette.surfaceElevated : 'transparent'
        )
        .borderRadius(999)
        .onClick(() => {
          this.openTreeRow(row);
        })
        .bindContextMenu(
          SessionRowContextMenu(row, this.palette, (id: string) => {
            this.actionMenuRow = row;
            this.handleRowActionSpecTap(id);
          }),
          ResponseType.LongPress
        )
        .onMouse((event: MouseEvent) => {
          if (event.button === MouseButton.Right && event.action === MouseAction.Press) {
            this.actionMenuRow = row;
          }
        })

        // Trailing right-edge parent subtask twist chevron
        if (row.indentLevel === 0 && row.childCount > 0 && this.nestSubtasks) {
          Button({ type: ButtonType.Circle, stateEffect: true }) {
            Row() {
              HermeshSymbol({
                name: 'chevron.down',
                sizeVp: 11.5,
                color: this.palette.inkSecondary,
                strokeWidth: 2.1,
              })
            }
            .rotate({ angle: this.isParentTreeShut(row.sessionId) ? -90 : 0 })
            .animation({ duration: 180, curve: Curve.FastOutSlowIn })
          }
          .padding(0)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .backgroundColor(Color.Transparent)
          .width(34)
          .height(this.showMetadata ? 38 : 44)
          .onClick(() => {
            this.toggleParentTree(row.sessionId);
          })
        }
      }
      .layoutWeight(1)
    }
    .width('100%')
    .opacity(this.rowMigrationJob(row.sessionId) !== null && this.rowMigrationJob(row.sessionId)!.phase !== 'failed' ? 0.58 : 1.0)
    .border({
      width: {
        left: row.indentLevel > 0 ? 1.5 : 0,
        top: this.dragHoverKey === `row:${sec.id}:${row.sessionId}` ? 2 : 0,
      },
      color: this.dragHoverKey === `row:${sec.id}:${row.sessionId}`
        ? this.palette.brandAccent
        : hexWithAlpha(this.palette.ink, 0.14),
    })
    .padding({ left: row.indentLevel > 0 ? 6.5 : 0 })
    .draggable(!row.indentLevel && row.status !== 'archived')
    .onDragStart((): DragItemInfo => {
      this.draggedSession = row.sessionId;
      return { extraInfo: row.sessionId };
    })
    .onDragEnd(() => {
      this.draggedSession = '';
      this.dragHoverKey = '';
      this.dragHoverBlocked = false;
    })
    .onDragEnter(() => {
      if (this.draggedSession.length > 0 && this.draggedSession !== row.sessionId) {
        this.updateDragHover(`row:${sec.id}:${row.sessionId}`);
      }
    })
    .onDragLeave(() => {
      this.clearDragHover(`row:${sec.id}:${row.sessionId}`);
    })
    .onDrop(() => {
      this.dropRow(sec, row.sessionId);
    })
  }

  @Builder
  renderRowStatusMark(row: SessionTreeRowDto) {
    if (row.collapsedMark.length > 0) {
      Row()
        .width(9)
        .height(9)
        .borderRadius(4.5)
        .backgroundColor(this.urgentDotColor(row.collapsedMark))
    } else if (row.status === 'waiting') {
      Row()
        .width(9)
        .height(9)
        .borderRadius(4.5)
        .backgroundColor(this.palette.indicatorOrange)
    } else if (row.status === 'failed' || row.isFailed) {
      Row()
        .width(9)
        .height(9)
        .borderRadius(4.5)
        .backgroundColor(this.palette.danger)
    } else if (row.status === 'unknown') {
      HermeshSymbol({
        name: this.isMachineOffline(row.machineId) ? 'wifi.slash' : 'wifi.exclamationmark',
        sizeVp: 15,
        color: this.isMachineOffline(row.machineId)
          ? this.palette.inkSecondary
          : this.palette.indicatorOrange,
      })
    } else if (row.status === 'running' || row.isActive) {
      RunningWaveDotsView({
        widthVp: row.indentLevel > 0 ? 14 : 16,
        heightVp: row.indentLevel > 0 ? 11 : 12,
        dotSizeVp: row.indentLevel > 0 ? 3.2 : 3.8,
        color: this.palette.brandAccent,
      })
    } else if (row.unread) {
      Row()
        .width(9)
        .height(9)
        .borderRadius(4.5)
        .backgroundColor(this.palette.brandAccent)
    } else if (row.gitMarkKind === 'pr' || row.gitMarkKind === 'branch') {
      Row() {
        SharedGitDeliveryGlyphView({
          state: this.rowGitGlyphState(row),
          sizeVp: 15,
          color: this.rowGitGlyphColor(row),
          isDark: this.palette.isDark,
        })
      }
      .opacity(
        row.status === 'archived'
          ? 0.52
          : this.selectedSessionId === row.sessionId
            ? 0.88
            : 0.74
      )
    }
  }

  @Builder
  renderShowMoreRow(hiddenCount: number, isChild: boolean, onTap: () => void) {
    Button({ type: ButtonType.Normal, stateEffect: true }) {
      Row() {
        Text(L('Show more (%lld)', hiddenCount))
          .fontSize(12.5)
          .fontFeature('"tnum" 1')
          .fontColor(this.palette.inkSecondary)
      }
      .width('100%')
    }
    .borderRadius(0)
    .buttonStyle(ButtonStyleMode.TEXTUAL)
    .backgroundColor(Color.Transparent)
    .width('100%')
    .constraintSize({ minHeight: isChild ? 34 : 36 })
    .border({ width: { left: isChild ? 1.5 : 0 }, color: hexWithAlpha(this.palette.ink, 0.14) })
    .padding({ left: isChild ? 18.5 : 26, right: isChild ? 16 : 26, top: 7, bottom: 7 })
    .onClick(() => {
      onTap();
    })
  }

  @Builder
  renderPersonAvatar(name: string, avatarUrl: string, sizeVp: number) {
    Stack({ alignContent: Alignment.Center }) {
      Row() {
        Text(personInitialText(name))
          .fontSize(Math.max(10, Math.round(sizeVp * 0.48)))
          .fontWeight(FontWeight.Bold)
          .fontColor(this.palette.inkSecondary)
      }
      .width(sizeVp)
      .height(sizeVp)
      .borderRadius(sizeVp / 2)
      .backgroundColor(this.palette.surfaceElevated)
      .border({ width: 0.5, color: this.palette.border })
      .justifyContent(FlexAlign.Center)

      if (avatarUrl.startsWith('https://')) {
        Image(avatarUrl)
          .width(sizeVp)
          .height(sizeVp)
          .borderRadius(sizeVp / 2)
          .objectFit(ImageFit.Cover)
      }
    }
    .width(sizeVp)
    .height(sizeVp)
    .borderRadius(sizeVp / 2)
    .clip(true)
  }

  @Builder
  renderSharedWithMeSection(ov: SharingOverviewDto) {
    Column({ space: 4 }) {
      Text(L('Shared with Me'))
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.palette.inkSecondary)
        .padding({ left: 26, right: 16, top: 14, bottom: 2 })

      ForEach(
        ov.sharedWithMe,
        (item: SharedWithMeItemDto) => {
          Row() {
            Row({ space: 10 }) {
              this.renderPersonAvatar(item.sharerName, item.sharerAvatarUrl, 22)

              Column({ space: 1 }) {
                Text(item.title.length > 0 ? item.title : L('%@’s session', item.sharerName))
                  .fontSize(14.5)
                  .fontWeight(FontWeight.Regular)
                  .fontColor(this.palette.ink)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(this.sharedItemSubtitle(item))
                  .fontSize(11.5)
                  .fontColor(this.palette.inkSecondary)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .constraintSize({ minHeight: 44 })
            .padding({ left: 16, right: 16, top: 7, bottom: 7 })
            .backgroundColor(
              this.selectedSessionId === item.sessionId ? this.palette.surfaceElevated : 'transparent'
            )
            .borderRadius(999)
            .onClick(() => {
              AppStore.instance.openSessionById(item.sessionId, item.machineId, true);
            })
          }
          .width('100%')
          .padding({ left: 10, right: 10 })
        },
        (item: SharedWithMeItemDto) =>
          `shared-${item.shareId}-${item.online}-${item.projectId}-${this.selectedSessionId === item.sessionId}`
      )

      ForEach(
        ov.pendingAccepted,
        (pend: PendingAcceptedShareDto) => {
          Row() {
            Row({ space: 10 }) {
              this.renderPersonAvatar(pend.sharerName, '', 22)

              Column({ space: 1 }) {
                Text(L('%@’s session', pend.sharerName))
                  .fontSize(14.5)
                  .fontColor(this.palette.inkSecondary)
                  .maxLines(1)
                Text(L('Waiting for %@ to confirm', pend.sharerName))
                  .fontSize(11.5)
                  .fontColor(this.palette.inkTertiary)
                  .maxLines(1)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .constraintSize({ minHeight: 44 })
            .padding({ left: 16, right: 16, top: 7, bottom: 7 })
          }
          .width('100%')
          .padding({ left: 10, right: 10 })
        },
        (pend: PendingAcceptedShareDto) => `pend-sh-${pend.offerId}`
      )
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  renderSessionsFooter() {
    Column({ space: 6 }) {
      if (this.world.hasMoreSessions) {
        Button({ type: ButtonType.Normal, stateEffect: true }) {
          Text(this.loadingOlder ? L('Loading earlier sessions…') : L('Load earlier tasks'))
            .fontSize(12.5)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.loadingOlder ? this.palette.inkSecondary : this.palette.brandAccent)
        }
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .backgroundColor(Color.Transparent)
        .borderRadius(8)
        .padding({ left: 8, right: 8, top: 12, bottom: 8 })
        .onClick(() => {
          this.handleLoadOlderSessions();
        })
      } else if (this.drawerSectionCount === 0 && this.world.loaded) {
        Column({ space: 4 }) {
          Text(L('No sessions yet'))
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.inkSecondary)
          Text(L('Give Her something to do. The sessions she sends to agents show up here.'))
            .fontSize(12.5)
            .lineHeight(17)
            .fontColor(this.palette.inkTertiary)
            .textAlign(TextAlign.Center)
        }
        .padding({ left: 28, right: 28, top: 28 })
      } else if (this.drawerSectionCount > 0) {
        Row({ space: 4 }) {
          Text(L('No earlier sessions ·'))
            .fontSize(12)
            .fontColor(this.palette.inkSecondary)
          Button({ type: ButtonType.Normal, stateEffect: true }) {
            Text(this.showArchived ? L('Hide Archived') : L('Show Archived'))
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.brandAccent)
          }
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .backgroundColor(Color.Transparent)
          .borderRadius(6)
          .padding({ left: 4, right: 4, top: 2, bottom: 2 })
          .onClick(() => {
            this.toggleShowArchived();
          })
        }
        .padding({ top: 12, bottom: 8 })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  renderAccountPopupMenu() {
    Column({ space: 2 }) {
      Button({ type: ButtonType.Normal, stateEffect: true }) {
        Row({ space: 10 }) {
          Column({ space: 2 }) {
            Text(L('Usage and Limits'))
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.ink)
            if (lowestAgentLimitSubtitle().length > 0) {
              Text(lowestAgentLimitSubtitle())
                .fontSize(11.5)
                .fontFeature('"tnum" 1')
                .fontColor(this.palette.indicatorOrange)
            }
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          HermeshSymbol({
            name: 'chart.bar',
            sizeVp: 17,
            color: this.palette.inkSecondary,
          })
        }
        .width('100%')
      }
      .borderRadius(0)
      .buttonStyle(ButtonStyleMode.TEXTUAL)
      .backgroundColor(Color.Transparent)
      .width('100%')
      .padding({ left: 14, right: 14, top: 11, bottom: 11 })
      .onClick(() => {
        this.openUsageLimitsSheet();
      })

      Divider().strokeWidth(0.5).color(this.palette.border)

      Button({ type: ButtonType.Normal, stateEffect: true }) {
        Row({ space: 10 }) {
          Column({ space: 2 }) {
            Text(L('Settings'))
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.ink)
            Text(accountSubtitleLine(this.world))
              .fontSize(11.5)
              .fontColor(this.palette.inkSecondary)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          HermeshSymbol({
            name: 'gearshape',
            sizeVp: 17,
            color: this.palette.inkSecondary,
          })
        }
        .width('100%')
      }
      .borderRadius(0)
      .buttonStyle(ButtonStyleMode.TEXTUAL)
      .backgroundColor(Color.Transparent)
      .width('100%')
      .padding({ left: 14, right: 14, top: 11, bottom: 11 })
      .onClick(() => {
        this.accountMenuOpen = false;
        AppStore.instance.openAccountSettings();
      })
    }
    .width(236)
    .borderRadius(16)
    .border({ width: 0.5, color: this.palette.border })
    .clip(true)
  }

  private handleRowActionSpecTap(id: string): void {
    const row = this.actionMenuRow;
    if (!row) return;
    this.actionMenuRow = null;
    if (id === 'pin') this.toggleRowPin(row);
    else if (id === 'rename') this.openRenameDialog(row);
    else if (id === 'archive') this.handleArchiveRequest(row);
    else if (id === 'delete') this.requestDeleteFromActionMenu(row);
    else if (id === 'interrupt') {
      AppStore.instance.getEngine()?.interruptSession(row.machineId, row.sessionId)
        .catch((err: Error) => AppStore.instance.showToast(err.message));
    } else {
      const isMig = id === 'migrate' || id.startsWith('migrate:');
      const targetMachineId = id.startsWith('migrate:') ? id.slice('migrate:'.length) : '';
      const kind = isMig ? 'MigrateSession' : id === 'share' ? 'Publish' : 'Share';
      const entry = createSheetEntry(kind, row.sessionId, isMig ? targetMachineId : row.machineId);
      entry.sessionId = row.sessionId;
      AppStore.instance.drawerOpen = false;
      AppStore.instance.openSheet(entry);
    }
  }

  @Builder
  renderDrawerRenameSheet() {
    if (this.renameModalRow !== null) {
      Column({ space: 12 }) {
        Text(L('Rename Session'))
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.palette.ink)
          .width('100%')

        TextInput({ text: this.renameDraftTitle, placeholder: L('Session title') })
          .defaultFocus(true)
          .width('100%')
          .height(40)
          .fontSize(14)
          .fontColor(this.palette.ink)
          .backgroundColor(this.palette.surfaceElevated)
          .borderRadius(10)
          .border({ width: 0.5, color: this.palette.border })
          .onChange((val: string) => {
            this.renameDraftTitle = val;
          })
          .onSubmit(() => {
            this.submitRenameRow();
          })

        Row({ space: 8 }) {
          Button(L('Cancel'))
            .layoutWeight(1)
            .height(38)
            .fontSize(13.5)
            .buttonStyle(ButtonStyleMode.NORMAL)
            .backgroundColor(this.palette.surfaceElevated)
            .fontColor(this.palette.inkSecondary)
            .borderRadius(10)
            .onClick(() => {
              this.renameModalRow = null;
            })

          Button(L('Rename'))
            .layoutWeight(1)
            .height(38)
            .fontSize(13.5)
            .fontWeight(FontWeight.Bold)
            .enabled(this.renameDraftTitle.trim().length > 0 && this.renameModalRow.sessionId.length > 0)
            .buttonStyle(ButtonStyleMode.EMPHASIZED)
            .backgroundColor(this.palette.brandAccent)
            .fontColor($r('app.color.fixed_light_content'))
            .borderRadius(10)
            .onClick(() => {
              this.submitRenameRow();
            })
        }
        .width('100%')
      }
      .width('100%')
      .constraintSize({ maxWidth: 340 })
      .padding(18)
    }
  }

  @Builder
  renderDrawerDeleteConfirmModal(row: SessionTreeRowDto) {
    NativeConfirmDialogHost({
      title: row.isChannelPlace
        ? L('Clear the conversation in “%@”?', row.title)
        : L('Delete “%@”?', row.title),
      message: sessionDeleteMessage(row),
      confirmLabel: row.isChannelPlace ? L('Clear Conversation') : L('Delete'),
      destructive: true,
      cancelLabel: L('Cancel'),
      palette: this.palette,
      onConfirm: () => {
        this.confirmDeleteSession(row);
      },
      onCancel: () => {
        this.deleteConfirmRow = null;
      },
    })
  }
}

// ============================================================================
// 2. CompactRailView (74vp vertical rail for 600..721vp or collapsed wide)
// ============================================================================

@Component
export struct CompactRailView {
  @Prop world: WorldSnapshotDto = AppStore.instance.world;
  @Prop palette: HermeshPalette = LIGHT_PALETTE;

  @State rootName: string = AppStore.instance.root;
  @State routeDepth: number = AppStore.instance.routeStack.length;
  @State selectedSessionId: string = AppStore.instance.selectedSessionId;
  @State herUnreadCount: number = computeHerUnreadCount();
  @State attentionCount: number = AppStore.instance.attentionCount();
  @State topInsetVp: number = AppStore.instance.topInsetVp;
  @State bottomInsetVp: number = AppStore.instance.workspaceBottomVp;
  @State accountMenuOpen: boolean = false;
  @State pickerAgentKey: string = '';

  private unsubscribeStore: (() => void) | null = null;

  aboutToAppear(): void {
    this.syncFromStore();
    this.unsubscribeStore = AppStore.instance.subscribe(() => {
      this.syncFromStore();
    });
  }

  aboutToDisappear(): void {
    if (this.unsubscribeStore !== null) {
      this.unsubscribeStore();
      this.unsubscribeStore = null;
    }
  }

  private railBgHex(): string {
    return this.palette.sidebar;
  }

  private popoverBgHex(): string {
    return this.palette.menu;
  }

  private openSearchSheet(): void {
    const sheet: AppSheetEntry = createSheetEntry('Search');
    AppStore.instance.openSheet(sheet);
  }

  private openUsageLimitsSheet(): void {
    this.accountMenuOpen = false;
    const sheet: AppSheetEntry = createSheetEntry('UsageLimits');
    AppStore.instance.openSheet(sheet);
  }

  private syncFromStore(): void {
    const s: AppStore = AppStore.instance;
    this.rootName = s.root;
    this.routeDepth = s.routeStack.length;
    this.selectedSessionId = s.selectedSessionId;
    this.herUnreadCount = computeHerUnreadCount();
    this.attentionCount = s.attentionCount();
    this.topInsetVp = s.topInsetVp;
    this.bottomInsetVp = s.workspaceBottomVp;
  }

  private handleExpandSidebar(): void {
    if (AppStore.instance.sidebarFits()) {
      AppStore.instance.setMenuRail(false);
    } else {
      AppStore.instance.setDrawerOpen(true);
    }
  }

  private railUrgencyRank(s: SessionCardDto): number {
    if (s.status === 'failed') return 1;
    if (s.status === 'waiting' || s.needsAttention) return 0;
    if (s.status === 'running') return 2;
    return 3;
  }

  private railSessionStatusSubtitle(s: SessionCardDto): string {
    if (s.status === 'waiting') return sessionsL('Waiting for you');
    if (s.status === 'failed') return L('Failed');
    if (s.status === 'running') return sessionsL('Running');
    if (s.status === 'paused') return sessionsL('Queue paused');
    if (s.status === 'idle') return sessionsL('Idle');
    if (s.status === 'archived') return sessionsL('Archived');
    return '';
  }

  private activeAgentGroups(): Array<ActiveAgentRailGroup> {
    const mapKeys: Array<string> = [];
    const byAgent: Map<string, Array<SessionCardDto>> = new Map<string, Array<SessionCardDto>>();
    for (let i: number = 0; i < this.world.sessions.length; i++) {
      const s: SessionCardDto = this.world.sessions[i];
      if (s.status === 'archived') continue;
      const activeOrAttn: boolean =
        s.status === 'running' || s.status === 'waiting' || s.status === 'failed' || s.needsAttention;
      if (!activeOrAttn) continue;
      const ag: string = s.isHer ? 'her' : s.agent;
      let bucket: Array<SessionCardDto> | undefined = byAgent.get(ag);
      if (bucket === undefined) {
        bucket = [];
        byAgent.set(ag, bucket);
        mapKeys.push(ag);
      }
      bucket.push(s);
    }

    const groups: Array<ActiveAgentRailGroup> = [];
    for (let i: number = 0; i < mapKeys.length; i++) {
      const ag: string = mapKeys[i];
      const list: Array<SessionCardDto> = (byAgent.get(ag) ?? []).slice().sort(
        (a: SessionCardDto, b: SessionCardDto) => {
          const rankDiff: number = this.railUrgencyRank(a) - this.railUrgencyRank(b);
          if (rankDiff !== 0) return rankDiff;
          return b.updatedAtSec - a.updatedAtSec;
        }
      );
      let hasWaiting: boolean = false;
      let hasFailed: boolean = false;
      let hasRunning: boolean = false;
      let isSelected: boolean = false;
      for (let j: number = 0; j < list.length; j++) {
        const rank: number = this.railUrgencyRank(list[j]);
        if (rank === 0) hasWaiting = true;
        else if (rank === 1) hasFailed = true;
        else if (rank === 2) hasRunning = true;
        if (list[j].sessionId === this.selectedSessionId) isSelected = true;
      }
      const g: ActiveAgentRailGroup = {
        agent: ag,
        title: ag === 'her' ? 'Her' : codingAgentTitle(ag),
        monogram: monogramForAgent(ag),
        hasWaiting: hasWaiting,
        hasFailed: hasFailed,
        hasRunning: hasRunning,
        isSelected: isSelected,
        sessions: list,
      };
      groups.push(g);
    }

    groups.sort((a: ActiveAgentRailGroup, b: ActiveAgentRailGroup) => {
      const rankA: number = this.railUrgencyRank(a.sessions[0]);
      const rankB: number = this.railUrgencyRank(b.sessions[0]);
      if (rankA !== rankB) return rankA - rankB;
      return b.sessions[0].updatedAtSec - a.sessions[0].updatedAtSec;
    });
    return groups;
  }

  private pickedAgentGroup(): ActiveAgentRailGroup | null {
    if (this.pickerAgentKey.length === 0) {
      return null;
    }
    const groups: Array<ActiveAgentRailGroup> = this.activeAgentGroups();
    for (let i: number = 0; i < groups.length; i++) {
      if (groups[i].agent === this.pickerAgentKey) {
        return groups[i];
      }
    }
    return null;
  }

  private agentGroupDotColor(g: ActiveAgentRailGroup): string {
    // Only show indicatorOrange dot for waiting or danger dot for failed (no green dot on running)
    if (g.hasWaiting) return this.palette.indicatorOrange;
    if (g.hasFailed) return this.palette.danger;
    return '';
  }

  private isAgentGroupOrbiting(g: ActiveAgentRailGroup): boolean {
    return !g.hasWaiting && !g.hasFailed && g.hasRunning;
  }

  build() {
    Column() {
      Scroll() {
        Column({ space: 6 }) {
          // Expand sidebar button
          Row() {
            Button({ type: ButtonType.Normal, stateEffect: true }) {
              HermeshSymbol({
                name: 'sidebar.left',
                sizeVp: 19,
                color: this.palette.ink,
              })
            }
            .padding(0)
            .width(48)
            .height(48)
            .borderRadius(14)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .backgroundColor(Color.Transparent)
            .accessibilityText(L('Menu'))
            .onClick(() => {
              AppStore.instance.dismissKeyboard();
              this.handleExpandSidebar();
            })
          }
          .width(74)
          .height(48)
          .justifyContent(FlexAlign.Center)
          .margin({ bottom: 4 })

          // New Session place
          Stack({ alignContent: Alignment.Center }) {
            if (this.rootName === 'NewSession' && this.routeDepth === 0) {
              Row() {
                Row()
                  .width(3)
                  .height(20)
                  .borderRadius(1.5)
                  .backgroundColor(this.palette.brandAccent)
                Blank()
              }
              .width('100%')
            }
            Button({ type: ButtonType.Normal, stateEffect: true }) {
              HermeshSymbol({
                name: 'plus',
                sizeVp: 19,
                color: this.palette.ink,
              })
            }
            .padding(0)
            .width(48)
            .height(48)
            .borderRadius(14)
            .buttonStyle(ButtonStyleMode.NORMAL)
            .backgroundColor(
              this.rootName === 'NewSession' && this.routeDepth === 0
                ? this.palette.surfaceElevated
                : Color.Transparent
            )
            .accessibilityText(L('New'))
            .accessibilitySelected(this.rootName === 'NewSession' && this.routeDepth === 0)
            .onClick(() => {
              AppStore.instance.dismissKeyboard();
              AppStore.instance.openRoot('NewSession');
            })
          }
          .width(74)
          .height(48)

          // Her place (HerSmallCatView + brandAccent unread badge or hollow off dot)
          Stack({ alignContent: Alignment.Center }) {
            if (this.rootName === 'Her' && this.routeDepth === 0) {
              Row() {
                Row()
                  .width(3)
                  .height(20)
                  .borderRadius(1.5)
                  .backgroundColor(this.palette.brandAccent)
                Blank()
              }
              .width('100%')
            }
            Stack({ alignContent: Alignment.TopEnd }) {
              Badge({
                value: '',
                position: BadgePosition.RightTop,
                style: {
                  badgeSize: hasAnyHerMachine(this.world) && this.herUnreadCount > 0 ? 9 : 0,
                  badgeColor: this.palette.brandAccent,
                },
              }) {
                Button({ type: ButtonType.Normal, stateEffect: true }) {
                  HerSmallCatView({ sizeVp: 20, strokeHex: this.palette.ink })
                }
                .padding(0)
                .width(48)
                .height(48)
                .borderRadius(14)
                .buttonStyle(ButtonStyleMode.NORMAL)
                .backgroundColor(
                  this.rootName === 'Her' && this.routeDepth === 0
                    ? this.palette.surfaceElevated
                    : Color.Transparent
                )
                .accessibilityText('Her')
                .accessibilitySelected(this.rootName === 'Her' && this.routeDepth === 0)
                .onClick(() => {
                  AppStore.instance.dismissKeyboard();
                  AppStore.instance.openRoot('Her');
                })
              }

              if (!hasAnyHerMachine(this.world)) {
                Row()
                  .width(9)
                  .height(9)
                  .borderRadius(4.5)
                  .border({ width: 1.5, color: this.palette.inkTertiary })
                  .margin({ top: 4, right: 4 })
                  .hitTestBehavior(HitTestMode.None)
              }
            }
            .width(48)
            .height(48)
          }
          .width(74)
          .height(48)

          // Overview place (gauge icon + indicatorOrange attention badge)
          Stack({ alignContent: Alignment.Center }) {
            if (this.rootName === 'Overview' && this.routeDepth === 0) {
              Row() {
                Row()
                  .width(3)
                  .height(20)
                  .borderRadius(1.5)
                  .backgroundColor(this.palette.brandAccent)
                Blank()
              }
              .width('100%')
            }
            Badge({
              value: '',
              position: BadgePosition.RightTop,
              style: {
                badgeSize: this.attentionCount > 0 ? 9 : 0,
                badgeColor: this.palette.indicatorOrange,
              },
            }) {
              Button({ type: ButtonType.Normal, stateEffect: true }) {
                HermeshSymbol({
                  name: 'gauge',
                  sizeVp: 19,
                  color: this.palette.ink,
                })
              }
              .padding(0)
              .width(48)
              .height(48)
              .borderRadius(14)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .backgroundColor(
                this.rootName === 'Overview' && this.routeDepth === 0
                  ? this.palette.surfaceElevated
                  : Color.Transparent
              )
              .accessibilityText(L('Overview'))
              .accessibilitySelected(this.rootName === 'Overview' && this.routeDepth === 0)
              .onClick(() => {
                AppStore.instance.dismissKeyboard();
                AppStore.instance.openRoot('Overview');
              })
            }
          }
          .width(74)
          .height(48)

          // Search button
          Row() {
            Button({ type: ButtonType.Normal, stateEffect: true }) {
              HermeshSymbol({
                name: 'magnifyingglass',
                sizeVp: 18,
                color: this.palette.ink,
              })
            }
            .padding(0)
            .width(48)
            .height(48)
            .borderRadius(14)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .backgroundColor(Color.Transparent)
            .accessibilityText(L('Search'))
            .onClick(() => {
              AppStore.instance.dismissKeyboard();
              this.openSearchSheet();
            })
          }
          .width(74)
          .height(48)
          .justifyContent(FlexAlign.Center)

          // Active coding agent tiles with full-bleed 24x24 AgentLogoView & tight 27x27 brandAccent ring
          if (this.activeAgentGroups().length > 0) {
            Divider()
              .width(28)
              .strokeWidth(1)
              .color(this.palette.border)
              .margin({ top: 4, bottom: 4 })

            ForEach(
              this.activeAgentGroups(),
              (g: ActiveAgentRailGroup) => {
                this.renderActiveAgentRailTile(g)
              },
              (g: ActiveAgentRailGroup) =>
                `rail-ag-${g.agent}-${g.sessions.length}-${g.hasWaiting}-${g.hasFailed}-${g.hasRunning}-${g.isSelected}-${this.pickerAgentKey === g.agent}`
            )
          }
        }
        .width('100%')
        .padding({ top: this.topInsetVp + 8, bottom: 12 })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .layoutWeight(1)
      .align(Alignment.Top)
      .scrollBar(BarState.Off)

      // Pinned bottom 44x44 Account avatar button with unclipped root-overlay popover & outside-tap dismiss
      Button({ type: ButtonType.Circle, stateEffect: true }) {
        AccountAvatarBadgeView({ world: this.world, sizeVp: 44, palette: this.palette })
      }
      .padding(0)
      .width(44)
      .height(44)
      .buttonStyle(ButtonStyleMode.TEXTUAL)
      .backgroundColor(Color.Transparent)
      .accessibilityText(L('Settings'))
      .margin({ top: 6, bottom: Math.max(10, this.bottomInsetVp) })
      .onClick(() => {
        AppStore.instance.dismissKeyboard();
        this.pickerAgentKey = '';
        this.accountMenuOpen = !this.accountMenuOpen;
      })
      .bindPopup(this.accountMenuOpen, {
        builder: () => {
          this.renderRailAccountPopover();
        },
        placement: Placement.RightBottom,
        popupColor: this.popoverBgHex(),
        backgroundBlurStyle: BlurStyle.NONE,
        enableArrow: false,
        mask: true,
        autoCancel: true,
        radius: 16,
        targetSpace: 8,
        shadow: this.palette.isDark
          ? { radius: 0, color: Color.Transparent, offsetX: 0, offsetY: 0 }
          : {
              radius: 20,
              color: 'rgba(0, 0, 0, 0.20)',
              offsetX: 0,
              offsetY: 6,
            },
        onStateChange: (e) => {
          if (!e.isVisible && this.accountMenuOpen) {
            this.accountMenuOpen = false;
          }
        },
      })
    }
    .width(74)
    .height('100%')
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(this.railBgHex())
  }

  @Builder
  renderActiveAgentRailTile(g: ActiveAgentRailGroup) {
    Stack({ alignContent: Alignment.Center }) {
      if (g.isSelected) {
        Row() {
          Row()
            .width(3)
            .height(20)
            .borderRadius(1.5)
            .backgroundColor(this.palette.brandAccent)
          Blank()
        }
        .width('100%')
      }

      Badge({
        value: '',
        position: BadgePosition.RightTop,
        style: {
          badgeSize: this.agentGroupDotColor(g).length > 0 ? 9 : 0,
          badgeColor: this.agentGroupDotColor(g).length > 0 ? this.agentGroupDotColor(g) : this.palette.brandAccent,
        },
      }) {
        Button({ type: ButtonType.Normal, stateEffect: true }) {
          AgentLogoView({
            agentId: g.agent,
            sizeVp: 24,
            isDark: this.palette.isDark,
            running: this.isAgentGroupOrbiting(g),
          })
        }
        .padding(0)
        .width(48)
        .height(48)
        .borderRadius(14)
        .buttonStyle(ButtonStyleMode.NORMAL)
        .backgroundColor(g.isSelected ? this.palette.surfaceElevated : Color.Transparent)
        .accessibilitySelected(g.isSelected)
        .onClick(() => {
          AppStore.instance.dismissKeyboard();
          this.accountMenuOpen = false;
          if (g.sessions.length === 1) {
            this.pickerAgentKey = '';
            AppStore.instance.openSession(g.sessions[0]);
          } else {
            this.pickerAgentKey = this.pickerAgentKey === g.agent ? '' : g.agent;
          }
        })
      }
    }
    .width(74)
    .height(48)
    .bindPopup(this.pickerAgentKey === g.agent && g.sessions.length > 1, {
      builder: () => {
        this.renderAgentGroupPopover();
      },
      placement: Placement.RightTop,
      popupColor: this.popoverBgHex(),
      backgroundBlurStyle: BlurStyle.NONE,
      enableArrow: false,
      mask: true,
      autoCancel: true,
      radius: 16,
      targetSpace: 8,
      shadow: this.palette.isDark
        ? { radius: 0, color: Color.Transparent, offsetX: 0, offsetY: 0 }
        : {
            radius: 20,
            color: 'rgba(0, 0, 0, 0.20)',
            offsetX: 0,
            offsetY: 6,
          },
      onStateChange: (e) => {
        if (!e.isVisible && this.pickerAgentKey === g.agent) {
          this.pickerAgentKey = '';
        }
      },
    })
  }

  @Builder
  renderAgentGroupPopover() {
    if (this.pickedAgentGroup() !== null) {
      Column({ space: 4 }) {
        Text(this.pickedAgentGroup()!.title)
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.palette.inkSecondary)
          .padding({ left: 10, right: 10, top: 6, bottom: 2 })

        ForEach(
          this.pickedAgentGroup()!.sessions,
          (s: SessionCardDto) => {
            Button({ type: ButtonType.Normal, stateEffect: true }) {
              Row({ space: 8 }) {
                Row()
                  .width(7)
                  .height(7)
                  .borderRadius(3.5)
                  .backgroundColor(
                    s.status === 'waiting'
                      ? this.palette.indicatorOrange
                      : s.status === 'failed'
                        ? this.palette.danger
                        : this.palette.brandAccent
                  )
                Column({ space: 1 }) {
                  Text(s.title)
                    .fontSize(13.5)
                    .fontColor(this.palette.ink)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  if (this.railSessionStatusSubtitle(s).length > 0) {
                    Text(this.railSessionStatusSubtitle(s))
                      .fontSize(11)
                      .fontColor(this.palette.inkSecondary)
                      .maxLines(1)
                  }
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')
            }
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .backgroundColor(Color.Transparent)
            .width('100%')
            .padding({ left: 10, right: 10, top: 8, bottom: 8 })
            .borderRadius(10)
            .onClick(() => {
              AppStore.instance.dismissKeyboard();
              this.pickerAgentKey = '';
              AppStore.instance.openSession(s);
            })
          },
          (s: SessionCardDto) =>
            `rail-pick-${s.sessionId}-${s.status}-${s.title}-${s.updatedAtSec}-${this.palette.isDark}`
        )
      }
      .width(224)
      .padding(6)
      .border({ width: 0.5, color: this.palette.border })
      .borderRadius(16)
    }
  }

  @Builder
  renderRailAccountPopover() {
    Column({ space: 2 }) {
      Button({ type: ButtonType.Normal, stateEffect: true }) {
        Row({ space: 10 }) {
          Column({ space: 2 }) {
            Text(L('Usage and Limits'))
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.ink)
            if (lowestAgentLimitSubtitle().length > 0) {
              Text(lowestAgentLimitSubtitle())
                .fontSize(11.5)
                .fontFeature('"tnum" 1')
                .fontColor(this.palette.indicatorOrange)
            }
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          HermeshSymbol({
            name: 'chart.bar',
            sizeVp: 17,
            color: this.palette.inkSecondary,
          })
        }
        .width('100%')
      }
      .borderRadius(0)
      .buttonStyle(ButtonStyleMode.TEXTUAL)
      .backgroundColor(Color.Transparent)
      .width('100%')
      .padding({ left: 14, right: 14, top: 11, bottom: 11 })
      .onClick(() => {
        AppStore.instance.dismissKeyboard();
        this.openUsageLimitsSheet();
      })

      Divider().strokeWidth(0.5).color(this.palette.border)

      Button({ type: ButtonType.Normal, stateEffect: true }) {
        Row({ space: 10 }) {
          Column({ space: 2 }) {
            Text(L('Settings'))
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.ink)
            Text(accountSubtitleLine(this.world))
              .fontSize(11.5)
              .fontColor(this.palette.inkSecondary)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          HermeshSymbol({
            name: 'gearshape',
            sizeVp: 17,
            color: this.palette.inkSecondary,
          })
        }
        .width('100%')
      }
      .borderRadius(0)
      .buttonStyle(ButtonStyleMode.TEXTUAL)
      .backgroundColor(Color.Transparent)
      .width('100%')
      .padding({ left: 14, right: 14, top: 11, bottom: 11 })
      .onClick(() => {
        AppStore.instance.dismissKeyboard();
        this.accountMenuOpen = false;
        AppStore.instance.openAccountSettings();
      })
    }
    .width(232)
    .border({ width: 0.5, color: this.palette.border })
    .borderRadius(16)
    .clip(true)
  }
}

// ============================================================================
// 3. OverviewPane
// ============================================================================

@Component
export struct OverviewPane {
  @Prop @Watch('onWorldPropChanged') world: WorldSnapshotDto = AppStore.instance.world;
  @Prop isDemo: boolean = false;
  @Prop palette: HermeshPalette = LIGHT_PALETTE;

  @State syncText: string = AppStore.instance.syncText;
  @State syncOffline: boolean = AppStore.instance.syncOffline;
  @State guideState: string = AppStore.instance.guideState;
  @State hideMenuButton: boolean =
    AppStore.instance.isSidebarExpanded() || AppStore.instance.isRailVisible();
  @State attentionCount: number = AppStore.instance.attentionCount();
  @State topInsetVp: number = AppStore.instance.topInsetVp;
  @State bottomInsetVp: number = AppStore.instance.workspaceBottomVp;
  @State notificationsAllowed: boolean = true;

  syncDrawerGesture(): void {
    AppStore.instance.deckIndex = this.deckIndex;
  }

  @State @Watch('syncDrawerGesture') deckIndex: number = 0;
  @State deckFrontId: string = '';
  @State linkMapDip: boolean = false;
  @State answeringNeedId: string = '';

  @State pickedNodeId: string = '';
  @State linkMapWidthVp: number = 340;
  @State storeRev: number = 0;
  @State runningTeam: SessionCardDto[] = [];
  @State finishedTeam: SessionCardDto[] = [];
  @State nowEpochSec: number = Math.floor(Date.now() / 1000);
  @State private isVisibleNow: boolean = false;

  private clockIntervalId: number = -1;
  private deckDipTimer: number = -1;
  private lastNeedIds: Array<string> = [];
  private unsubscribeStore: (() => void) | null = null;

  aboutToAppear(): void {
    this.isVisibleNow = true;
    this.refreshTeam();
    this.syncStoreFields();
    this.refreshNotificationStatus();
    this.unsubscribeStore = AppStore.instance.subscribe(() => {
      this.syncStoreFields();
    });
    this.startLiveTimers();
  }

  aboutToDisappear(): void {
    AppStore.instance.deckIndex = 0;
    this.isVisibleNow = false;
    if (this.unsubscribeStore !== null) {
      this.unsubscribeStore();
      this.unsubscribeStore = null;
    }
    if (this.clockIntervalId >= 0) {
      clearInterval(this.clockIntervalId);
      this.clockIntervalId = -1;
    }
    if (this.deckDipTimer >= 0) {
      clearTimeout(this.deckDipTimer);
      this.deckDipTimer = -1;
    }
  }

  onWorldPropChanged(): void {
    this.refreshTeam();
    this.storeRev += 1;
    this.clampDeckAndPickedNode();
  }

  private refreshNotificationStatus(): void {
    if (this.isDemo) {
      this.notificationsAllowed = true;
      return;
    }
    try {
      notificationManager
        .isNotificationEnabled()
        .then((enabled: boolean) => {
          if (this.notificationsAllowed !== enabled) {
            this.notificationsAllowed = enabled;
            this.storeRev += 1;
            this.clampDeckAndPickedNode();
          }
        })
        .catch(() => {
          // Keep default true on headless/unsupported environment
        });
    } catch {
      // Keep default true on headless/unsupported environment
    }
  }

  private syncStoreFields(): void {
    const s: AppStore = AppStore.instance;
    this.syncText = s.syncText;
    this.syncOffline = s.syncOffline;
    this.guideState = s.guideState;
    this.hideMenuButton = s.isSidebarExpanded() || s.isRailVisible();
    this.attentionCount = s.attentionCount();
    this.topInsetVp = s.topInsetVp;
    this.bottomInsetVp = s.workspaceBottomVp;
    this.storeRev += 1;
    this.clampDeckAndPickedNode();
  }

  private hasRunningSessionsNow(): boolean {
    for (let i: number = 0; i < this.world.sessions.length; i++) {
      const s: SessionCardDto = this.world.sessions[i];
      if (s.status === 'running' && !s.needsAttention) {
        return true;
      }
    }
    return false;
  }

  private isLiveAwake(): boolean {
    const s = AppStore.instance;
    return (
      this.isVisibleNow &&
      !s.isBackgrounded &&
      !s.drawerOpen &&
      !s.accountSheetOpen &&
      s.activeSheet === null &&
      s.routeStack.length === 0 &&
      s.activeScreen === null
    );
  }

  private startLiveTimers(): void {
    if (this.clockIntervalId < 0) {
      this.clockIntervalId = setInterval(() => {
        if (this.isLiveAwake() && this.hasRunningSessionsNow()) {
          this.nowEpochSec = Math.floor(Date.now() / 1000);
        }
      }, 1000);
    }
  }

  private clampDeckAndPickedNode(): void {
    this.reconcileNeedsDeck();
    if (this.pickedNodeId.length > 0) {
      const map: LinkMapDto = this.currentLinkMap();
      if (map.pickedNodeId.length === 0) {
        this.pickedNodeId = '';
      }
    }
  }

  private reconcileNeedsDeck(): void {
    const needs: Array<NeedCardDto> = this.overviewNeeds();
    const ids: Array<string> = [];
    for (let i = 0; i < needs.length; i++) ids.push(needs[i].id);
    const before: Array<string> = this.lastNeedIds;
    let changed: boolean = ids.length !== before.length;
    if (!changed) {
      for (let i = 0; i < ids.length; i++) {
        if (ids[i] !== before[i]) {
          changed = true;
          break;
        }
      }
    }
    if (!changed) return;
    this.lastNeedIds = ids;
    const arrived: NeedCardDto | null = arrivedNeed(needs, before);
    if (arrived !== null) {
      this.selectDeckFront(arrived.id, -1);
      return;
    }
    const idx: number = deckFrontIndex(needs, this.deckFrontId, this.deckIndex);
    const nextId: string = needs.length > 0 && idx >= 0 && idx < needs.length ? needs[idx].id : '';
    this.selectDeckFront(nextId, idx);
  }

  private selectDeckFront(id: string, fallbackIndex: number = -1): void {
    const needs: Array<NeedCardDto> = this.overviewNeeds();
    let idx: number = -1;
    if (id.length > 0) {
      for (let i = 0; i < needs.length; i++) {
        if (needs[i].id === id) {
          idx = i;
          break;
        }
      }
    }
    if (idx < 0 && needs.length > 0) {
      idx = fallbackIndex >= 0 ? Math.max(0, Math.min(fallbackIndex, needs.length - 1)) : 0;
    }
    if (needs.length === 0) idx = 0;
    const nextId: string =
      needs.length > 0 && idx >= 0 && idx < needs.length ? needs[idx].id : '';
    const prevId: string = this.deckFrontId;
    this.deckIndex = idx;
    this.deckFrontId = nextId;
    if (prevId.length > 0 && nextId.length > 0 && prevId !== nextId) {
      this.triggerLinkMapDip();
    }
  }

  private triggerLinkMapDip(): void {
    this.linkMapDip = true;
    if (this.deckDipTimer >= 0) clearTimeout(this.deckDipTimer);
    this.deckDipTimer = setTimeout(() => {
      this.deckDipTimer = -1;
      this.linkMapDip = false;
    }, 900);
  }

  private currentDeckNeed(): NeedCardDto | null {
    const needs: Array<NeedCardDto> = this.overviewNeeds();
    for (let i = 0; i < needs.length; i++) {
      if (needs[i].id === this.deckFrontId) return needs[i];
    }
    return needs.length > 0 ? needs[0] : null;
  }

  private machineConnectionStateForRawId(machineId: string): string {
    for (let i = 0; i < this.world.machines.length; i++) {
      if (this.world.machines[i].machineId === machineId) {
        return AppStore.instance.environmentConnection(this.world.machines[i]).state;
      }
    }
    return 'offline';
  }

  private overviewNeeds(): Array<NeedCardDto> {
    const _rev: number =
      this.storeRev +
      this.world.sessions.length +
      this.world.machines.length +
      this.world.pairings.length +
      this.world.workVersion;
    if (_rev < 0) {
      return [];
    }
    const eng = AppStore.instance.getEngine();
    if (eng === null) {
      return [];
    }
    const opts: OverviewNeedsOptionsDto = {
      guideState: this.guideState,
      notificationsAllowed: this.notificationsAllowed,
      hideSecondDevice: AppStore.instance.getBoolPref('hideSecondDevice', false),
      isDemo: this.isDemo,
      onlyInUseTold: AppStore.instance.getBoolPref('notificationPrefs.onlyInUseTold', false),
      onlyInUseEnabled: AppStore.instance.getNotificationPrefs().onlyInUse,
      deviceLabel: AppStore.instance.wideLayout ? 'Tablet' : 'Phone',
    };
    const raw: Array<NeedCardDto> = eng.getOverviewNeeds(opts);
    const out: Array<NeedCardDto> = [];
    for (let i: number = 0; i < raw.length; i++) {
      const c: NeedCardDto = raw[i];
      if (
        c.kind === 'pairing' &&
        c.pairingCode.length > 0 &&
        AppStore.instance.isPairingDismissed(c.pairingCode)
      ) {
        continue;
      }
      out.push(c);
    }
    return out;
  }

  private refreshTeam(): void {
    const eng = AppStore.instance.getEngine();
    this.runningTeam = eng?.overviewSessions(true) ?? [];
    this.finishedTeam = eng?.overviewSessions(false) ?? [];
  }

  private runningSessionRows(): Array<SessionGridRowPair> {
    const list: Array<SessionCardDto> = this.runningTeam;
    const rows: Array<SessionGridRowPair> = [];
    if (list.length === 1) {
      const single: SessionGridRowPair = {
        key: `alone-${list[0].sessionId}`,
        first: list[0],
        second: null,
      };
      rows.push(single);
      return rows;
    }
    for (let i: number = 0; i < list.length; i += 2) {
      const secondId: string = i + 1 < list.length ? list[i + 1].sessionId : 'none';
      const pair: SessionGridRowPair = {
        key: `pair-${list[i].sessionId}-${secondId}`,
        first: list[i],
        second: i + 1 < list.length ? list[i + 1] : null,
      };
      rows.push(pair);
    }
    return rows;
  }

  private runningElapsedLabel(s: SessionCardDto): string {
    if (s.turnStartedAtSec <= 0) {
      return '';
    }
    return formatTimerClock(Math.max(0, this.nowEpochSec - s.turnStartedAtSec));
  }

  private hasZeroSessionsYet(): boolean {
    if (this.world.machines.length === 0) {
      return false;
    }
    for (let i: number = 0; i < this.world.sessions.length; i++) {
      if (this.world.sessions[i].status !== 'archived') {
        return false;
      }
    }
    return true;
  }

  private currentLinkMap(): LinkMapDto {
    const _rev: number =
      this.storeRev +
      this.world.machines.length +
      this.world.clients.length +
      this.world.sessions.length;
    const eng = AppStore.instance.getEngine();
    if (eng === null || _rev < 0) {
      const emptyMap: LinkMapDto = {
        widthVp: this.linkMapWidthVp,
        heightVp: 132,
        hubX: this.linkMapWidthVp / 2,
        hubY: 56,
        hubRadius: 25,
        anyAtWork: false,
        pickedNodeId: '',
        pickedNodeTitle: '',
        senders: [],
        environments: [],
        nodes: [],
        edges: [],
        filteredSessionIds: [],
      };
      return emptyMap;
    }
    const focus: NeedLinkFocusDto = eng.getNeedLinkFocus(this.currentDeckNeed());
    return eng.getLinkMap(this.linkMapWidthVp, this.pickedNodeId, focus, this.linkMapDip);
  }

  private sessionsThroughPickedNode(map: LinkMapDto): Array<SessionCardDto> {
    const out: Array<SessionCardDto> = [];
    for (let i: number = 0; i < map.filteredSessionIds.length; i++) {
      const id: string = map.filteredSessionIds[i];
      for (let j: number = 0; j < this.world.sessions.length; j++) {
        if (this.world.sessions[j].sessionId === id) {
          out.push(this.world.sessions[j]);
          break;
        }
      }
    }
    return out;
  }

  private hubCaptionWidthVp(map: LinkMapDto): number {
    let maxSender: number = 0;
    for (let i: number = 0; i < map.senders.length; i++) {
      if (map.senders[i].width > maxSender) maxSender = map.senders[i].width;
    }
    let maxEnv: number = 0;
    for (let i: number = 0; i < map.environments.length; i++) {
      if (map.environments[i].width > maxEnv) maxEnv = map.environments[i].width;
    }
    return Math.max(72, map.widthVp - maxSender - maxEnv - 12);
  }

  private liveMapStrokeHex(): string {
    return this.palette.linkLine;
  }

  private handleUnreachableTap(banner: UnreachableBannerDto): void {
    if (banner.targetMachineId.length > 0) {
      const r: AppRouteEntry = createRouteEntry('Machine', banner.targetMachineId, banner.targetMachineId);
      AppStore.instance.pushRoute(r);
    } else {
      AppStore.instance.openRoot('Machines');
    }
  }

  private async handleQuickQuestionAnswer(card: NeedCardDto, optionLabel: string): Promise<void> {
    const eng = AppStore.instance.getEngine();
    if (eng === null || this.answeringNeedId.length > 0) {
      return;
    }
    this.answeringNeedId = card.id;
    try {
      const stepAns: QuestionStepAnswerInputDto = {
        itemId: card.questionItemId,
        selectedOptions: [optionLabel],
        customText: '',
      };
      await eng.answerMultiStepQuestions(
        card.machineId,
        card.sessionId,
        card.questionRequestId,
        [stepAns],
        '',
        false
      );
    } catch (err) {
      AppStore.instance.showToast(err instanceof Error ? err.message : String(err));
    } finally {
      this.answeringNeedId = '';
    }
  }

  private handleNeedPrimaryAction(card: NeedCardDto): void {
    if (card.kind === 'pairing') {
      const sheet: AppSheetEntry = createSheetEntry('Pairing', card.pairingCode);
      AppStore.instance.openSheet(sheet);
    } else if (card.kind === 'shareRequest') {
      const sheet: AppSheetEntry = createSheetEntry('Share', card.sessionId, card.machineId);
      sheet.sessionId = card.sessionId;
      AppStore.instance.openSheet(sheet);
    } else if (card.kind === 'pageAsk') {
      const sheet: AppSheetEntry = createSheetEntry('Publish', card.sessionId, card.machineId);
      sheet.sessionId = card.sessionId;
      AppStore.instance.openSheet(sheet);
    } else if (card.kind === 'shareInvite') {
      const sheet: AppSheetEntry = createSheetEntry('AcceptShare', card.shareLink);
      sheet.extra = card.shareLink;
      AppStore.instance.openSheet(sheet);
    } else if (card.kind === 'expiring') {
      const sheet: AppSheetEntry = createSheetEntry('Renew', card.grantId);
      AppStore.instance.openSheet(sheet);
    } else if (card.kind === 'guide') {
      AppStore.instance.setGuideState('on', AppStore.instance.guideStep);
    } else if (card.kind === 'herOff') {
      AppStore.instance.openRoot('Her');
    } else if (card.kind === 'notificationsOff') {
      const ctx = AppStore.instance.getAbilityContext();
      if (ctx !== null) {
        notificationManager
          .requestEnableNotification(ctx)
          .then(() => {
            AppStore.instance.refreshPushRegistration();
            this.refreshNotificationStatus();
          })
          .catch(() => {
            AppStore.instance.openAccountSettings();
            AppStore.instance.pushRoute(createRouteEntry('Notifications'));
          });
      } else {
        AppStore.instance.openAccountSettings();
        AppStore.instance.pushRoute(createRouteEntry('Notifications'));
      }
    } else if (card.kind === 'onlyInUse') {
      AppStore.instance.setBoolPref('notificationPrefs.onlyInUseTold', true);
      AppStore.instance.openAccountSettings();
      AppStore.instance.pushRoute(createRouteEntry('Notifications'));
    } else if (card.kind === 'secondDevice') {
      const sheet: AppSheetEntry = createSheetEntry('AddDevice');
      AppStore.instance.openSheet(sheet);
    } else if (card.sessionId.length > 0) {
      AppStore.instance.openSessionById(card.sessionId, card.machineId, false);
    }
  }

  private handleNeedSecondaryAction(card: NeedCardDto): void {
    if (card.kind === 'guide') {
      AppStore.instance.setGuideState('done', '');
    } else if (card.kind === 'onlyInUse') {
      AppStore.instance.setBoolPref('notificationPrefs.onlyInUseTold', true);
      AppStore.instance.notify();
    } else if (card.kind === 'secondDevice') {
      AppStore.instance.setBoolPref('hideSecondDevice', true);
      AppStore.instance.notify();
    }
  }

  private needDotColor(card: NeedCardDto): string {
    if (card.dotTone === 'orange') return this.palette.indicatorOrange;
    if (card.dotTone === 'red') return this.palette.danger;
    return this.palette.inkTertiary;
  }

  private showNeedTrailingSubtitle(card: NeedCardDto): boolean {
    if (card.subtitle.length === 0) return false;
    return card.kind === 'guide' || card.kind === 'proposals' || card.kind === 'failed';
  }

  private findSessionForNeed(card: NeedCardDto): SessionCardDto | null {
    if (card.sessionId.length === 0) {
      return null;
    }
    for (let i: number = 0; i < this.world.sessions.length; i++) {
      if (this.world.sessions[i].sessionId === card.sessionId) {
        return this.world.sessions[i];
      }
    }
    return null;
  }

  private needAgentId(card: NeedCardDto): string {
    if (card.avatarName) return card.kind === 'expiring' && resolveAgentIconPath(card.avatarName) ? card.avatarName : '';
    if (card.kind === 'herOff') {
      return 'her';
    }
    const sess: SessionCardDto | null = this.findSessionForNeed(card);
    if (sess !== null) {
      if (sess.isHer) {
        return 'her';
      }
      if (sess.agent.trim().length > 0) {
        return sess.agent.trim();
      }
    }
    if (card.kind === 'pairing' && resolveAgentIconPath(card.subtitle).length > 0) {
      return card.subtitle.trim();
    }
    return '';
  }

  private needFallbackSymbolName(card: NeedCardDto): string {
    if (card.kind === 'pairing') return 'key';
    if (card.kind === 'guide') return 'gauge';
    if (card.kind === 'expiring') return 'clock';
    if (card.kind === 'notificationsOff') return 'bell.slash';
    if (card.kind === 'secondDevice') return 'iphone';
    if (card.kind === 'shareRequest' || card.kind === 'shareInvite' || card.kind === 'pageAsk') {
      return 'arrow.left.arrow.right';
    }
    return 'bubble.left';
  }

  private needFallbackSymbolColor(card: NeedCardDto): string {
    if (card.kind === 'guide') return this.palette.brandAccent;
    if (card.kind === 'notificationsOff') return this.palette.indicatorOrange;
    return this.palette.inkSecondary;
  }

  private isOwnerSenderNode(node: LinkMapNodeDto): boolean {
    if (node.rawId === 'owner') {
      return true;
    }
    if (node.rawId.length > 0) {
      for (let i: number = 0; i < this.world.clients.length; i++) {
        if (this.world.clients[i].clientId === node.rawId) {
          return false;
        }
      }
    }
    return node.title === L('You') || node.title === 'You';
  }

  private senderAgentId(node: LinkMapNodeDto): string {
    if (this.isSenderHerNode(node)) {
      return 'her';
    }
    if (node.rawId.length > 0 && node.rawId !== 'owner') {
      for (let i: number = 0; i < this.world.clients.length; i++) {
        const cl = this.world.clients[i];
        if (cl.clientId === node.rawId) {
          return cl.label.trim().length > 0 ? cl.label.trim() : node.title;
        }
      }
    }
    return node.title;
  }

  private isSenderHerNode(node: LinkMapNodeDto): boolean {
    if (node.rawId === 'her' || node.title === 'Her') {
      return true;
    }
    for (let i: number = 0; i < this.world.clients.length; i++) {
      if (
        this.world.clients[i].clientId === node.rawId &&
        this.world.clients[i].herMachineId.length > 0
      ) {
        return true;
      }
    }
    return false;
  }

  private machinePlatformForNode(node: LinkMapNodeDto): string {
    for (let i: number = 0; i < this.world.machines.length; i++) {
      const m: MachineDto = this.world.machines[i];
      if (m.machineId === node.rawId || m.name === node.title) {
        return m.platform.length > 0 ? m.platform : 'macos';
      }
    }
    return 'macos';
  }

  private openPlusMenuSheet(sheetKind: string): void {
    const sheet: AppSheetEntry = createSheetEntry(sheetKind);
    AppStore.instance.openSheet(sheet);
  }

  private cycleDeckNext(): void {
    const needs: Array<NeedCardDto> = this.overviewNeeds();
    const count: number = needs.length;
    if (count > 1) {
      const nextIdx: number = (this.deckIndex + 1) % count;
      this.selectDeckFront(needs[nextIdx].id, nextIdx);
    }
  }

  private handleLinkMapAreaChange(newArea: Area): void {
    const measuredW: number = Number(newArea.width);
    if (measuredW >= 200 && Math.abs(measuredW - this.linkMapWidthVp) > 1) {
      this.linkMapWidthVp = measuredW;
    }
  }

  private openAllSessionsRoute(): void {
    const sessionsRoute: AppRouteEntry = createRouteEntry('Sessions');
    AppStore.instance.pushRoute(sessionsRoute);
  }

  private overviewRowStateText(s: SessionCardDto): string {
    if (s.status === 'waiting') return sessionsL('Waiting for you');
    if (s.status === 'failed') return L('Failed');
    if (s.status === 'preparing') return sessionsL('Preparing');
    if (s.status === 'queued') return sessionsL('Queued');
    if (s.status === 'crashed') return sessionsL('Crashed');
    return '';
  }

  private handleRunDemoTask(): void {
    const eng = AppStore.instance.getEngine();
    const sid: string = eng !== null ? eng.runDemoTask() : '';
    if (sid.length > 0) {
      AppStore.instance.openSessionById(sid, 'demo-mac', false);
    }
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // Full-bleed edge-to-edge body (scrolls smoothly behind frosted top bar & bottom home indicator)
      if (!this.world.loaded) {
        Column({ space: 14 }) {
          if (this.world.unreachableBanner !== null) {
            Row() {
              this.renderUnreachableNotice(this.world.unreachableBanner!)
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: this.topInsetVp + 68 })
          }

          Column({ space: 12 }) {
            LoadingProgress()
              .width(28)
              .height(28)
              .color(this.palette.inkSecondary)
            Text(L('Reading your machines…'))
              .fontSize(13.5)
              .fontColor(this.palette.inkSecondary)
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        }
        .width('100%')
        .height('100%')
      } else {
        // Scrollable Overview sections in exact iOS OverviewView order
        Scroll() {
          Column({ space: 22 }) {
            // 1. UnreachableNotice
            if (this.world.unreachableBanner !== null) {
              this.renderUnreachableNotice(this.world.unreachableBanner!)
            }

            // 2. Demo section when isDemo
            if (this.isDemo) {
              this.renderDemoCard()
            }

            // 3. Swipeable / stacked NeedsDeck
            if (this.overviewNeeds().length > 0) {
              this.renderNeedsDeck()
            }

            // 4. RunningTiles
            if (this.runningTeam.length > 0) {
              this.renderRunningTiles()
            }

            // 5. First dashed empty-sessions card
            if (this.hasZeroSessionsYet()) {
              this.renderFirstEmptySessionCard()
            }

            // 6. LinkMapView using native ArkUI Shape/Path, radialGradient and AnimatorResult
            this.renderLinkMapCard()

            // 7. Recently Finished OR Through node-filtered sessions
            if (this.currentLinkMap().pickedNodeId.length > 0) {
              this.renderThroughNodeSection()
            } else if (this.finishedTeam.length > 0) {
              this.renderRecentlyFinishedSection()
            }
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: this.topInsetVp + 68, bottom: this.bottomInsetVp + 38 })
        }
        .width('100%')
        .height('100%')
        .align(Alignment.Top)
        .autoAdjustScrollBarMargin(true)
      }

      // Floating Immersive Top Navigation Bar (extends seamlessly behind status bar with native blur & glass buttons)
      Row() {
        // Leading 44x44 Menu button (hidden when sidebar expanded or rail visible)
        if (!this.hideMenuButton) {
          Badge({
            value: '',
            position: BadgePosition.RightTop,
            style: {
              badgeSize: this.attentionCount > 0 ? 9 : 0,
              badgeColor: this.palette.indicatorOrange,
            },
          }) {
            Button({ type: ButtonType.Circle, stateEffect: true }) {
              HermeshSymbol({
                name: 'sidebar.left',
                sizeVp: 18,
                color: this.palette.ink,
              })
            }
            .padding(0)
            .width(44)
            .height(44)
            .buttonStyle(ButtonStyleMode.NORMAL)
            .backgroundColor(this.palette.surface)
            .border({ width: 0.5, color: this.palette.border })
            .systemMaterial(hermeshImmersiveMaterial(this.palette.isDark, uiMaterial.ImmersiveStyle.THIN, true))
            .visualEffect(hermeshPointLightEffect(this.palette.isDark, false))
            .accessibilityText(L('Menu'))
            .onClick(() => {
              AppStore.instance.setDrawerOpen(true);
            })
          }
          .width(44)
          .height(44)
        } else {
          Row().width(44).height(44)
        }

        // Centered SyncLine (MovingMarkView / HermeshMarkView + text) when syncing/offline, else Overview title
        if (this.syncText.length > 0) {
          Row({ space: 7 }) {
            if (this.syncOffline) {
              Row() {
                HermeshMarkView({
                  sizeVp: 15,
                  mono: true,
                  monoHex: this.palette.inkSecondary,
                  isDark: this.palette.isDark,
                })
              }
              .opacity(0.45)
            } else {
              MovingMarkView({
                sizeVp: 15,
                motion: 'seq',
                mono: true,
                monoHex: this.palette.inkSecondary,
                isDark: this.palette.isDark,
              })
            }

            Text(this.syncText)
              .fontSize(13.5)
              .fontWeight(FontWeight.Regular)
              .fontColor(this.palette.inkSecondary)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .padding({ left: 8, right: 8 })
        } else {
          Text(L('Overview'))
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.ink)
            .textAlign(TextAlign.Center)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
        }

        // Trailing 44x44 '+' menu button with native Menu
        Button({ type: ButtonType.Circle, stateEffect: true }) {
          HermeshSymbol({
            name: 'plus',
            sizeVp: 19,
            color: this.palette.ink,
            strokeWidth: 2.0,
          })
        }
        .padding(0)
        .width(44)
        .height(44)
        .buttonStyle(ButtonStyleMode.NORMAL)
        .backgroundColor(this.palette.surface)
        .border({ width: 0.5, color: this.palette.border })
        .systemMaterial(hermeshImmersiveMaterial(this.palette.isDark, uiMaterial.ImmersiveStyle.THIN, true))
        .visualEffect(hermeshPointLightEffect(this.palette.isDark, false))
        .accessibilityText(L('Add'))
        .bindMenu(this.renderPlusDropdownMenu())
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: this.topInsetVp + 8, bottom: 10 })
      .backgroundColor(this.palette.bar)
      .backgroundBlurStyle(BlurStyle.COMPONENT_REGULAR, hermeshBarBlurOptions(this.palette.isDark))
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.palette.bg)
  }

  @Builder
  renderPlusDropdownMenu() {
    Menu() {
      MenuItem({
        symbolStartIcon: new SymbolGlyphModifier($r('sys.symbol.link')).fontColor([this.palette.inkSecondary]),
        content: L('Connect an Agent…'),
      })
        .onClick(() => {
          this.openPlusMenuSheet('ConnectAgent');
        })
      MenuItem({
        symbolStartIcon: new SymbolGlyphModifier($r('sys.symbol.desktop')).fontColor([this.palette.inkSecondary]),
        content: L('Add Environment…'),
      })
        .onClick(() => {
          this.openPlusMenuSheet('AddMachine');
        })
      MenuItem({
        symbolStartIcon: new SymbolGlyphModifier($r('sys.symbol.barcode_viewfinder')).fontColor([this.palette.inkSecondary]),
        content: L('Scan a Code…'),
      })
        .onClick(() => {
          if (AppStore.instance.isDemo) {
            AppStore.instance.openSheet(createSheetEntry('Scan'));
          } else {
            AppStore.instance.scanAndRouteQr();
          }
        })
      MenuItem({
        symbolStartIcon: new SymbolGlyphModifier($r('sys.symbol.hash')).fontColor([this.palette.inkSecondary]),
        content: L('Enter a Pairing Code…'),
      })
        .onClick(() => {
          this.openPlusMenuSheet('EnterCode');
        })
    }
  }

  @Builder
  renderUnreachableNotice(banner: UnreachableBannerDto) {
    Button({ type: ButtonType.Normal, stateEffect: true }) {
      Row({ space: 12 }) {
        HermeshSymbol({
          name: 'wifi.slash',
          sizeVp: 16,
          color: this.palette.inkSecondary,
        })

        Column({ space: 2 }) {
          Text(banner.headline)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.ink)
          Text(banner.detail)
            .fontSize(12.5)
            .fontColor(this.palette.inkSecondary)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        HermeshSymbol({
          name: 'chevron.right',
          sizeVp: 13,
          color: this.palette.inkTertiary,
          strokeWidth: 2.1,
        })
      }
      .width('100%')
    }
    .buttonStyle(ButtonStyleMode.TEXTUAL)
    .backgroundColor(Color.Transparent)
    .borderRadius(14)
    .width('100%')
    .padding({ left: 4, right: 4, top: 4, bottom: 4 })
    .onClick(() => {
      this.handleUnreachableTap(banner);
    })
  }

  @Builder
  renderDemoCard() {
    Column({ space: 10 }) {
      Text(L('Explore Hermesh'))
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.palette.ink)

      Text(
        L(
          'Try a task, answer the agent’s question, then inspect its changes. Machines, approvals and results here are simulated.'
        )
      )
        .fontSize(14)
        .lineHeight(20)
        .fontColor(this.palette.inkSecondary)

      Button({ type: ButtonType.Capsule, stateEffect: true }) {
        Row({ space: 6 }) {
          HermeshSymbol({
            name: 'play.fill',
            sizeVp: 12.5,
            color: this.palette.fixedLight,
          })
          Text(L('Run Demo Task'))
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.fixed_light_content'))
        }
      }
      .height(40)
      .padding({ left: 18, right: 18 })
      .buttonStyle(ButtonStyleMode.EMPHASIZED)
      .backgroundColor(this.palette.brandAccent)
      .onClick(() => {
        this.handleRunDemoTask();
      })
    }
    .width('100%')
    .padding({ left: 4, right: 4 })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  renderNeedsDeck() {
    Column({ space: 8 }) {
      Row() {
        Text(L('Needs You'))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.inkSecondary)
          .layoutWeight(1)

        if (this.overviewNeeds().length > 1) {
          Text(
            `${Math.min(this.deckIndex + 1, this.overviewNeeds().length)} / ${this.overviewNeeds().length}`
          )
            .fontSize(13)
            .fontFeature('"tnum" 1')
            .fontColor(this.palette.inkSecondary)
        }
      }
      .width('100%')
      .padding({ left: 4, right: 4 })

      this.renderActiveNeedDeckStack()
    }
    .width('100%')
  }

  @Builder
  renderActiveNeedDeckStack() {
    Column({ space: 0 }) {
      // Stacked deck peek edges + rounded clipped Swiper reading this.overviewNeeds() reactively
      Stack({ alignContent: Alignment.Bottom }) {
        if (this.overviewNeeds().length > 2) {
          Row()
            .width('calc(100% - 52vp)')
            .height(56)
            .borderRadius(26)
            .backgroundColor(this.palette.surface)
            .border({ width: 0.5, color: hexWithAlpha(this.palette.border, 0.55) })
            .opacity(0.45)
            .offset({ x: 0, y: 15 })
        }
        if (this.overviewNeeds().length > 1) {
          Row()
            .width('calc(100% - 24vp)')
            .height(60)
            .borderRadius(26)
            .backgroundColor(this.palette.surface)
            .border({ width: 0.5, color: hexWithAlpha(this.palette.border, 0.65) })
            .opacity(0.76)
            .offset({ x: 0, y: 8 })
        }

        Swiper() {
          ForEach(
            this.overviewNeeds(),
            (card: NeedCardDto) => {
              this.renderNeedCard(card)
            },
            (card: NeedCardDto) =>
              `need-${card.id}-${card.dotTone}-${card.prominent}-${card.title}-${card.subtitle}-${card.detail}-${card.quickOptions.length}`
          )
        }
        .index(this.deckIndex)
        .loop(false)
        .indicator(false)
        .itemSpace(12)
        .width('100%')
        .borderRadius(26)
        .clip(true)
        .onChange((idx: number) => {
          const needs: Array<NeedCardDto> = this.overviewNeeds();
          if (idx >= 0 && idx < needs.length) {
            this.selectDeckFront(needs[idx].id, idx);
          } else {
            this.deckIndex = idx;
          }
        })
      }
      .width('100%')

      // Tap lower stacked edge to cycle to the next card matching NeedsDeck.swift:44-55
      if (this.overviewNeeds().length > 1) {
        Row()
          .width('calc(100% - 24vp)')
          .height(this.overviewNeeds().length > 2 ? 16 : 9)
          .onClick(() => {
            this.cycleDeckNext();
          })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  renderNeedCardIcon(card: NeedCardDto) {
    if (card.avatarName && !this.needAgentId(card)) {
      SheetPersonAvatar({ name: card.avatarName, avatarUrl: card.avatarUrl, sizeVp: 30, palette: this.palette })
    } else if (card.kind === 'onlyInUse') {
      Stack() {
        SymbolGlyph($r('sys.symbol.dot_radiowaves_left_and_right')).fontSize(30).fontColor([this.palette.inkSecondary])
        SymbolGlyph($r('sys.symbol.bell')).fontSize(14).fontColor([this.palette.inkSecondary])
          .backgroundColor(this.palette.surface)
      }
    } else if (this.needAgentId(card).length > 0) {
      Row() {
        AgentLogoView({
          agentId: this.needAgentId(card),
          sizeVp: 30,
          isDark: this.palette.isDark,
        })
      }
      .opacity(card.kind === 'herOff' ? 0.68 : 1.0)
    } else {
      Row() {
        HermeshSymbol({
          name: this.needFallbackSymbolName(card),
          sizeVp: 16,
          color: this.needFallbackSymbolColor(card),
        })
      }
      .width(30)
      .height(30)
      .borderRadius(8)
      .backgroundColor(this.palette.surfaceElevated)
      .justifyContent(FlexAlign.Center)
    }
  }

  private quickOptionsFit(options: string[]): boolean {
    const ctx = this.getUIContext();
    const available = ctx.vp2px((this.linkMapWidthVp - 32 - (options.length - 1) * 8) / options.length - 24);
    return options.every((label: string) =>
      ctx.getMeasureUtils().measureText({ textContent: label, fontSize: 14, fontWeight: '500' }) <= available);
  }

  @Builder
  renderNeedCard(card: NeedCardDto) {
    Column({ space: 12 }) {
      // Badge header with dotTone + trailing subtitle on 'guide', 'proposals', and 'failed'
      Row({ space: 6 }) {
        Row()
          .width(7)
          .height(7)
          .borderRadius(3.5)
          .backgroundColor(this.needDotColor(card))
        Text(card.badge)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.inkSecondary)
          .layoutWeight(1)
        if (this.showNeedTrailingSubtitle(card)) {
          Text(card.subtitle)
            .fontSize(12)
            .fontFeature('"tnum" 1')
            .fontColor(this.palette.inkSecondary)
        }
      }
      .width('100%')

      // Icon + Title + Detail
      Row({ space: 10 }) {
        this.renderNeedCardIcon(card)

        Column({ space: 2 }) {
          if (card.title.length > 0) {
            Text(card.title)
              .fontSize(15.5)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.palette.ink)
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          if (card.detail.length > 0) {
            Text(card.detail)
              .fontSize(card.title.length > 0 ? 12.5 : 14)
              .lineHeight(18)
              .fontColor(card.title.length > 0 ? this.palette.inkSecondary : this.palette.ink)
              .maxLines(3)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
      .onClick(() => {
        if (card.sessionId.length > 0) {
          AppStore.instance.openSessionById(card.sessionId, card.machineId, false);
        }
      })

      Blank()

      // Equal-width borderless 44vp pill CTAs for quick-choice questions OR prominent/neutral actions
      if (card.kind === 'question' && card.quickOptions.length > 0) {
        if (this.quickOptionsFit(card.quickOptions)) {
          Row({ space: 8 }) {
            ForEach(
              card.quickOptions,
              (opt: string) => {
                Button(opt)
                  .layoutWeight(1)
                  .height(44)
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .enabled(this.answeringNeedId !== card.id)
                  .buttonStyle(ButtonStyleMode.NORMAL)
                  .backgroundColor(this.palette.surfaceElevated)
                  .fontColor(this.palette.ink)
                  .borderRadius(22)
                  .onClick(() => {
                    this.handleQuickQuestionAnswer(card, opt);
                  })
              },
              (opt: string) => `qopt-row-${card.id}-${opt}`
            )
          }
          .width('100%')
        } else {
          Column({ space: 8 }) {
            ForEach(
              card.quickOptions,
              (opt: string) => {
                Button({ type: ButtonType.Normal }) {
                  Text(opt).fontSize(14).fontWeight(FontWeight.Medium).fontColor(this.palette.ink)
                    .textAlign(TextAlign.Center).padding(10)
                }
                  .width('100%')
                  .constraintSize({ minHeight: 44 })
                  .enabled(this.answeringNeedId !== card.id)
                  .buttonStyle(ButtonStyleMode.NORMAL)
                  .backgroundColor(this.palette.surfaceElevated)
                  .fontColor(this.palette.ink)
                  .borderRadius(22)
                  .onClick(() => {
                    this.handleQuickQuestionAnswer(card, opt);
                  })
              },
              (opt: string) => `qopt-col-${card.id}-${opt}`
            )
          }
          .width('100%')
        }
      } else {
        Row({ space: 8 }) {
          if (card.primaryActionLabel.length > 0) {
            Button(card.primaryActionLabel)
              .layoutWeight(1)
              .height(44)
              .fontSize(14.5)
              .fontWeight(card.prominent ? FontWeight.Bold : FontWeight.Medium)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .backgroundColor(
                card.prominent ? this.palette.brandAccent : this.palette.surfaceElevated
              )
              .fontColor(card.prominent ? $r('app.color.fixed_light_content') : this.palette.ink)
              .borderRadius(22)
              .onClick(() => {
                this.handleNeedPrimaryAction(card);
              })
          }
          if (card.secondaryActionLabel.length > 0) {
            Button(card.secondaryActionLabel)
              .layoutWeight(1)
              .height(44)
              .fontSize(14.5)
              .fontWeight(FontWeight.Medium)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .backgroundColor(this.palette.surfaceElevated)
              .fontColor(this.palette.ink)
              .borderRadius(22)
              .onClick(() => {
                this.handleNeedSecondaryAction(card);
              })
          }
        }
        .width('100%')
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 152 })
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .backgroundColor(this.palette.surface)
    .borderRadius(26)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  renderRunningTiles() {
    Column({ space: 8 }) {
      Row() {
        Text(L('In Progress'))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.inkSecondary)
          .layoutWeight(1)
        Text(`${this.runningTeam.length}`)
          .fontSize(13)
          .fontFeature('"tnum" 1')
          .fontColor(this.palette.inkSecondary)
      }
      .width('100%')
      .padding({ left: 4, right: 4 })

      ForEach(
        this.runningSessionRows(),
        (pair: SessionGridRowPair) => {
          Row({ space: 10 }) {
            Column() {
              this.renderSingleRunningTile(pair.first, this.runningTeam.length === 1)
            }
            .layoutWeight(1)

            if (this.runningTeam.length > 1) {
              if (pair.second !== null) {
                Column() {
                  this.renderSingleRunningTile(pair.second, false)
                }
                .layoutWeight(1)
              } else {
                Column()
                  .layoutWeight(1)
              }
            }
          }
          .width('100%')
        },
        (pair: SessionGridRowPair) => `run-row-${pair.key}`
      )
    }
    .width('100%')
  }

  @Builder
  renderSingleRunningTile(s: SessionCardDto, alone: boolean) {
    Column({ space: 0 }) {
      Row() {
        AgentLogoView({
          agentId: s.isHer ? 'her' : s.agent,
          sizeVp: 22,
          isDark: this.palette.isDark,
        })

        Blank()

        if (this.runningElapsedLabel(s).length > 0) {
          Text(this.runningElapsedLabel(s))
            .fontSize(12.5)
            .fontFeature('"tnum" 1')
            .fontColor(this.palette.inkSecondary)
        }
      }
      .width('100%')

      Text(s.title)
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.palette.ink)
        .maxLines(alone ? 1 : 2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .margin({ top: 10 })

      Text(formatSessionPlaceLine(s.projectId, s.machineName))
        .fontSize(12)
        .fontColor(this.palette.inkSecondary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .margin({ top: 3 })

      if (s.currentTool.length > 0) {
        Text(s.currentTool)
          .fontSize(11.5)
          .fontFamily('monospace')
          .fontFeature('"tnum" 1')
          .fontColor(this.palette.inkSecondary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .margin({ top: 6 })
      }

      Blank()

      // Smooth sweeping bottom activity bar (declarative animation, no JS timer/state churn)
      ActivityBarView({
        paused: !this.isLiveAwake(),
        trackColor: this.palette.surfaceElevated,
        fillColor: this.liveMapStrokeHex(),
      })
        .margin({ top: 12 })
    }
    .width('100%')
    .constraintSize({ minHeight: alone ? 112 : 146 })
    .padding({ left: 14, right: 14, top: 12, bottom: 14 })
    .backgroundColor(this.palette.surface)
    .borderRadius(26)
    .alignItems(HorizontalAlign.Start)
    .onClick(() => {
      AppStore.instance.openSession(s);
    })
  }

  @Builder
  renderFirstEmptySessionCard() {
    Button({ type: ButtonType.Normal, stateEffect: true }) {
      Column({ space: 4 }) {
        Row({ space: 6 }) {
          HermeshSymbol({
            name: 'plus',
            sizeVp: 15,
            color: this.palette.brandAccent,
            strokeWidth: 2.2,
          })
          Text(L('New Session'))
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.brandAccent)
        }

        Text(L('Sessions from Her, a connected agent or you all show here.'))
          .fontSize(12.5)
          .fontColor(this.palette.inkSecondary)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .buttonStyle(ButtonStyleMode.TEXTUAL)
    .backgroundColor(Color.Transparent)
    .width('100%')
    .padding({ left: 18, right: 18, top: 16, bottom: 16 })
    .borderRadius(26)
    .border({
      width: 1,
      color: this.palette.inkTertiary,
      style: BorderStyle.Dashed,
    })
    .onClick(() => {
      AppStore.instance.openRoot('NewSession');
    })
  }

  @Builder
  renderLinkMapCard() {
    Column() {
      Stack({ alignContent: Alignment.TopStart }) {
        // Native Bezier Curves (Shape/Path) + Radial Glow + AnimatorResult Comets
        LinkMapGraphicLayer({
          map: this.currentLinkMap(),
          liveHex: this.liveMapStrokeHex(),
          inkHex: this.palette.ink,
          liveAwake: this.isLiveAwake(),
        })

        // Center 50x50 Hermesh Hub Circle with HermeshMarkView + soft drop shadow
        Row() {
          HermeshMarkView({
            sizeVp: 28,
            isDark: this.palette.isDark,
          })
        }
        .width(50)
        .height(50)
        .borderRadius(25)
        .backgroundColor(this.palette.menu)
        .border({ width: 0.8, color: hexWithAlpha(this.palette.ink, 0.1) })
        .shadow(
          this.palette.isDark
            ? { radius: 0, color: Color.Transparent, offsetX: 0, offsetY: 0 }
            : { radius: 14, color: 'rgba(0, 0, 0, 0.14)', offsetX: 0, offsetY: 2 }
        )
        .justifyContent(FlexAlign.Center)
        .offset({ x: this.currentLinkMap().hubX - 25, y: this.currentLinkMap().hubY - 25 })
        .onClick(() => {
          if (this.pickedNodeId.length > 0) {
            this.pickedNodeId = '';
          }
        })

        // Center Hub caption: Hermesh / End-to-end encrypted
        Column({ space: 1.5 }) {
          Text('Hermesh')
            .fontSize(11.5)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.ink)
            .maxLines(1)
          Text(L('End-to-end encrypted'))
            .fontSize(10)
            .fontColor(this.palette.inkSecondary)
            .textAlign(TextAlign.Center)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width(this.hubCaptionWidthVp(this.currentLinkMap()))
        .alignItems(HorizontalAlign.Center)
        .offset({
          x: this.currentLinkMap().hubX - this.hubCaptionWidthVp(this.currentLinkMap()) / 2,
          y: this.currentLinkMap().hubY + this.currentLinkMap().hubRadius + 5,
        })

        // Left Senders & Right Environments interactive nodes
        ForEach(
          this.currentLinkMap().nodes,
          (node: LinkMapNodeDto) => {
            this.renderLinkMapNodeOverlay(node)
          },
          (node: LinkMapNodeDto) =>
            `lm-node-${node.id}-${node.selected}-${node.lit}-${node.activeLit}-${node.displayOpacity}-${node.offline}-${node.x}-${node.y}-${node.width}-${node.agents.length}-${this.palette.isDark}`
        )
      }
      .width('100%')
      .height(this.currentLinkMap().heightVp)
      .onAreaChange((_oldArea: Area, newArea: Area) => {
        this.handleLinkMapAreaChange(newArea);
      })
    }
    .width('100%')
    .padding(12)
    .backgroundColor(this.palette.surface)
    .borderRadius(26)
  }

  @Builder
  renderLinkMapNodeOverlay(node: LinkMapNodeDto) {
    Stack({ alignContent: Alignment.Center }) {
      if (node.kind === 'more') {
        Row() {
          Text(node.title)
            .fontSize(11.5)
            .fontFeature('"tnum" 1')
            .fontColor(this.palette.inkSecondary)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else if (node.kind === 'sender') {
        Row({ space: 7 }) {
          if (this.isOwnerSenderNode(node)) {
            Row() {
              HermeshSymbol({
                name: 'person.fill',
                sizeVp: 13,
                color: this.palette.inkSecondary,
              })
            }
            .width(24)
            .height(24)
            .borderRadius(6.5)
            .backgroundColor(this.palette.selection)
            .justifyContent(FlexAlign.Center)
          } else {
            AgentLogoView({
              agentId: this.senderAgentId(node),
              sizeVp: 24,
              isDark: this.palette.isDark,
            })
          }

          Text(node.title)
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.ink)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
        }
        .width('100%')
        .height('100%')
        .padding({ left: 9, right: 9 })
        .backgroundColor(
          node.selected
            ? this.palette.brandAccentSoft
            : this.palette.isDark
              ? this.palette.surfaceElevated
              : this.palette.surfaceCode
        )
        .borderRadius(14)
        .border({
          width: node.selected ? 1.5 : 0.8,
          color: node.selected ? this.palette.brandAccent : hexWithAlpha(this.palette.ink, 0.08),
        })
        .onClick(() => {
          this.pickedNodeId = this.pickedNodeId === node.id ? '' : node.id;
        })
      } else {
        Column({ space: 4 }) {
          Row({ space: 6 }) {
            EnvironmentBadgeView({
              platform: this.machinePlatformForNode(node),
              machineName: node.title,
              online: !node.offline,
              connectionState: this.machineConnectionStateForRawId(node.rawId),
              sizeVp: 18,
              tiled: false,
              showDot: true,
              isDark: this.palette.isDark,
            })

            Text(node.title)
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(node.offline ? this.palette.inkSecondary : this.palette.ink)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
          }
          .width('100%')

          if (node.agents.length > 0) {
            Row({ space: 3.5 }) {
              ForEach(
                node.agents.slice(0, 5),
                (ag: string) => {
                  AgentLogoView({
                    agentId: ag,
                    sizeVp: 15,
                    isDark: this.palette.isDark,
                  })
                },
                (ag: string) => `env-ag-${node.id}-${ag}-${this.palette.isDark}`
              )
            }
            .height(15)
          }
        }
        .width('100%')
        .height('100%')
        .padding({ left: 9, right: 9 })
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Start)
        .backgroundColor(
          node.selected
            ? this.palette.brandAccentSoft
            : this.palette.isDark
              ? this.palette.surfaceElevated
              : this.palette.surfaceCode
        )
        .borderRadius(14)
        .border({
          width: node.selected ? 1.5 : 0.8,
          color: node.selected ? this.palette.brandAccent : hexWithAlpha(this.palette.ink, 0.08),
        })
        .bindContextMenu(this.nodeMachineMenu(node.rawId), ResponseType.LongPress)
        .onClick(() => {
          this.pickedNodeId = this.pickedNodeId === node.id ? '' : node.id;
        })
      }
    }
    .width(node.width)
    .height(node.height)
    .opacity(node.displayOpacity)
    .offset({ x: node.x, y: node.y })
  }

  @Builder
  nodeMachineMenu(id: string) {
    ForEach(this.world.machines.filter((m: MachineDto) => m.machineId === id), (m: MachineDto) => {
      MachineMenuItems(m, true, false)
    })
  }

  private pickedDesktop(): MachineDto | undefined {
    return this.world.machines.find((m: MachineDto) =>
      this.pickedNodeId === `e:${m.machineId}` && machineSupportsRemoteDesktop(m));
  }

  @Builder
  renderThroughNodeSection() {
    Column({ space: 8 }) {
      Row() {
        Text(L('Sessions through %@', this.currentLinkMap().pickedNodeTitle))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.inkSecondary)
          .layoutWeight(1)

        if (this.pickedDesktop() !== undefined) {
          Button({ type: ButtonType.Normal, stateEffect: true }) {
            Text(L('Remote Desktop'))
              .fontSize(13)
              .fontColor(this.palette.brandAccent)
          }
          .id('through-remote-desktop')
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .backgroundColor(Color.Transparent)
          .borderRadius(8)
          .padding({ left: 6, right: 12, top: 8, bottom: 8 })
          .enabled(this.pickedDesktop()!.online)
          .opacity(this.pickedDesktop()!.online ? 1 : 0.5)
          .onClick(() => {
            const m = this.pickedDesktop();
            if (m) launchRemoteDesktopForMachine(m);
          })
        }

        Button({ type: ButtonType.Normal, stateEffect: true }) {
          Text(L('Show All'))
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.brandAccent)
        }
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .backgroundColor(Color.Transparent)
        .borderRadius(8)
        .padding({ left: 6, right: 4, top: 6, bottom: 6 })
        .onClick(() => {
          this.pickedNodeId = '';
        })
      }
      .width('100%')
      .padding({ left: 4, right: 4 })

      Column() {
        if (this.sessionsThroughPickedNode(this.currentLinkMap()).length === 0) {
          Text(L('No sessions yet'))
            .fontSize(14)
            .fontColor(this.palette.inkSecondary)
            .padding(16)
            .width('100%')
        } else {
          ForEach(
            this.sessionsThroughPickedNode(this.currentLinkMap()),
            (s: SessionCardDto, idx: number) => {
              Column() {
                if (idx > 0) {
                  Divider()
                    .strokeWidth(0.5)
                    .color(this.palette.separator)
                    .margin({ left: 16 })
                }
                this.renderOverviewSessionRow(s, true)
              }
            },
            (s: SessionCardDto) => `thru-${s.sessionId}-${s.status}-${s.updatedAtSec}-${s.currentTool}`
          )
        }
      }
      .width('100%')
      .backgroundColor(this.palette.surface)
      .borderRadius(26)
      .clip(true)
    }
    .width('100%')
  }

  @Builder
  renderRecentlyFinishedSection() {
    Column({ space: 8 }) {
      Row() {
        Text(L('Recently Finished'))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.inkSecondary)
          .layoutWeight(1)
      }
      .width('100%')
      .padding({ left: 4, right: 4 })

      Column() {
        ForEach(
          this.finishedTeam,
          (s: SessionCardDto, idx: number) => {
            Column() {
              if (idx > 0) {
                Divider()
                  .strokeWidth(0.5)
                  .color(this.palette.separator)
                  .margin({ left: 16 })
              }
              this.renderOverviewSessionRow(s, false)
            }
          },
          (s: SessionCardDto) => `fin-${s.sessionId}-${s.updatedAtSec}`
        )

        Divider()
          .strokeWidth(0.5)
          .color(this.palette.separator)

        // See All -> push createRouteEntry('Sessions') styled in brandAccent
        Button({ type: ButtonType.Normal, stateEffect: true }) {
          Row() {
            Text(L('See All'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.brandAccent)
              .layoutWeight(1)
            HermeshSymbol({
              name: 'chevron.right',
              sizeVp: 13,
              color: this.palette.inkTertiary,
              strokeWidth: 2.1,
            })
          }
          .width('100%')
        }
        .borderRadius(0)
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .backgroundColor(Color.Transparent)
        .width('100%')
        .height(46)
        .padding({ left: 16, right: 16 })
        .onClick(() => {
          this.openAllSessionsRoute();
        })
      }
      .width('100%')
      .backgroundColor(this.palette.surface)
      .borderRadius(26)
      .clip(true)
    }
    .width('100%')
  }

  @Builder
  renderOverviewSessionRow(s: SessionCardDto, showCurrentTool: boolean) {
    Column({ space: 3 }) {
      Row({ space: 8 }) {
        Text(s.title)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)

        if (this.overviewRowStateText(s).length > 0) {
          Row({ space: 6 }) {
            if (s.needsAttention || s.status === 'failed') {
              Row()
                .width(8)
                .height(8)
                .borderRadius(4)
                .backgroundColor(
                  s.status === 'waiting' ? this.palette.indicatorOrange : this.palette.danger
                )
            }
            Text(this.overviewRowStateText(s))
              .fontSize(12.5)
              .fontColor(this.palette.inkSecondary)
          }
        }
      }
      .width('100%')

      Row({ space: 8 }) {
        Text(formatSessionPlaceLine(s.projectId, s.machineName))
          .fontSize(12.5)
          .fontColor(this.palette.inkSecondary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)

        Text(
          s.status === 'running' && this.runningElapsedLabel(s).length > 0
            ? this.runningElapsedLabel(s)
            : s.updatedText
        )
          .fontSize(12.5)
          .fontFeature('"tnum" 1')
          .fontColor(this.palette.inkSecondary)
      }
      .width('100%')

      if (showCurrentTool && s.status === 'running' && s.currentTool.length > 0) {
        Text(s.currentTool)
          .fontSize(11.5)
          .fontFamily('monospace')
          .fontFeature('"tnum" 1')
          .fontColor(this.palette.inkSecondary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
    .alignItems(HorizontalAlign.Start)
    .onClick(() => {
      AppStore.instance.openSession(s);
    })
  }
}

// ============================================================================
// 4. UsageLimitsSheetView
// ============================================================================

@Component
export struct UsageLimitsSheetView {
  @Prop @Watch('onWorldChanged') world: WorldSnapshotDto = AppStore.instance.world;
  @Prop palette: HermeshPalette = LIGHT_PALETTE;

  @Prop wideLayout: boolean = false;
  @State refreshing: boolean = false;
  @State limitCards: Array<AgentLimitCardDto> = [];
  private workVersion: number = 0;
  private reloadTimer: number = -1;
  private dayTimer: number = -1;
  private day: string = '';

  @State activeTab: string = 'limits'; // 'limits' (default) | 'usage'
  @State usageRange: string = 'week'; // 'today' | 'week' | 'month'
  @State usageGroup: string = 'agent'; // 'total' | 'agent' (iOS default) | 'place'
  @State filterAgent: string = '';
  @State filterMachineId: string = '';
  @State filterProjectId: string = '';
  @State filterClient: string = '';

  @State rangeMenuOpen: boolean = false;
  @State filterMenuOpen: boolean = false;
  @State filterSubTab: string = 'agent'; // 'agent' | 'place' | 'client'

  @State usageView: UsageViewDto | null = null;
  @State loadingUsage: boolean = false;
  @State usageFailed: boolean = false;
  @State soloPartId: string = '';
  @State otherOpened: boolean = false;
  @State pickedBucketIdx: number = -1;
  @State hourAxisWidthVp: number = 300;
  @State chartWidthVp: number = 300;

  private usageReqToken: number = 0;

  aboutToAppear(): void {
    if (!AppStore.instance.isDemo) {
      const savedPeriod: string = AppStore.instance.getPref('workPeriod', 'week');
      if (savedPeriod === 'today' || savedPeriod === 'week' || savedPeriod === 'month') {
        this.usageRange = savedPeriod;
      }
    }
    this.workVersion = this.world.workVersion;
    this.limitCards = this.agentLimitCards();
    this.refreshLimitsNow();
    this.day = new Date().toDateString();
    this.dayTimer = setInterval(() => {
      if (this.activeTab === 'limits') this.limitCards = this.agentLimitCards();
      const today = new Date().toDateString();
      if (today !== this.day && this.activeTab === 'usage') this.reloadUsageData();
      this.day = today;
    }, 30000);
  }

  aboutToDisappear(): void {
    clearInterval(this.dayTimer);
    clearTimeout(this.reloadTimer);
    this.usageReqToken++;
  }

  onWorldChanged(): void {
    this.limitCards = this.agentLimitCards();
    if (this.world.workVersion === this.workVersion) return;
    this.workVersion = this.world.workVersion;
    this.scheduleUsageReload();
  }

  private scheduleUsageReload(): void {
    if (this.activeTab === 'usage' && !this.loadingUsage && this.reloadTimer < 0) {
      this.reloadTimer = setTimeout(() => {
        this.reloadTimer = -1;
        if (this.activeTab === 'usage') this.reloadUsageData();
      }, 1000);
    }
  }

  private async refreshLimitsNow(manual: boolean = false): Promise<void> {
    const eng = AppStore.instance.getEngine();
    if (eng !== null) {
      await AppStore.instance.agentLimits.refresh(manual);
      this.limitCards = this.agentLimitCards();
    }
  }

  private async refreshCurrent(): Promise<void> {
    try {
      if (this.activeTab === 'usage') await this.reloadUsageData();
      else await this.refreshLimitsNow(true);
    } finally {
      this.refreshing = false;
    }
  }

  private agentLimitCards(): Array<AgentLimitCardDto> {
    const eng = AppStore.instance.getEngine();
    if (eng === null) {
      return [];
    }
    return eng.getAgentLimits();
  }

  private switchTab(tab: string): void {
    if (this.activeTab === tab) {
      return;
    }
    this.activeTab = tab;
    if (tab !== 'usage') {
      this.usageReqToken++;
      this.loadingUsage = false;
    }
    if (tab === 'usage') {
      this.reloadUsageData();
    } else {
      this.refreshLimitsNow();
    }
  }

  private async reloadUsageData(): Promise<void> {
    const eng = AppStore.instance.getEngine();
    if (eng === null) {
      return;
    }
    clearTimeout(this.reloadTimer);
    this.reloadTimer = -1;
    const token: number = this.usageReqToken + 1;
    const version = this.workVersion;
    this.usageReqToken = token;
    this.loadingUsage = true;
    this.usageFailed = false;
    try {
      const data: UsageViewDto = await eng.queryUsageView(
        this.usageRange,
        this.usageGroup,
        this.filterAgent,
        this.filterMachineId,
        this.filterProjectId,
        this.filterClient,
        (cached: UsageViewDto | null) => {
          if (this.usageReqToken === token) {
            this.usageView = cached;
          }
        }
      );
      if (this.usageReqToken === token) {
        this.usageView = data;
      }
    } catch {
      if (this.usageReqToken === token) this.usageFailed = true;
    } finally {
      if (this.usageReqToken === token) {
        this.loadingUsage = false;
        if (version !== this.workVersion) this.scheduleUsageReload();
      }
    }
  }

  private setUsageGroup(grp: string): void {
    if (this.usageGroup === grp) {
      return;
    }
    this.usageGroup = grp;
    this.soloPartId = '';
    this.otherOpened = false;
    this.pickedBucketIdx = -1;
    this.reloadUsageData();
  }

  private setUsageRange(rng: string): void {
    this.usageRange = rng;
    if (!AppStore.instance.isDemo) {
      AppStore.instance.setPref('workPeriod', rng);
    }
    this.rangeMenuOpen = false;
    this.pickedBucketIdx = -1;
    this.reloadUsageData();
  }

  private rangeButtonTitle(): string {
    if (this.usageRange === 'today') return L('Today');
    if (this.usageRange === 'month') return L('30 Days');
    return L('7 Days');
  }

  private placeGroupLabel(): string {
    if (this.usageView !== null && this.usageView.byProject) {
      return L('Projects · bars');
    }
    return L('Machines · bars');
  }

  private activeFilterChips(): Array<ActiveFilterChipSpec> {
    const out: Array<ActiveFilterChipSpec> = [];
    if (this.filterAgent.length > 0) {
      const chip: ActiveFilterChipSpec = {
        id: 'agent',
        label: codingAgentTitle(this.filterAgent),
      };
      out.push(chip);
    }
    if (this.filterMachineId.length > 0) {
      let mName: string = this.filterMachineId.slice(0, 12);
      for (let i: number = 0; i < this.world.machines.length; i++) {
        if (this.world.machines[i].machineId === this.filterMachineId) {
          mName = this.world.machines[i].name;
          break;
        }
      }
      const label: string =
        this.filterProjectId.length > 0 ? `${mName}/${this.filterProjectId}` : mName;
      const chip: ActiveFilterChipSpec = {
        id: 'place',
        label: label,
      };
      out.push(chip);
    }
    if (this.filterClient.length > 0) {
      let cLabel: string = this.filterClient === 'owner' ? L('You') : this.filterClient;
      if (this.usageView !== null) {
        for (let i: number = 0; i < this.usageView.choices.clients.length; i++) {
          if (this.usageView.choices.clients[i].id === this.filterClient) {
            cLabel = this.usageView.choices.clients[i].label;
            break;
          }
        }
      }
      const chip: ActiveFilterChipSpec = {
        id: 'client',
        label: cLabel,
      };
      out.push(chip);
    }
    return out;
  }

  private clearActiveFilter(chipId: string): void {
    if (chipId === 'agent') {
      this.filterAgent = '';
    } else if (chipId === 'place') {
      this.filterMachineId = '';
      this.filterProjectId = '';
    } else if (chipId === 'client') {
      this.filterClient = '';
    }
    this.pickedBucketIdx = -1;
    this.reloadUsageData();
  }

  private toggleSoloPart(partId: string): void {
    this.soloPartId = this.soloPartId === partId ? '' : partId;
  }

  private toggleOtherParts(): void {
    this.otherOpened = !this.otherOpened;
  }

  private foldedPartsFor(isTokensCard: boolean): UsagePartDto[] {
    const measure = this.measureForCard(isTokensCard);
    return this.otherOpened ? measure.allParts : measure.parts;
  }

  private bucketIndexForChartX(x: number, measure: UsageMeasureDto): number {
    const count: number = measure.buckets.length;
    if (count <= 0 || this.chartWidthVp <= 0) return -1;
    const raw: number = Math.floor((x / this.chartWidthVp) * count);
    const idx: number = Math.max(0, Math.min(count - 1, raw));
    if (measure.buckets[idx].isFuture || idx > measure.nowBucketIndex) return -1;
    return idx;
  }

  private setPickedBucketForCard(isTokensCard: boolean, idx: number): void {
    if (idx < 0) return;
    this.pickedBucketIdx = idx;
  }

  private partHexColor(part: UsagePartDto): string {
    if (part.colorIndex < 0 && this.soloPartId.length > 0 && this.soloPartId === part.id) {
      return this.palette.brandAccent;
    }
    return this.palette.isDark ? part.darkHex : part.lightHex;
  }

  private maxBucketValueFor(measure: UsageMeasureDto): number {
    let maxVal: number = 1;
    for (let i: number = 0; i < measure.buckets.length; i++) {
      const b: UsageBucketDto = measure.buckets[i];
      if (b.isFuture) continue;
      const v: number = this.bucketTotalValueFor(measure, i);
      if (v > maxVal) {
        maxVal = v;
      }
    }
    return maxVal;
  }

  private bucketTotalValueFor(measure: UsageMeasureDto, bucketIdx: number): number {
    const parts = this.soloPartId ? measure.allParts : measure.parts;
    const isTokens: boolean = measure.kind === 'tokens';
    if (this.soloPartId.length > 0 && parts.length > 0) {
      for (let i: number = 0; i < parts.length; i++) {
        if (parts[i].id === this.soloPartId) {
          const arr: Array<number> = isTokens
            ? parts[i].bucketTokens
            : parts[i].bucketSessions;
          return bucketIdx < arr.length ? arr[bucketIdx] : 0;
        }
      }
    }
    const b: UsageBucketDto = measure.buckets[bucketIdx];
    return isTokens ? b.tokens : b.sessions;
  }

  private stackedSegmentsForBucket(
    measure: UsageMeasureDto,
    bucketIdx: number
  ): Array<StackedSegmentSpec> {
    const parts = this.soloPartId ? measure.allParts : measure.parts;
    const b: UsageBucketDto = measure.buckets[bucketIdx];
    if (b.isFuture || parts.length === 0) {
      return [];
    }
    const isTokens: boolean = measure.kind === 'tokens';
    const maxVal: number = this.maxBucketValueFor(measure);
    const activeParts: Array<UsagePartDto> = [];
    let sumVal: number = 0;
    for (let i: number = 0; i < parts.length; i++) {
      const pt: UsagePartDto = parts[i];
      if (this.soloPartId.length > 0 && pt.id !== this.soloPartId) {
        continue;
      }
      const arr: Array<number> = isTokens ? pt.bucketTokens : pt.bucketSessions;
      const val: number = bucketIdx < arr.length ? arr[bucketIdx] : 0;
      if (val > 0) {
        activeParts.push(pt);
        sumVal += val;
      }
    }
    if (sumVal <= 0 || activeParts.length === 0) {
      return [];
    }
    const gap: number = 1.5;
    const barHeight: number = Math.max(3, Math.min(72, (sumVal / maxVal) * 72));
    const activeSegments: number = activeParts.length;
    const availH: number = Math.max(0, barHeight - gap * (activeSegments - 1));
    if (availH <= 0) {
      const dominant: UsagePartDto = activeParts[0];
      const singleSeg: StackedSegmentSpec = {
        id: dominant.id.length > 0 ? dominant.id : 'dominant-0',
        colorHex: this.partHexColor(dominant),
        heightVp: barHeight,
      };
      return [singleSeg];
    }

    const rawHeights: Array<number> = [];
    let rawTotal: number = 0;
    const minSlice: number = Math.min(1.0, availH / activeSegments);
    for (let i: number = activeParts.length - 1; i >= 0; i--) {
      const pt: UsagePartDto = activeParts[i];
      const arr: Array<number> = isTokens ? pt.bucketTokens : pt.bucketSessions;
      const val: number = bucketIdx < arr.length ? arr[bucketIdx] : 0;
      const h: number = Math.max(minSlice, (val / sumVal) * availH);
      rawHeights.push(h);
      rawTotal += h;
    }

    const scale: number = rawTotal > 0 ? availH / rawTotal : 1;
    const segs: Array<StackedSegmentSpec> = [];
    // Stack from top to bottom (reverse so busiest is at foot, never exceeding 72vp)
    let hIdx: number = 0;
    for (let i: number = activeParts.length - 1; i >= 0; i--) {
      const pt: UsagePartDto = activeParts[i];
      const seg: StackedSegmentSpec = {
        id: pt.id.length > 0 ? pt.id : `other-${i}`,
        colorHex: this.partHexColor(pt),
        heightVp: rawHeights[hIdx] * scale,
      };
      segs.push(seg);
      hIdx += 1;
    }
    return segs;
  }

  private solidBarHeightVp(measure: UsageMeasureDto, bucketIdx: number): number {
    const b: UsageBucketDto = measure.buckets[bucketIdx];
    if (b.isFuture) {
      return 3;
    }
    const v: number = this.bucketTotalValueFor(measure, bucketIdx);
    if (v <= 0) {
      return 3;
    }
    const maxVal: number = this.maxBucketValueFor(measure);
    return Math.max(3, Math.min(72, (v / maxVal) * 72));
  }

  private calloutPrimaryLine(measure: UsageMeasureDto, bucketIdx: number): string {
    if (bucketIdx < 0 || bucketIdx >= measure.buckets.length) {
      return '';
    }
    const b: UsageBucketDto = measure.buckets[bucketIdx];
    if (this.soloPartId.length > 0 && measure.allParts.length > 0) {
      for (let i: number = 0; i < measure.allParts.length; i++) {
        if (measure.allParts[i].id === this.soloPartId) {
          const val: number = this.bucketTotalValueFor(measure, bucketIdx);
          return measure.kind === 'tokens'
            ? `${formatLocalizedTokensText(val)} token`
            : L('%lld sessions', val);
        }
      }
    }
    return measure.kind === 'tokens' ? `${b.tokensText} token` : L('%lld sessions', b.sessions);
  }

  private calloutSecondaryLine(measure: UsageMeasureDto, bucketIdx: number): string {
    if (bucketIdx < 0 || bucketIdx >= measure.buckets.length) {
      return '';
    }
    const when: string = measure.buckets[bucketIdx].label;
    if (this.soloPartId.length > 0) {
      for (let i: number = 0; i < measure.allParts.length; i++) {
        if (measure.allParts[i].id === this.soloPartId) {
          return `${measure.allParts[i].name} · ${when}`;
        }
      }
    }
    return when;
  }

  private calloutPartsFor(measure: UsageMeasureDto, bucketIdx: number): Array<UsagePartDto> {
    if (
      this.soloPartId.length > 0 ||
      bucketIdx < 0 ||
      bucketIdx >= measure.buckets.length ||
      measure.parts.length === 0
    ) {
      return [];
    }
    const isTokens: boolean = measure.kind === 'tokens';
    const out: Array<UsagePartDto> = [];
    for (let i: number = 0; i < measure.parts.length; i++) {
      const pt: UsagePartDto = measure.parts[i];
      const arr: Array<number> = isTokens ? pt.bucketTokens : pt.bucketSessions;
      if (bucketIdx < arr.length && arr[bucketIdx] > 0) {
        out.push(pt);
      }
    }
    return out;
  }

  private calloutPartValueLabel(
    measure: UsageMeasureDto,
    pt: UsagePartDto,
    bucketIdx: number
  ): string {
    if (measure.kind === 'tokens') {
      const v: number = bucketIdx < pt.bucketTokens.length ? pt.bucketTokens[bucketIdx] : 0;
      return formatLocalizedTokensText(v);
    }
    const s: number = bucketIdx < pt.bucketSessions.length ? pt.bucketSessions[bucketIdx] : 0;
    return `${s}`;
  }

  private calloutTooltipWidthVp(): number {
    return Math.min(204, Math.max(152, Math.round(this.chartWidthVp * 0.6)));
  }

  private calloutOffsetX(isTokensCard: boolean): number {
    const measure: UsageMeasureDto = this.measureForCard(isTokensCard);
    const idx: number = this.pickedBucketForCard(isTokensCard);
    const count: number = Math.max(1, measure.buckets.length);
    const barCenterX: number = (this.chartWidthVp * (Math.max(0, idx) + 0.5)) / count;
    const tooltipW: number = this.calloutTooltipWidthVp();
    return Math.min(
      Math.max(0, barCenterX - tooltipW / 2),
      Math.max(0, this.chartWidthVp - tooltipW)
    );
  }

  private handleChartAreaChange(newArea: Area): void {
    const w: number = Number(newArea.width);
    if (w > 100 && Math.abs(w - this.chartWidthVp) > 1) {
      this.chartWidthVp = w;
    }
  }

  private handleHourAxisAreaChange(newArea: Area): void {
    const w: number = Number(newArea.width);
    if (w > 100 && Math.abs(w - this.hourAxisWidthVp) > 1) {
      this.hourAxisWidthVp = w;
    }
  }

  private dayAxisFirstLabel(isTokensCard: boolean): string {
    const buckets: Array<UsageBucketDto> = this.measureForCard(isTokensCard).buckets;
    if (buckets.length === 0) {
      return '';
    }
    return formatDayAxisMonthDay(0, buckets.length, buckets[0].label);
  }

  private dayAxisMidLabel(isTokensCard: boolean): string {
    const buckets: Array<UsageBucketDto> = this.measureForCard(isTokensCard).buckets;
    if (buckets.length === 0) {
      return '';
    }
    const midIdx: number = Math.floor(buckets.length / 2);
    return formatDayAxisMonthDay(midIdx, buckets.length, buckets[midIdx].label);
  }

  private currentHourNowX(measure: UsageMeasureDto): number {
    const rawHour: number =
      measure.nowBucketIndex >= 0 && measure.nowBucketIndex < 24
        ? measure.nowBucketIndex
        : new Date().getHours();
    const frac: number = (Math.max(0, Math.min(23, rawHour)) + 0.5) / 24.0;
    return this.hourAxisWidthVp * frac;
  }

  private hourTickOffsetX(mark: number): number {
    const rawX: number = (this.hourAxisWidthVp * mark) / 24.0;
    const clampedCenter: number = Math.min(
      Math.max(rawX, 16),
      Math.max(16, this.hourAxisWidthVp - 16)
    );
    return clampedCenter - 20;
  }

  private hourNowOffsetX(measure: UsageMeasureDto): number {
    const rawNow: number = this.currentHourNowX(measure);
    const clampedCenter: number = Math.min(
      Math.max(rawNow, 18),
      Math.max(18, this.hourAxisWidthVp - 18)
    );
    return clampedCenter - 22;
  }

  private shouldShowHourMark(mark: number, measure: UsageMeasureDto): boolean {
    const markX: number = (this.hourAxisWidthVp * mark) / 24.0;
    const nowX: number = this.currentHourNowX(measure);
    return Math.abs(markX - nowX) > 30;
  }

  private heatmapCellMatrix(view: UsageViewDto): Array<Array<number>> {
    const weeks: number = Math.max(1, view.weeksCount);
    const matrix: Array<Array<number>> = [];
    for (let r: number = 0; r < 7; r++) {
      const rowArr: Array<number> = [];
      for (let c: number = 0; c < weeks; c++) {
        rowArr.push(-1);
      }
      matrix.push(rowArr);
    }
    const cells: Array<UsageHeatmapCellDto> = view.heatmapCells;
    for (let i: number = 0; i < cells.length; i++) {
      const cell: UsageHeatmapCellDto = cells[i];
      if (cell.inFuture) continue;
      if (cell.row >= 0 && cell.row < 7 && cell.col >= 0 && cell.col < weeks) {
        matrix[cell.row][cell.col] = Math.max(0, Math.min(4, cell.level));
      }
    }
    return matrix;
  }

  private isFirstBarInGroup(bars: Array<AgentLimitBarDto>, index: number): boolean {
    const grp: string = bars[index].group;
    if (grp.length === 0) return false;
    for (let i: number = 0; i < index; i++) {
      if (bars[i].group === grp) return false;
    }
    return true;
  }

  private measureForCard(isTokensCard: boolean): UsageMeasureDto {
    if (isTokensCard) {
      return this.usageView!.tokensMeasure;
    }
    return this.usageView!.sessionsMeasure;
  }

  private pickedBucketForCard(isTokensCard: boolean): number {
    return this.pickedBucketIdx;
  }

  private togglePickedBucketForCard(isTokensCard: boolean, idx: number): void {
    this.pickedBucketIdx = this.pickedBucketIdx === idx ? -1 : idx;
  }

  private dismissPickedBucketForCard(isTokensCard: boolean): void {
    this.pickedBucketIdx = -1;
  }

  @Builder
  wideTitle(tab: string, label: string) {
    Button({ type: ButtonType.Normal, stateEffect: true }) {
      Text(label)
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.activeTab === tab ? this.palette.ink : this.palette.inkTertiary)
    }
    .buttonStyle(ButtonStyleMode.TEXTUAL)
    .backgroundColor(Color.Transparent)
    .borderRadius(10)
    .padding({ left: 8, right: 8, top: 6, bottom: 6 })
    .accessibilitySelected(this.activeTab === tab)
    .onClick(() => { this.switchTab(tab); })
  }

  build() {
    Column() {
      // Sheet Top Bar: circular 30x30 'xmark' Close button + reactive Segmented [Limits | Usage] pill + 30x30 Refresh button
      Row({ space: 10 }) {
        Button({ type: ButtonType.Circle, stateEffect: true }) {
          HermeshSymbol({
            name: 'xmark',
            sizeVp: 13.5,
            color: this.palette.inkSecondary,
            strokeWidth: 2.1,
          })
        }
        .width(30)
        .height(30)
        .buttonStyle(ButtonStyleMode.NORMAL)
        .backgroundColor(this.palette.surfaceElevated)
        .accessibilityText(L('Close'))
        .onClick(() => {
          AppStore.instance.closeSheet();
        })

        if (this.wideLayout) {
          this.wideTitle('limits', L('Limits'))
          this.wideTitle('usage', L('Usage'))
          Blank()
        } else {
          Blank()

          // Native CapsuleSegmentButtonV2 [Limits | Usage]
          HermeshSegmentControl({
            labels: [L('Limits'), L('Usage')],
            selectedIndex: this.activeTab === 'usage' ? 1 : 0,
            palette: this.palette,
            compact: true,
            onSelect: (idx: number) => {
              this.switchTab(idx === 1 ? 'usage' : 'limits');
            },
          })
            .width(176)

          Blank()
        }

        Button({ type: ButtonType.Circle, stateEffect: true }) {
          HermeshSymbol({
            name: 'arrow.clockwise',
            sizeVp: 14,
            color: this.palette.inkSecondary,
            strokeWidth: 2.0,
          })
        }
        .width(30)
        .height(30)
        .buttonStyle(ButtonStyleMode.NORMAL)
        .backgroundColor(this.palette.surfaceElevated)
        .id('stats-refresh').accessibilityText(L('Refresh'))
        .onClick(() => {
          this.refreshCurrent();
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 6, bottom: 10 })

      Refresh({ refreshing: $$this.refreshing }) {
        Scroll() {
          Column({ space: 14 }) {
            if (this.activeTab === 'limits') {
              this.renderLimitsTab()
            } else {
              this.renderUsageTab()
            }
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 4, bottom: 36 })
        }
        .width('100%')
        .height('100%')
        .align(Alignment.Top)
      }
      .layoutWeight(1)
      .onRefreshing(() => { this.refreshCurrent(); })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.palette.bg)
  }

  @Builder
  renderLimitsTab() {
    Column({ space: 12 }) {
      ForEach(
        this.limitCards,
        (card: AgentLimitCardDto) => {
          this.renderAgentLimitCard(card)
        },
        (card: AgentLimitCardDto) =>
          `lim-card-${card.machineId}-${card.agent}-${card.observedAtSec}-${card.observedText}-${card.stale}-${card.lowestLeftPercent}-${JSON.stringify(card.bars)}-${this.palette.isDark}`
      )

      Text(
        L(
          'Each provider gives its own limits: each computer asks Claude Code, Codex and Antigravity when it checks its agents, and running a task updates them too. Hermesh only passes them on and doesn’t read your accounts.'
        )
      )
        .fontSize(12)
        .lineHeight(17)
        .fontColor(this.palette.inkSecondary)
        .padding({ left: 4, right: 4, top: 2 })
    }
    .width('100%')
  }

  @Builder
  renderAgentLimitCard(card: AgentLimitCardDto) {
    Column({ space: 14 }) {
      Row({ space: 10 }) {
        AgentLogoView({
          agentId: card.agent,
          sizeVp: 30,
          isDark: this.palette.isDark,
        })

        Column({ space: 2 }) {
          Text(card.agentTitle)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.ink)
          if (card.reportedByLine.length > 0) {
            Text(card.reportedByLine)
              .fontSize(11.5)
              .fontFeature('"tnum" 1')
              .fontColor(this.palette.inkSecondary)
              .maxLines(4)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        if (card.plan.length > 0) {
          Text(card.plan)
            .fontSize(11.5)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.inkSecondary)
            .padding({ left: 9, right: 9, top: 4, bottom: 4 })
            .backgroundColor(this.palette.surfaceElevated)
            .borderRadius(999)
        }
      }
      .width('100%')

      if (card.bars.length === 0) {
        Text(card.emptyHint)
          .fontSize(13.5)
          .fontColor(this.palette.inkSecondary)
          .width('100%')
      } else {
        ForEach(
          card.bars,
          (bar: AgentLimitBarDto, idx: number) => {
            Column({ space: 6 }) {
              if (this.isFirstBarInGroup(card.bars, idx)) {
                Text(bar.group)
                  .fontSize(13)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.palette.ink)
                  .padding({ top: idx === 0 ? 0 : 4 })
              }

              Row({ space: 6 }) {
                Text(bar.windowLabel)
                  .fontSize(13.5)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.palette.ink)
                  .layoutWeight(1)
                Text(L('Left'))
                  .fontSize(12)
                  .fontColor(this.palette.inkSecondary)
                Text(`${bar.leftPercent}%`)
                  .fontSize(17)
                  .fontWeight(FontWeight.Bold)
                  .fontFeature('"tnum" 1')
                  .fontColor(bar.low ? this.palette.indicatorOrange : this.palette.ink)
              }
              .width('100%')
              .alignItems(VerticalAlign.Bottom)

              // indicatorOrange <= 20% low-quota bar
              Progress({
                value: Math.max(0, Math.min(100, bar.leftPercent)),
                total: 100,
                type: ProgressType.Linear,
              })
                .width('100%')
                .height(6)
                .color(
                  bar.low ? this.palette.indicatorOrange : hexWithAlpha(this.palette.ink, 0.4)
                )
                .backgroundColor(this.palette.surfaceElevated)
                .style({ strokeWidth: 6 })

              Text(bar.resetLabel)
                .fontSize(12)
                .fontFeature('"tnum" 1')
                .fontColor(this.palette.inkSecondary)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
          },
          (bar: AgentLimitBarDto) => `lim-bar-${card.agent}-${bar.id}-${bar.leftPercent}-${bar.low}-${bar.resetLabel}`
        )
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(this.palette.surface)
    .borderRadius(26)
  }

  @Builder
  renderUsageTab() {
    Column({ space: 14 }) {
      // Top Controls Row: Group (None / Agents / Machines·Projects) + Range (Today / 7 Days / 30 Days) + Filters
      Row({ space: 6 }) {
        // Native CapsuleSegmentButtonV2 group segmented control
        HermeshSegmentControl({
          labels: [L('None · bars'), L('Agents · bars'), this.placeGroupLabel()],
          selectedIndex: this.usageGroup === 'agent' ? 1 : this.usageGroup === 'place' ? 2 : 0,
          palette: this.palette,
          compact: true,
          onSelect: (idx: number) => {
            this.setUsageGroup(idx === 1 ? 'agent' : idx === 2 ? 'place' : 'total');
          },
        })
          .layoutWeight(1)

        // Range dropdown pill
        Button({ type: ButtonType.Capsule, stateEffect: true }) {
          Row({ space: 4 }) {
            Text(this.rangeButtonTitle())
              .fontSize(12.5)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.rangeMenuOpen ? this.palette.brandAccent : this.palette.ink)
            Row() {
              HermeshSymbol({
                name: 'chevron.down',
                sizeVp: 11,
                color: this.rangeMenuOpen ? this.palette.brandAccent : this.palette.inkSecondary,
                strokeWidth: 2.1,
              })
            }
            .rotate({ angle: this.rangeMenuOpen ? 180 : 0 })
            .animation({ duration: 180, curve: Curve.FastOutSlowIn })
          }
        }
        .height(32)
        .padding({ left: 10, right: 10 })
        .buttonStyle(ButtonStyleMode.NORMAL)
        .backgroundColor(
          this.rangeMenuOpen ? this.palette.brandAccentSoft : this.palette.surfaceElevated
        )
        .onClick(() => {
          this.rangeMenuOpen = !this.rangeMenuOpen;
          this.filterMenuOpen = false;
        })

        // Filter menu button styled in brandAccent when filters active
        Button({ type: ButtonType.Capsule, stateEffect: true }) {
          Row({ space: 4 }) {
            HermeshSymbol({
              name: 'line.3.horizontal.decrease',
              sizeVp: 14,
              color:
                this.activeFilterChips().length > 0 || this.filterMenuOpen
                  ? this.palette.brandAccent
                  : this.palette.ink,
              strokeWidth: 2.0,
            })
            if (this.activeFilterChips().length > 0) {
              Text(`${this.activeFilterChips().length}`)
                .fontSize(12.5)
                .fontWeight(FontWeight.Bold)
                .fontFeature('"tnum" 1')
                .fontColor(this.palette.brandAccent)
            }
          }
        }
        .height(32)
        .padding({ left: 10, right: 10 })
        .buttonStyle(ButtonStyleMode.NORMAL)
        .backgroundColor(
          this.activeFilterChips().length > 0 || this.filterMenuOpen
            ? this.palette.brandAccentSoft
            : this.palette.surfaceElevated
        )
        .accessibilityText(L('Filters'))
        .onClick(() => {
          this.filterMenuOpen = !this.filterMenuOpen;
          this.rangeMenuOpen = false;
        })
      }
      .width('100%')

      // Range picker panel
      if (this.rangeMenuOpen) {
        Row({ space: 8 }) {
          ForEach(
            USAGE_RANGE_SPECS,
            (r: StringChoiceSpec) => {
              Button({ type: ButtonType.Capsule, stateEffect: true }) {
                Text(L(r.labelKey))
                  .fontSize(12.5)
                  .fontWeight(this.usageRange === r.id ? FontWeight.Bold : FontWeight.Regular)
                  .fontColor(this.usageRange === r.id ? $r('app.color.fixed_light_content') : this.palette.ink)
              }
              .height(30)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .backgroundColor(
                this.usageRange === r.id ? this.palette.brandAccent : this.palette.surface
              )
              .padding({ left: 12, right: 12 })
              .accessibilitySelected(this.usageRange === r.id)
              .onClick(() => {
                this.setUsageRange(r.id);
              })
            },
            (r: StringChoiceSpec) => `rng-${r.id}-${this.usageRange}`
          )
        }
        .width('100%')
      }

      // Filter menus panel (Agent Provider / Environment·Project / Sender)
      if (this.filterMenuOpen && this.usageView !== null) {
        this.renderUsageFilterPanel(this.usageView!)
      }

      // Active removable filter chips styled in brandAccent + brandAccentSoft
      if (this.activeFilterChips().length > 0) {
        Scroll() {
          Row({ space: 6 }) {
            ForEach(
              this.activeFilterChips(),
              (chip: ActiveFilterChipSpec) => {
                Button({ type: ButtonType.Capsule, stateEffect: true }) {
                  Row({ space: 6 }) {
                    Text(chip.label)
                      .fontSize(12.5)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(this.palette.brandAccent)
                    HermeshSymbol({
                      name: 'xmark',
                      sizeVp: 10.5,
                      color: this.palette.brandAccent,
                      strokeWidth: 2.3,
                    })
                  }
                }
                .height(32)
                .padding({ left: 11, right: 11 })
                .buttonStyle(ButtonStyleMode.NORMAL)
                .backgroundColor(this.palette.brandAccentSoft)
                .onClick(() => {
                  this.clearActiveFilter(chip.id);
                })
              },
              (chip: ActiveFilterChipSpec) => `act-flt-${chip.id}-${chip.label}`
            )
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
      }

      if (this.usageFailed) {
        Text(L('Something went wrong')).fontColor(this.palette.danger).fontSize(14)
      }
      if (this.usageView !== null) {
        // Sessions Measure Card (72vp stacked bar chart)
        this.renderMeasureSection(false)

        // Token Measure Card (72vp stacked bar chart)
        this.renderMeasureSection(true)

        // 18x7 Last 18 Weeks declarative rounded-square brandAccent heatmap
        this.renderWeeksHeatmapSection(this.usageView!)

        Text(this.usageView!.footerText)
          .fontSize(12)
          .lineHeight(17)
          .fontColor(this.palette.inkSecondary)
          .padding({ left: 4, right: 4 })
      } else if (this.loadingUsage) {
        this.renderMeasureSkeleton(false)
        this.renderMeasureSkeleton(true)
        this.renderWeeksSkeleton()
      }
    }
    .width('100%')
  }

  @Builder
  renderUsageFilterPanel(view: UsageViewDto) {
    Column({ space: 10 }) {
      Text(L('Filters'))
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.palette.inkSecondary)

      // Native CapsuleSegmentButtonV2 filter sub-tabs
      HermeshSegmentControl({
        labels: [L('Agent Provider'), L('Environment / Project'), L('Sender')],
        selectedIndex: this.filterSubTab === 'place' ? 1 : this.filterSubTab === 'client' ? 2 : 0,
        palette: this.palette,
        compact: true,
        onSelect: (idx: number) => {
          this.filterSubTab = idx === 1 ? 'place' : idx === 2 ? 'client' : 'agent';
        },
      })
        .width('100%')

      if (this.filterSubTab === 'agent') {
        this.renderFilterChoiceRow(L('All'), '', this.filterAgent.length === 0, () => {
          this.filterAgent = '';
          this.reloadUsageData();
        })
        ForEach(
          view.choices.agents,
          (a: UsageChoiceItemDto) => {
            this.renderFilterChoiceRow(a.label, a.subtitle, this.filterAgent === a.id, () => {
              this.filterAgent = a.id;
              this.reloadUsageData();
            })
          },
          (a: UsageChoiceItemDto) => `flt-ag-${a.id}-${this.filterAgent === a.id}`
        )
      } else if (this.filterSubTab === 'place') {
        this.renderFilterChoiceRow(L('All'), '', this.filterMachineId.length === 0, () => {
          this.filterMachineId = '';
          this.filterProjectId = '';
          this.reloadUsageData();
        })
        ForEach(
          view.choices.machines,
          (m: UsageMachineChoiceDto) => {
            Column({ space: 2 }) {
              this.renderFilterChoiceRow(
                `${m.label} · ${L('All Projects')}`,
                m.subtitle,
                this.filterMachineId === m.id && this.filterProjectId.length === 0,
                () => {
                  this.filterMachineId = m.id;
                  this.filterProjectId = '';
                  this.reloadUsageData();
                }
              )
              ForEach(
                m.projects,
                (p: UsageChoiceItemDto) => {
                  this.renderFilterChoiceRow(
                    `  ${m.label}/${p.label}`,
                    p.subtitle,
                    this.filterMachineId === m.id && this.filterProjectId === p.id,
                    () => {
                      this.filterMachineId = m.id;
                      this.filterProjectId = p.id;
                      this.reloadUsageData();
                    }
                  )
                },
                (p: UsageChoiceItemDto) =>
                  `flt-proj-${m.id}-${p.id}-${this.filterMachineId === m.id && this.filterProjectId === p.id}`
              )
            }
          },
          (m: UsageMachineChoiceDto) =>
            `flt-m-${m.id}-${this.filterMachineId}-${this.filterProjectId}`
        )
      } else {
        this.renderFilterChoiceRow(L('All'), '', this.filterClient.length === 0, () => {
          this.filterClient = '';
          this.reloadUsageData();
        })
        ForEach(
          view.choices.clients,
          (c: UsageChoiceItemDto) => {
            this.renderFilterChoiceRow(c.label, c.subtitle, this.filterClient === c.id, () => {
              this.filterClient = c.id;
              this.reloadUsageData();
            })
          },
          (c: UsageChoiceItemDto) => `flt-cl-${c.id}-${this.filterClient === c.id}`
        )
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor(this.palette.surface)
    .borderRadius(20)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  renderFilterChoiceRow(title: string, subtitle: string, checked: boolean, onTap: () => void) {
    Button({ type: ButtonType.Normal, stateEffect: true }) {
      Row({ space: 8 }) {
        Column({ space: 1 }) {
          Text(title)
            .fontSize(13.5)
            .fontWeight(checked ? FontWeight.Bold : FontWeight.Regular)
            .fontColor(checked ? this.palette.brandAccent : this.palette.ink)
          if (subtitle.length > 0) {
            Text(subtitle)
              .fontSize(11.5)
              .fontFeature('"tnum" 1')
              .fontColor(this.palette.inkSecondary)
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        if (checked) {
          HermeshSymbol({
            name: 'checkmark',
            sizeVp: 14,
            color: this.palette.brandAccent,
            strokeWidth: 2.2,
          })
        }
      }
      .width('100%')
    }
    .borderRadius(0)
    .buttonStyle(ButtonStyleMode.TEXTUAL)
    .backgroundColor(Color.Transparent)
    .width('100%')
    .padding({ top: 6, bottom: 6 })
    .accessibilitySelected(checked)
    .onClick(() => {
      onTap();
    })
  }

  @Builder
  renderMeasureSection(isTokensCard: boolean) {
    Column({ space: 8 }) {
      // Measure Heading + Delta vs previous period
      Row() {
        Text(this.measureForCard(isTokensCard).heading)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.inkSecondary)
          .layoutWeight(1)

        if (this.measureForCard(isTokensCard).deltaText.length > 0) {
          Text(this.measureForCard(isTokensCard).deltaText)
            .fontSize(12.5)
            .fontFeature('"tnum" 1')
            .fontColor(this.palette.inkSecondary)
        }
      }
      .width('100%')
      .padding({ left: 4, right: 4 })

      // Measure Card (borderless 26vp surface card; clip(false) so floating tooltip never clips)
      Column({ space: 14 }) {
        // 48fp Bold Hero value + unit
        Row({ space: 8 }) {
          Text(this.measureForCard(isTokensCard).bigValue)
            .fontSize(48)
            .fontWeight(FontWeight.Bold)
            .fontFeature('"tnum" 1')
            .fontColor(this.palette.ink)
            .maxLines(1)
          Text(this.measureForCard(isTokensCard).unitLabel)
            .fontSize(15)
            .fontColor(this.palette.inkSecondary)
            .padding({ bottom: 8 })
        }
        .alignItems(VerticalAlign.Bottom)

        // Legend with tap-to-solo when grouped by Agent / Machine / Project
        if (this.measureForCard(isTokensCard).parts.length > 0) {
          Column({ space: 3 }) {
            ForEach(
              this.foldedPartsFor(isTokensCard),
              (pt: UsagePartDto) => {
                Column({ space: 2 }) {
                  Row({ space: 8 }) {
                    Row()
                      .width(9)
                      .height(9)
                      .borderRadius(2.5)
                      .backgroundColor(this.partHexColor(pt))

                    Text(pt.isOther ? L('%lld others', this.measureForCard(isTokensCard).foldedCount) : pt.name)
                      .fontSize(13.5)
                      .fontWeight(
                        !pt.isOther && this.soloPartId === pt.id ? FontWeight.Bold : FontWeight.Regular
                      )
                      .fontColor(this.palette.ink)
                      .layoutWeight(1)

                    Text(isTokensCard ? pt.tokensText : `${pt.sessions}`)
                      .fontSize(13.5)
                      .fontWeight(FontWeight.Bold)
                      .fontFeature('"tnum" 1')
                      .fontColor(this.palette.ink)

                    Text(
                      `${isTokensCard ? pt.tokensSharePercent : pt.sessionsSharePercent}%`
                    )
                      .fontSize(12)
                      .fontFeature('"tnum" 1')
                      .fontColor(this.palette.inkSecondary)
                      .width(38)
                      .textAlign(TextAlign.End)

                    if (pt.isOther) {
                      HermeshSymbol({
                        name: 'chevron.down',
                        sizeVp: 10.5,
                        color: this.palette.inkTertiary,
                        strokeWidth: 2.0,
                      })
                    }
                  }
                  .width('100%')
                  .padding({ left: 8, right: 8, top: 6, bottom: 6 })
                  .backgroundColor(
                    !pt.isOther && this.soloPartId === pt.id
                      ? this.palette.surfaceElevated
                      : 'transparent'
                  )
                  .borderRadius(10)
                  .opacity(this.soloPartId.length > 0 && this.soloPartId !== pt.id ? 0.4 : 1.0)
                  .onClick(() => {
                    if (pt.isOther) {
                      this.toggleOtherParts();
                    } else {
                      this.toggleSoloPart(pt.id);
                    }
                  })

                }
                .width('100%')
              },
              (pt: UsagePartDto) =>
                `leg-${isTokensCard ? 'tok' : 'ses'}-${pt.id}-${pt.tokens}-${pt.sessions}-${this.soloPartId}-${this.otherOpened}`
            )
            if (this.measureForCard(isTokensCard).foldedCount > 0 && this.otherOpened) {
              Button({ type: ButtonType.Normal, stateEffect: true }) {
                Row({ space: 4 }) {
                  Text(L('Show Less')).fontSize(13.5).fontColor(this.palette.brandAccent)
                  HermeshSymbol({ name: 'chevron.up', sizeVp: 11, color: this.palette.brandAccent })
                }
              }
              .buttonStyle(ButtonStyleMode.TEXTUAL)
              .backgroundColor(Color.Transparent)
              .borderRadius(8)
              .width('100%')
              .height(34)
              .onClick(() => this.toggleOtherParts())
            }
          }
          .width('100%')
        }

        // 72vp Stacked Bar Chart + Floating Overlay Tooltip (ZERO layout height jump!)
        Stack({ alignContent: Alignment.BottomStart }) {
          Row({ space: this.usageRange === 'month' ? 2 : this.usageRange === 'week' ? 8 : 3 }) {
            ForEach(
              this.measureForCard(isTokensCard).buckets,
              (b: UsageBucketDto) => {
                Column() {
                  Blank()
                  if (
                    !b.isFuture &&
                    this.measureForCard(isTokensCard).parts.length > 0 &&
                    this.stackedSegmentsForBucket(this.measureForCard(isTokensCard), b.index).length >
                      0
                  ) {
                    Column({ space: 1.5 }) {
                      ForEach(
                        this.stackedSegmentsForBucket(this.measureForCard(isTokensCard), b.index),
                        (seg: StackedSegmentSpec) => {
                          Row()
                            .width('100%')
                            .height(seg.heightVp)
                            .backgroundColor(seg.colorHex)
                        },
                        (seg: StackedSegmentSpec) =>
                          `seg-${isTokensCard ? 'tok' : 'ses'}-${b.index}-${seg.id}-${seg.heightVp}`
                      )
                    }
                    .width('100%')
                    .borderRadius(this.usageRange === 'week' ? 5 : 3)
                    .clip(true)
                  } else {
                    Row()
                      .width('100%')
                      .height(this.solidBarHeightVp(this.measureForCard(isTokensCard), b.index))
                      .borderRadius(this.usageRange === 'week' ? 5 : 3)
                      .backgroundColor(
                        b.isFuture
                          ? this.palette.borderSubtle
                          : b.isCurrent
                            ? this.palette.brandAccent
                            : hexWithAlpha(this.palette.ink, 0.32)
                      )
                  }
                }
                .layoutWeight(1)
                .height(72)
                .opacity(
                  this.pickedBucketForCard(isTokensCard) >= 0 &&
                    this.pickedBucketForCard(isTokensCard) !== b.index
                    ? 0.35
                    : 1.0
                )
                .onClick(() => {
                  if (!b.isFuture) {
                    this.togglePickedBucketForCard(isTokensCard, b.index);
                  }
                })
              },
              (b: UsageBucketDto) =>
                `bar-${isTokensCard ? 'tok' : 'ses'}-${b.index}-${b.tokens}-${b.sessions}-${this.soloPartId}-${this.pickedBucketForCard(isTokensCard)}`
            )
          }
          .width('100%')
          .height(72)

          // Floating overlay callout tooltip anchored 6vp above the 72vp bars
          if (
            this.pickedBucketForCard(isTokensCard) >= 0 &&
            this.pickedBucketForCard(isTokensCard) <
              this.measureForCard(isTokensCard).buckets.length
          ) {
            Column({ space: 3 }) {
              Text(
                this.calloutPrimaryLine(
                  this.measureForCard(isTokensCard),
                  this.pickedBucketForCard(isTokensCard)
                )
              )
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontFeature('"tnum" 1')
                .fontColor(this.palette.ink)

              Text(
                this.calloutSecondaryLine(
                  this.measureForCard(isTokensCard),
                  this.pickedBucketForCard(isTokensCard)
                )
              )
                .fontSize(11.5)
                .fontFeature('"tnum" 1')
                .fontColor(this.palette.inkSecondary)

              if (
                this.calloutPartsFor(
                  this.measureForCard(isTokensCard),
                  this.pickedBucketForCard(isTokensCard)
                ).length > 0
              ) {
                Divider()
                  .strokeWidth(0.5)
                  .color(this.palette.separator)
                  .margin({ top: 3, bottom: 3 })

                ForEach(
                  this.calloutPartsFor(
                    this.measureForCard(isTokensCard),
                    this.pickedBucketForCard(isTokensCard)
                  ),
                  (pt: UsagePartDto) => {
                    Row({ space: 6 }) {
                      Row()
                        .width(8)
                        .height(8)
                        .borderRadius(2)
                        .backgroundColor(this.partHexColor(pt))
                      Text(pt.name)
                        .fontSize(12)
                        .fontColor(this.palette.ink)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                        .layoutWeight(1)
                      Text(
                        this.calloutPartValueLabel(
                          this.measureForCard(isTokensCard),
                          pt,
                          this.pickedBucketForCard(isTokensCard)
                        )
                      )
                        .fontSize(12)
                        .fontWeight(FontWeight.Bold)
                        .fontFeature('"tnum" 1')
                        .fontColor(this.palette.ink)
                    }
                    .width('100%')
                  },
                  (pt: UsagePartDto) =>
                    `call-pt-${isTokensCard ? 'tok' : 'ses'}-${pt.id}-${this.pickedBucketForCard(isTokensCard)}`
                )
              }
            }
            .width(this.calloutTooltipWidthVp())
            .padding({ left: 11, right: 11, top: 8, bottom: 8 })
            .backgroundColor(this.palette.popover)
            .borderRadius(13)
            .border({ width: 0.5, color: this.palette.border })
            .shadow(
              this.palette.isDark
                ? { radius: 0, color: Color.Transparent, offsetX: 0, offsetY: 0 }
                : { radius: 16, color: 'rgba(0, 0, 0, 0.20)', offsetX: 0, offsetY: 4 }
            )
            .alignItems(HorizontalAlign.Start)
            .offset({ x: this.calloutOffsetX(isTokensCard), y: -78 })
            .onClick(() => {
              this.dismissPickedBucketForCard(isTokensCard);
            })
          }
        }
        .width('100%')
        .height(72)
        .clip(false)
        .zIndex(10)
        .onAreaChange((_oldArea: Area, newArea: Area) => {
          this.handleChartAreaChange(newArea);
        })
        .gesture(
          PanGesture({ fingers: 1, direction: PanDirection.Horizontal, distance: 1 })
            .onActionStart((event: GestureEvent) => {
              if (event.fingerList.length > 0) {
                const idx: number = this.bucketIndexForChartX(
                  event.fingerList[0].localX,
                  this.measureForCard(isTokensCard)
                );
                this.setPickedBucketForCard(isTokensCard, idx);
              }
            })
            .onActionUpdate((event: GestureEvent) => {
              if (event.fingerList.length > 0) {
                const idx: number = this.bucketIndexForChartX(
                  event.fingerList[0].localX,
                  this.measureForCard(isTokensCard)
                );
                this.setPickedBucketForCard(isTokensCard, idx);
              }
            })
        )

        // Axis labels under 72vp chart: dynamic 24h HourAxis or month+day DayAxis with brandAccent 'Now' / 'Today'
        if (this.usageRange === 'today') {
          Stack({ alignContent: Alignment.TopStart }) {
            ForEach(
              HOUR_AXIS_MARKS,
              (mark: number) => {
                if (this.shouldShowHourMark(mark, this.measureForCard(isTokensCard))) {
                  Text(mark === 0 || mark === 24 ? L('%lld h', mark) : `${mark}`)
                    .fontSize(11)
                    .fontFeature('"tnum" 1')
                    .fontColor(this.palette.inkTertiary)
                    .width(40)
                    .textAlign(TextAlign.Center)
                    .offset({ x: this.hourTickOffsetX(mark), y: 0 })
                }
              },
              (mark: number) =>
                `hr-mark-${isTokensCard ? 'tok' : 'ses'}-${mark}-${this.hourAxisWidthVp}-${this.measureForCard(isTokensCard).nowBucketIndex}`
            )

            Text(L('Now'))
              .fontSize(11)
              .fontWeight(FontWeight.Medium)
              .fontFeature('"tnum" 1')
              .fontColor(this.palette.brandAccent)
              .width(44)
              .textAlign(TextAlign.Center)
              .offset({ x: this.hourNowOffsetX(this.measureForCard(isTokensCard)), y: 0 })
          }
          .width('100%')
          .height(14)
          .onAreaChange((_oldArea: Area, newArea: Area) => {
            this.handleHourAxisAreaChange(newArea);
          })
        } else if (this.measureForCard(isTokensCard).buckets.length > 0) {
          Row() {
            Text(this.dayAxisFirstLabel(isTokensCard))
              .fontSize(11)
              .fontFeature('"tnum" 1')
              .fontColor(this.palette.inkTertiary)
            Blank()
            Text(this.dayAxisMidLabel(isTokensCard))
              .fontSize(11)
              .fontFeature('"tnum" 1')
              .fontColor(this.palette.inkTertiary)
            Blank()
            Text(L('Today'))
              .fontSize(11)
              .fontWeight(FontWeight.Medium)
              .fontFeature('"tnum" 1')
              .fontColor(this.palette.brandAccent)
          }
          .width('100%')
        }

        Divider().strokeWidth(0.5).color(this.palette.separator)

        // Facts row
        Row({ space: 8 }) {
          ForEach(
            this.measureForCard(isTokensCard).facts,
            (fact: UsageFactDto) => {
              Column({ space: 2 }) {
                Text(fact.label)
                  .fontSize(11.5)
                  .fontColor(this.palette.inkSecondary)
                Text(fact.value)
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontFeature('"tnum" 1')
                  .fontColor(this.palette.ink)
                  .maxLines(1)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            },
            (fact: UsageFactDto) =>
              `fact-${isTokensCard ? 'tok' : 'ses'}-${fact.label}-${fact.value}`
          )
        }
        .width('100%')
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 16, bottom: 14 })
      .backgroundColor(this.palette.surface)
      .borderRadius(26)
      .clip(false)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
  }

  @Builder
  renderWeeksHeatmapSection(view: UsageViewDto) {
    Column({ space: 8 }) {
      Row() {
        Text(L('Last 18 Weeks'))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.inkSecondary)
          .layoutWeight(1)

        Text(L('%lld active days · %lld-day streak', view.activeDays, view.streakDays))
          .fontSize(12.5)
          .fontFeature('"tnum" 1')
          .fontColor(this.palette.inkSecondary)
      }
      .width('100%')
      .padding({ left: 4, right: 4 })

      Column({ space: 3 }) {
        ForEach(
          this.heatmapCellMatrix(view),
          (rowLevels: Array<number>, rowIdx: number) => {
            Row({ space: 3 }) {
              ForEach(
                rowLevels,
                (lvl: number, colIdx: number) => {
                  Row()
                    .layoutWeight(1)
                    .aspectRatio(1)
                    .borderRadius(2.5)
                    .backgroundColor(
                      lvl < 0
                        ? Color.Transparent
                        : hexWithAlpha(this.palette.brandAccent, HEATMAP_LEVEL_ALPHAS[lvl])
                    )
                },
                (lvl: number, colIdx: number) => `hm-${rowIdx}-${colIdx}-${lvl}-${this.palette.brandAccent}`
              )
            }
            .width('100%')
          },
          (_rowLevels: Array<number>, rowIdx: number) => `hm-row-${rowIdx}-${view.weeksCount}-${this.palette.brandAccent}`
        )
      }
      .width('100%')
      .padding(14)
      .backgroundColor(this.palette.surface)
      .borderRadius(26)
    }
    .width('100%')
  }

  @Builder
  skeletonBlock(w: number, h: number, radius: number, bottom: number) {
    Row().width(w).height(h).borderRadius(radius)
      .backgroundColor(this.palette.fill)
      .margin({ bottom: bottom })
  }

  @Builder
  renderMeasureSkeleton(isTokensCard: boolean) {
    Column({ space: 8 }) {
      Row() {
        Text(isTokensCard ? 'Token' : L('Sessions'))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.inkSecondary)
          .layoutWeight(1)
      }
      .width('100%')
      .padding({ left: 4, right: 4 })

      Column({ space: 14 }) {
        Row({ space: 8 }) {
          this.skeletonBlock(120, 40, 8, 0)
          this.skeletonBlock(64, 14, 5, 8)
        }
        .alignItems(VerticalAlign.Bottom)

        Row({ space: 8 }) {
          this.skeletonBlock(140, 20, 6, 0)
        }
        .width('100%')

        Row({ space: this.usageRange === 'month' ? 2 : this.usageRange === 'week' ? 8 : 3 }) {
          ForEach(
            [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
            (i: number) => {
              Column() {
                Blank()
                Row()
                  .width('100%')
                  .height(12 + ((i * 17) % 48))
                  .borderRadius(this.usageRange === 'week' ? 5 : 3)
                  .backgroundColor(this.palette.fill)
              }
              .layoutWeight(1)
              .height(72)
            },
            (i: number) => `skel-bar-${isTokensCard ? 'tok' : 'ses'}-${i}`
          )
        }
        .width('100%')
        .height(72)

        Row({ space: 8 }) {
          ForEach(
            [0, 1, 2],
            (i: number) => {
              Column({ space: 4 }) {
                this.skeletonBlock(48, 10, 4, 0)
                this.skeletonBlock(64, 14, 4, 0)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            },
            (i: number) => `skel-fact-${isTokensCard ? 'tok' : 'ses'}-${i}`
          )
        }
        .width('100%')
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 16, bottom: 14 })
      .backgroundColor(this.palette.surface)
      .borderRadius(26)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
  }

  @Builder
  renderWeeksSkeleton() {
    Column({ space: 8 }) {
      Row() {
        Text(L('Last 18 Weeks'))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.inkSecondary)
          .layoutWeight(1)
      }
      .width('100%')
      .padding({ left: 4, right: 4 })

      Column({ space: 3 }) {
        ForEach(
          [0, 1, 2, 3, 4, 5, 6],
          (row: number) => {
            Row({ space: 3 }) {
              ForEach(
                [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17],
                (col: number) => {
                  Row()
                    .layoutWeight(1)
                    .aspectRatio(1)
                    .borderRadius(2.5)
                    .backgroundColor(this.palette.fill)
                },
                (col: number) => `skel-cell-${row}-${col}`
              )
            }
            .width('100%')
          },
          (row: number) => `skel-row-${row}`
        )
      }
      .width('100%')
      .padding(14)
      .backgroundColor(this.palette.surface)
      .borderRadius(26)
    }
    .width('100%')
  }
}
