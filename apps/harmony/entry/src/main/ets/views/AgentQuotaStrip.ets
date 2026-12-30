import { AgentLogoView, HermeshPalette, LIGHT_PALETTE } from '../design/Theme';
import { AgentQuotaDto, L } from '../gen/hermesh_sdk';
import { AppStore, createSheetEntry } from '../model/AppModel';

const ITEM_WIDTH = 80;
const GAP = 8;
const MORE_WIDTH = 44;

@Component
export struct AgentQuotaStrip {
  @Prop palette: HermeshPalette = LIGHT_PALETTE;
  @Prop heldLeft: boolean = false;
  @Prop aboveButton: boolean = false;
  @State private items: AgentQuotaDto[] = [];
  @State private widthVp: number = 0;
  private unsubscribe: (() => void) | null = null;

  aboutToAppear(): void {
    this.unsubscribe = AppStore.instance.agentLimits.subscribe((items: AgentQuotaDto[]) => {
      this.items = items;
    });
  }

  aboutToDisappear(): void {
    if (this.unsubscribe !== null) this.unsubscribe();
  }

  private count(): number {
    const available = this.widthVp - 32;
    if (this.items.length * (ITEM_WIDTH + GAP) - GAP <= available) return this.items.length;
    return Math.max(0, Math.floor((available - MORE_WIDTH) / (ITEM_WIDTH + GAP)));
  }

  private color(item: AgentQuotaDto): string {
    if (item.left === null) return this.palette.inkSecondary;
    if (item.left === 0) return this.palette.danger;
    return item.low ? this.palette.indicatorOrange : this.palette.brandAccent;
  }

  private description(item: AgentQuotaDto): string {
    if (item.left === null) return L('%@ quota unknown', item.title);
    return item.low ? L('%@ low quota, %@ remaining', item.title, item.left + '%') :
      L('%@ quota, %@ remaining', item.title, item.left + '%');
  }

  private openLimits(): void {
    AppStore.instance.openSheet(createSheetEntry('UsageLimits'));
  }

  @Builder
  quota(item: AgentQuotaDto) {
    Row({ space: 4 }) {
      Stack({ alignContent: Alignment.Center }) {
        Progress({ value: item.left ?? 0, total: 100, type: ProgressType.Ring })
          .width(30)
          .height(30)
          .style({ strokeWidth: 2.5, enableSmoothEffect: false })
          .color(this.color(item))
          .backgroundColor(item.left === null ? this.palette.inkTertiary : this.palette.border)
        AgentLogoView({ agentId: item.agent, sizeVp: 20, isDark: this.palette.isDark })
      }
      Text(item.left === null ? '—' : item.left + '%')
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontFeature('"tnum" 1')
        .fontColor(this.color(item))
        .maxLines(1)
        .minFontSize(10)
        .maxFontSize(13)
        .layoutWeight(1)
    }
    .id('agent-quota-' + item.agent)
    .width(ITEM_WIDTH)
    .height(44)
    .accessibilityGroup(true)
    .accessibilityText(this.description(item))
    .onClick(() => this.openLimits())
  }

  build() {
    Row({ space: GAP }) {
      ForEach(this.items.slice(0, this.count()), (item: AgentQuotaDto) => {
        this.quota(item)
      }, (item: AgentQuotaDto) => JSON.stringify(item))
      if (this.count() < this.items.length) {
        Text('+' + (this.items.length - this.count()))
          .id('agent-quota-more')
          .width(MORE_WIDTH)
          .height(44)
          .textAlign(TextAlign.Center)
          .fontSize(13)
          .fontColor(this.palette.inkSecondary)
          .accessibilityText(L('View quotas for %@ more agents', this.items.length - this.count()))
          .onClick(() => this.openLimits())
      }
    }
    .id('agent-quota-strip')
    .width('100%')
    .height(this.items.length > 0 ? 44 : 0)
    .padding({ left: 16, right: 16 })
    // The bottom button is 44 vp high, with an 8 vp gap above it.
    .margin({ bottom: this.aboveButton ? 12 + 44 + 8 : 12 })
    .justifyContent(this.heldLeft ? FlexAlign.Start : FlexAlign.End)
    .hitTestBehavior(HitTestMode.Transparent)
    .onAreaChange((_oldArea: Area, area: Area) => {
      this.widthVp = Number(area.width);
    })
  }
}
