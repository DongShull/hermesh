// The side session owns its transcript and draft, independently of the session underneath.
import { copyTextToClipboard, HermeshPalette, LIGHT_PALETTE, triggerHaptic } from '../design/Theme';
import {
  AttachmentRefDto, L, MessageQuoteDto, RichSessionDetailDto, RichTranscriptStepDto,
  SideChatInfoDto, SideModelDto, StreamHandle,
} from '../gen/hermesh_sdk';
import { AppStore } from '../model/AppModel';
import { MarkdownView } from '../render/MarkdownView';

@Component
export struct SideChatPanel {
  @Prop parentId: string = '';
  @Prop machineId: string = '';
  @Prop @Watch('syncParent') info: SideChatInfoDto;
  @Prop @Watch('onQuoteSync') quoteVersion: number = 0;
  @Prop palette: HermeshPalette = LIGHT_PALETTE;
  @Prop mainStatus: string = '';
  close: () => void = () => {};
  bring: (step: RichTranscriptStepDto, text: string) => void = () => {};
  openFile: (path: string, line: number, end: number) => void = () => {};
  openAttachment: (att: AttachmentRefDto) => void = () => {};
  @State detail: RichSessionDetailDto | null = null;
  @State draft: string = '';
  @State files: Array<AttachmentRefDto> = [];
  @State quotes: Array<MessageQuoteDto> = [];
  @State model: SideModelDto | undefined = undefined;
  @State confirming: boolean = false;
  @State busy: boolean = false;
  @State problem: string = '';
  @State retrying: boolean = false;
  @State sideId: string = '';
  @State pendingPrompt: string = '';
  @State expandedStepIds: Array<string> = [];
  private stream: StreamHandle | null = null;
  private timer: number = -1;
  private retryTimer: number = -1;
  private alive: boolean = false;
  private knownId: string = '';
  private atEnd: boolean = true;
  private scroller: Scroller = new Scroller();
  private unsubscribeStore: (() => void) | null = null;
  private backgroundPaused: boolean = false;
  private sideUnavailable: boolean = false;
  private lastStopSideId: string = '';

  aboutToAppear(): void {
    this.alive = true;
    const saved = AppStore.instance.getComposerDraft(this.parentId + ':side');
    this.draft = saved.text;
    this.files = saved.attachments;
    this.quotes = saved.quotes;
    this.backgroundPaused = AppStore.instance.isBackgrounded;
    this.unsubscribeStore = AppStore.instance.subscribe(() => {
      this.onAppStoreChanged();
    });
    this.syncParent();
  }

  aboutToDisappear(): void {
    this.alive = false;
    if (this.unsubscribeStore !== null) {
      this.unsubscribeStore();
      this.unsubscribeStore = null;
    }
    this.stream?.close();
    this.stream = null;
    this.knownId = '';
    clearTimeout(this.timer);
    clearTimeout(this.retryTimer);
    const eng = AppStore.instance.getEngine();
    if (eng !== null && this.parentId.length > 0) {
      eng.beginViewingSession(this.parentId);
    }
  }

  private onAppStoreChanged(): void {
    const nowBackground: boolean = AppStore.instance.isBackgrounded;
    if (nowBackground === this.backgroundPaused) return;
    this.backgroundPaused = nowBackground;
    if (nowBackground) {
      this.stream?.close();
      this.stream = null;
      clearTimeout(this.retryTimer);
      this.retryTimer = -1;
      this.retrying = false;
      return;
    }
    if (this.alive && !this.backgroundPaused && this.knownId.length > 0 && this.stream === null && !this.sideUnavailable) {
      this.follow(this.knownId);
    }
  }

  private isMachineOffline(): boolean {
    const machines = AppStore.instance.world.machines;
    for (let i = 0; i < machines.length; i++) {
      if (machines[i].machineId === this.machineId) {
        return !machines[i].online && !machines[i].local;
      }
    }
    return false;
  }

  private machineDisplayName(): string {
    const machines = AppStore.instance.world.machines;
    for (let i = 0; i < machines.length; i++) {
      if (machines[i].machineId === this.machineId) {
        return machines[i].name.length > 0 ? machines[i].name : this.machineId;
      }
    }
    return this.machineId;
  }

  private sidePlaceholder(): string {
    if (this.isMachineOffline()) {
      return L('%@ is offline, so you can’t ask right now', this.machineDisplayName());
    }
    if (this.quotes.length > 0) {
      return L('What about this part?');
    }
    return this.sideId.length > 0 ? L('Ask more…') : L('Ask something…');
  }

