import { HermeshPalette, HermeshSymbol, LIGHT_PALETTE } from '../design/Theme';
import { L } from '../gen/hermesh_sdk';

// Empty lists predate method discovery. Try the call and use the native RPC error in that case.
export function needsUpdate(methods: string[] | undefined, method: string, error: string = ''): boolean {
  const lower: string = error.toLowerCase();
  return /^unimplemented(:|$)/i.test(error) ||
    error.includes('-32601') ||
    lower.includes('method not found') ||
    (method.length > 0 && methods !== undefined && methods.length > 0 && !methods.includes(method));
}

@Component
export struct NeedsUpdateView {
  @Prop machineName: string = '';
  @Prop palette: HermeshPalette = LIGHT_PALETTE;

  build() {
    Column({ space: 12 }) {
      Stack() {
        HermeshSymbol({ name: 'arrow.down', sizeVp: 22, color: this.palette.inkSecondary })
      }
      .width(34).height(34).borderRadius(17).border({ width: 2, color: this.palette.inkSecondary })
      Text(L('Hermesh Needs an Update')).fontSize(17).fontWeight(FontWeight.Bold).fontColor(this.palette.ink)
      Text(L('Hermesh on %@ doesn’t have this yet. Update Hermesh there, and this page loads by itself.', this.machineName))
        .fontSize(14).fontColor(this.palette.inkSecondary).textAlign(TextAlign.Center)
    }
    .width('100%')
    .height('100%')
    .padding(24)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .id('needs-update')
  }
}