  private pickModel(model: SideModelDto): void {
    const was = this.model?.instanceId ?? '';
    this.model = model;
    if (
      model.instanceId !== was &&
      this.detail !== null && this.detail.session !== null &&
      model.instanceId !== this.detail.session.agent
    ) {
      AppStore.instance.showToast(L('Switched to %@, which sees a summary of the main conversation', model.label));
    }
  }

  private sideIsWorking(): boolean {
    const status = this.detail?.session?.status ?? '';
    return status === 'running' || status === 'preparing' || status === 'queued';
  }

  private toggleStepExpanded(stepId: string): void {
    if (this.expandedStepIds.includes(stepId)) {
      this.expandedStepIds = this.expandedStepIds.filter((id: string) => id !== stepId);
    } else {
      this.expandedStepIds = [...this.expandedStepIds, stepId];
    }
  }

  private onQuoteSync(): void {
    if (!this.alive || this.parentId.length === 0) return;
    const saved = AppStore.instance.getComposerDraft(this.parentId + ':side');
    this.quotes = saved.quotes.slice();
    try {
      this.getUIContext().getFocusController().requestFocus('side-input');
    } catch {
      // Focus controller may be unavailable during transitions
    }
  }

  private persist(): void {
    AppStore.instance.saveComposerDraft(this.parentId + ':side', {
      text: this.draft, attachments: this.files, quotes: this.quotes, planMode: false,
    });
  }

  syncParent(): void {
    if (this.info.id === this.knownId) return;
    this.knownId = this.info.id;
    this.sideUnavailable = false;
    if (!this.stream || this.sideId !== this.knownId) this.follow(this.knownId);
  }

  private follow(id: string): void {
    this.stream?.close();
    clearTimeout(this.retryTimer);
    this.retryTimer = -1;
    this.retrying = false;
    if (id !== this.sideId) this.detail = null;
    this.sideId = id;
    if (this.backgroundPaused) return;
    if (this.sideUnavailable && id === this.knownId) return;
    const eng = AppStore.instance.getEngine();
    if (!eng || !id || !this.alive || id === this.parentId) return;
    eng.beginViewingSession(id);
    this.sideUnavailable = false;
    this.stream = eng.subscribeRichSessionDetail(this.machineId, id, (next: RichSessionDetailDto) => {
      this.sideUnavailable = false;
      this.detail = next;
      if (this.pendingPrompt.length > 0) {
        for (let i = 0; i < next.steps.length; i++) {
          const st = next.steps[i];
          if (st.kind === 'user' && st.text.trim() === this.pendingPrompt.trim()) {
            this.pendingPrompt = '';
            break;
          }
        }
      }
      if (next.session?.status !== 'running') {
        this.lastStopSideId = '';
        eng.recordSessionInteraction();
      }
      if (this.atEnd && this.timer < 0) {
        this.timer = setTimeout(() => {
          this.timer = -1;
          if (this.atEnd) {
            try {
              this.scroller.scrollEdge(Edge.Bottom);
            } catch {
              // Scroller may not be attached
            }
          }
        }, 60);
      }
    }, (err?: string) => {
      this.stream = null;
      if (!this.alive) return;
      const message: string = (err ?? '').toLowerCase();
      if (message.includes('not_found') || message.includes('not found')) {
        this.sideUnavailable = true;
        this.retrying = false;
        this.problem = '';
        return;
      }
      if (this.backgroundPaused) return;
      this.retrying = true;
      this.retryTimer = setTimeout(() => {
        this.retryTimer = -1;
        this.follow(id);
      }, 3000);
    });
  }

  private async act(action: string): Promise<void> {
    const eng = AppStore.instance.getEngine();
    if (!eng || this.busy) return;
    const id = this.sideId;
    if (id === this.parentId) return;
    this.problem = '';
    this.busy = true;
    const sentDraft = this.draft;
    const sentQuotes = this.quotes.slice();
    const sentFiles = this.files.slice();
    try {
      if (action === 'send') {
        if (this.isMachineOffline()) {
          this.problem = L('Offline');
          return;
        }
        const promptText = this.draft.trim() || (this.quotes.length ? L('Explain this part.') : '');

        this.pendingPrompt = promptText;
        this.draft = '';
        this.quotes = [];
        this.files = [];
        this.persist();
        const target = id || await eng.openSideChat(this.parentId);
        if (!this.alive) throw new Error(L('Offline'));
        this.atEnd = true;
        if (this.sideId !== target) this.follow(target);
        const draftKey = this.parentId + ':side';
        await eng.sendRichMessage(this.machineId, target, promptText,
          sentFiles, sentQuotes, undefined, undefined, this.model);
        if (!this.alive) {
          return;
        }
        this.pendingPrompt = '';
        if (!this.draft && !this.files.length && !this.quotes.length) AppStore.instance.clearComposerDraft(draftKey);
        triggerHaptic('sent');
      } else if (action === 'stop' && id) {
        const force = this.lastStopSideId === id;
        this.lastStopSideId = id;
        await eng.interruptSession(this.machineId, id, force);
      } else if (action === 'clear' && id) {
        await eng.deleteSession(this.machineId, id);
        this.follow('');
        this.confirming = false;
        this.model = undefined;
        this.quotes = [];
        this.persist();
      } else if (action === 'fork' && id) {
        const created = await eng.forkFromTurn(this.machineId, id, 0, '');
        if (created && this.alive) {
          this.close();
          AppStore.instance.openSessionById(created, this.machineId);
        }
      } else if (action === 'earlier' && id && this.detail) {
        this.atEnd = false;
        const older = await eng.loadRichSessionDetail(this.machineId, id, this.detail.earliestItemSeq);
        if (this.sideId === id) this.detail = older;
      }
    } catch (err) {
      if (action === 'send') {
        this.draft = [sentDraft, this.draft].filter((s: string) => s.length > 0).join('\n');
        this.files = sentFiles.concat(this.files);
        this.quotes = sentQuotes.concat(this.quotes);
        this.pendingPrompt = '';
        this.persist();
      }
      this.problem = err instanceof Error ? err.message : L('Something went wrong');
      triggerHaptic('error');
    } finally {
      this.busy = false;
    }
  }

  @Builder
  message(step: RichTranscriptStepDto) {
    if (step.kind === 'user') {
      Column({ space: 4 }) {
        ForEach(step.quotes, (q: MessageQuoteDto) => {
          Text(q.text).fontSize(12).fontColor(this.palette.inkSecondary).maxLines(3)
        })
        ForEach(step.attachments, (file: AttachmentRefDto) => {
          Row({ space: 5 }) {
            SymbolGlyph($r('sys.symbol.doc')).fontSize(14).fontColor([this.palette.brandAccent])
            Text(file.name).fontSize(13).fontColor(this.palette.brandAccent).maxLines(1)
          }
          .padding({ left: 8, right: 10, top: 5, bottom: 5 })
          .backgroundColor(this.palette.surface)
          .borderRadius(12)
          .onClick(() => {
            this.openAttachment(file);
          })
        })
        Text(step.text).fontColor(this.palette.ink).copyOption(CopyOptions.LocalDevice)
      }
      .padding(12).backgroundColor(this.palette.brandAccentSoft).borderRadius(16)
      .alignSelf(ItemAlign.End)
    } else if (step.kind === 'agent') {
      MarkdownView({
        markdown: step.text, streaming: step.streaming, palette: this.palette,
        allowBring: !this.info.archived,
        onBring: (text: string) => { this.bring(step, text); },
        onOpenFileRef: (path: string, line: number | null, end?: number | null) => {
          this.openFile(path, line ?? 0, end ?? 0);
        },
        onQuoteReply: (text: string) => {
          if (this.info.archived || this.busy) return;
          const quote: MessageQuoteDto = {
            text: text, itemId: step.itemId, own: false, partial: text !== step.text, note: '', mark: false,
          };
          this.quotes = [...this.quotes, quote];
          this.persist();
        },
      })
    } else if (step.stepSummary.length > 0) {
      Column({ space: 4 }) {
        Text(step.stepSummary)
          .fontSize(13)
          .fontColor(this.palette.inkSecondary)
          .onClick(() => {
            this.toggleStepExpanded(step.id);
          })
        if (this.expandedStepIds.includes(step.id) && step.text.trim().length > 0) {
          Text(step.text)
            .fontSize(12)
            .fontFamily('monospace')
            .fontColor(this.palette.inkSecondary)
            .padding(8)
            .backgroundColor(this.palette.surface)
            .borderRadius(10)
            .copyOption(CopyOptions.LocalDevice)
        }
      }
      .alignItems(HorizontalAlign.Start)
    }
    if ((step.kind === 'agent' || step.kind === 'user') && !step.streaming && step.text.trim()) {
      Row({ space: 16 }) {
        Text(L('Copy')).fontColor(this.palette.inkSecondary).fontSize(13)
          .onClick(() => { copyTextToClipboard(step.text); })
        if (!this.info.archived) {
          Text(L('Take to Main Chat')).fontColor(this.palette.brandAccent).fontSize(13)
            .id('side-bring-' + step.id)
            .onClick(() => { this.bring(step, step.text); })
        }
      }.alignSelf(step.kind === 'user' ? ItemAlign.End : ItemAlign.Start)
    }
  }

  build() {
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        Column() {
          Text(L('Side Chat')).fontWeight(FontWeight.Bold).fontSize(19).fontColor(this.palette.ink)
          Text(this.mainStatus === 'running' ? L('The main chat is working') :
            this.mainStatus === 'waiting' ? L('The main chat is waiting for you') : L('The main chat is done'))
            .id('side-main-status').maxLines(1).fontSize(12).fontColor(this.palette.inkSecondary)
        }.alignItems(HorizontalAlign.Start).layoutWeight(1)
        if (this.sideId.length > 0) {
          Button({ type: ButtonType.Circle }) {
            SymbolGlyph($r('sys.symbol.more')).fontSize(20).fontColor([this.palette.ink])
          }.width(40).height(40).id('side-more').accessibilityText(L('Side Chat Menu'))
            .backgroundColor(this.palette.surface)
            .enabled(!this.busy)
            .bindMenu(this.actions())
        }
        Button({ type: ButtonType.Circle }) {
          SymbolGlyph($r('sys.symbol.xmark')).fontSize(20).fontColor([this.palette.ink])
        }.width(40).height(40).id('side-close').accessibilityText(L('Close'))
          .backgroundColor(this.palette.surface)
          .onClick(() => { this.close(); })
      }.width('100%')
      if (this.mainStatus === 'waiting') {
        Text(L('The main chat is waiting for you')).fontColor(this.palette.brandAccent)
          .onClick(() => { this.close(); })
      }
      if (this.confirming) {
        Text(L('Clear this side chat?')).fontColor(this.palette.ink)
        Text(L('Its questions and answers are deleted and can’t be restored. The main conversation isn’t affected.'))
          .fontSize(13).fontColor(this.palette.inkSecondary)
        Row({ space: 10 }) {
          Button(L('Cancel')).onClick(() => { this.confirming = false; })
          Button(L('Clear Side Chat')).id('side-clear-confirm').backgroundColor(this.palette.danger)
            .onClick(() => { this.act('clear'); })
        }
      }
      Scroll(this.scroller) {
        Column({ space: 14 }) {
          if (!this.sideId || (this.detail !== null && this.detail.steps.length === 0)) {
            Text(L('Ask anything without interrupting')).fontWeight(FontWeight.Bold).fontSize(20).fontColor(this.palette.ink)
            Text(L('The side chat knows where the main conversation stands and can read the project’s files, but it changes nothing.'))
              .fontSize(15).lineHeight(22).fontColor(this.palette.inkSecondary)
            if (!this.info.archived && !this.quotes.length && !this.files.length && !this.draft && !this.busy && !this.sideId) {
              ForEach([L('How far along is it now?'), L('What has changed so far?'), L('Anything missed or risky?')],
                (question: string, index: number) => {
                  Button(question).id('side-suggestion-' + index).fontSize(14)
                    .fontColor(this.palette.ink).backgroundColor(this.palette.surface)
                    .onClick(() => {
                      this.draft = question;
                      this.persist();
                      this.act('send');
                    })
                })
            }
          } else if (this.detail) {
            if (this.detail.hasEarlierItems) {
              Button(L('Load More')).onClick(() => { this.act('earlier'); })
            }
            ForEach(this.detail.steps, (step: RichTranscriptStepDto) => {
              this.message(step)
            }, (step: RichTranscriptStepDto) =>
              `${step.id}-${step.text.length}-${step.streaming}-${step.runningToolCount}-${step.stepSummary.length}-${this.expandedStepIds.includes(step.id) ? 1 : 0}`)
            if (this.pendingPrompt.length > 0) {
              Column() {
                Text(this.pendingPrompt).fontColor(this.palette.ink).opacity(0.75)
              }
              .padding(12)
              .backgroundColor(this.palette.brandAccentSoft)
              .borderRadius(16)
              .alignSelf(ItemAlign.End)
            }
            if (this.sideIsWorking()) {
              Row({ space: 8 }) {
                LoadingProgress()
                  .width(14)
                  .height(14)
                  .color(this.palette.brandAccent)
                Column({ space: 2 }) {
                  Text(this.detail?.focusText.length === 0 ? L('Working…') : (this.detail?.focusText ?? L('Working…')))
                    .fontSize(13)
                    .fontColor(this.palette.ink)
                  if ((this.detail?.reasoningText ?? '').length > 0) {
                    Text(this.detail!.reasoningText)
                      .fontSize(12)
                      .fontColor(this.palette.inkSecondary)
                      .maxLines(3)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                  }
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')
              .padding(10)
              .backgroundColor(this.palette.surface)
              .borderRadius(12)
            }
            if (this.detail.sessionFailure) {
              Text(this.detail.sessionFailure.message).fontColor(this.palette.danger)
            }
          } else {
            LoadingProgress().width(32)
          }
        }.width('100%').padding({ top: 14, bottom: 14 })
      }.layoutWeight(1).width('100%').align(Alignment.Top)
      .onWillScroll((offset: number) => { if (offset < 0) this.atEnd = false; })
      .onReachEnd(() => { this.atEnd = true; })
      if (this.retrying || this.problem) {
        Row({ space: 8 }) {
          SymbolGlyph($r('sys.symbol.exclamationmark_triangle'))
            .fontSize(15)
            .fontColor([this.palette.indicatorOrange])
          Text(this.problem || L('Retrying…'))
            .fontSize(13)
            .fontColor(this.palette.ink)
            .layoutWeight(1)
        }
        .width('100%')
        .padding({ left: 10, right: 10, top: 8, bottom: 8 })
        .backgroundColor(this.palette.warningSoft)
        .borderRadius(10)
        .border({ width: 0.5, color: this.palette.indicatorOrange })
      }
      if (!this.info.archived) {
        Column({ space: 6 }) {
          ForEach(this.quotes, (q: MessageQuoteDto, idx: number) => {
            Row({ space: 6 }) {
              SymbolGlyph($r('sys.symbol.xmark')).fontSize(14).fontColor([this.palette.inkSecondary])
              Text(q.text).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
                .fontColor(this.palette.inkSecondary)
            }.width('100%')
              .onClick(() => { this.quotes.splice(idx, 1); this.persist(); })
          })
          ForEach(this.files, (file: AttachmentRefDto, idx: number) => {
            Row({ space: 6 }) {
              SymbolGlyph($r('sys.symbol.xmark')).fontSize(14).fontColor([this.palette.brandAccent])
              Text(file.name).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
                .fontColor(this.palette.brandAccent)
            }.width('100%')
              .onClick(() => { this.files.splice(idx, 1); this.persist(); })
          })
          TextArea({ text: this.draft, placeholder: this.sidePlaceholder() })
            .id('side-input').maxLines(6).fontColor(this.palette.ink).backgroundColor(this.palette.surface)
            .onChange((text: string) => { this.draft = text; this.persist(); })
          Row({ space: 8 }) {
            Text(this.model?.label ?? L('Model')).id('side-model').maxLines(1).layoutWeight(1)
              .fontColor(this.palette.brandAccent).bindMenu(this.modelMenu())
            if (this.detail?.session?.status === 'running') {
              Button(L('Stop')).id('side-stop').onClick(() => { this.act('stop'); })
            }
            Button({ type: ButtonType.Circle }) {
              SymbolGlyph($r('sys.symbol.arrow_up')).fontSize(20).fontColor(['#FFFFFF'])
            }.width(40).height(40).id('side-send').accessibilityText(L('Send')).backgroundColor(this.palette.brandAccent)
              .enabled(!this.isMachineOffline() && (this.draft.trim().length > 0 || this.quotes.length > 0 || this.files.length > 0))
              .onClick(() => { this.act('send'); })
          }.width('100%')
        }.enabled(!this.confirming && !this.isMachineOffline())
      }
    }
    .id('side-chat').padding(16).backgroundColor(this.palette.bg).height('100%').width('100%')
  }

  @Builder
  actions() {
    Menu() {
      if (!this.info.archived) {
        MenuItem({ content: L('Turn into a Session') }).id('side-promote').onClick(() => { this.act('fork'); })
      }
      MenuItem({ content: L('Clear Side Chat') }).id('side-clear').onClick(() => { this.confirming = true; })
    }
  }

  @Builder
  modelMenu() {
    Menu() {
      MenuItem({ content: L('Default') }).onClick(() => { this.model = undefined; })
      ForEach(this.info.models, (model: SideModelDto) => {
        MenuItem({ content: model.label }).onClick(() => { this.pickModel(model); })
      })
    }
  }
}
