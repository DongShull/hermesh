import { resourceManager } from '@kit.LocalizationKit';

// Canvas, markup and the window API still need concrete colors. Resolve both
// configurations once, independently of the device's current color mode.
export interface HermeshPalette {
  isDark: boolean;
  fixedLight: string;
  disabledInk: string;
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
  sidebar: string;
  menu: string;
  bar: string;
  badgeBorder: string;
  selection: string;
  popover: string;
  linkLine: string;
  storageOther: string;
  warningBorder: string;
  searchMatch: string;
  fileOrange: string;
  mark: string;
  markText: string;
  gitMergedBadge: string;
  gitAddSoft: string;
  gitMergedBadgeSoft: string;
  gitDirtySoft: string;
  gitAddBorder: string;
  gitMergedBadgeBorder: string;
  gitDirtyBorder: string;
  herAccent: string;
  shadowSmall: string;
  shadowCard: string;
  shadowOverlay: string;
  thumb: string;
  demoBar: string;
  demoOverlay: string;
  drawerMask: string;
  disabledOpacity: number;
  mathArgb: number;
}

export let LIGHT_PALETTE: HermeshPalette;
export let DARK_PALETTE: HermeshPalette;

function color(manager: resourceManager.ResourceManager, fallback: Resource, system?: Resource): string {
  let argb: number;
  if (system !== undefined) {
    try {
      argb = manager.getColorSync(system.id);
    } catch {
      argb = manager.getColorSync(fallback.id);
    }
  } else {
    argb = manager.getColorSync(fallback.id);
  }
  const hex = (argb >>> 0).toString(16).padStart(8, '0').toUpperCase();
  return '#' + (hex.startsWith('FF') ? hex.slice(2) : hex);
}

function resolvePalette(resources: resourceManager.ResourceManager, dark: boolean): HermeshPalette {
  const config = resources.getOverrideConfiguration();
  config.colorMode = dark ? resourceManager.ColorMode.DARK : resourceManager.ColorMode.LIGHT;
  const manager = resources.getOverrideResourceManager(config);
  const ink = color(manager, $r('app.color.ink'), $r('sys.color.font_primary'));
  let disabledOpacity = 0.4;
  try {
    disabledOpacity = manager.getNumber($r('sys.float.interactive_disable').id);
  } catch {
    // Keep disabled controls visible if the system float is unavailable.
  }
  return {
    isDark: dark,
    fixedLight: color(manager, $r('app.color.fixed_light_content')),
    disabledInk: color(manager, $r('app.color.ink_tertiary'), $r('sys.color.font_fourth')),
    bg: color(manager, $r('app.color.bg'), $r('sys.color.background_primary')),
    surface: color(manager, $r('app.color.surface'), $r('sys.color.comp_background_list_card')),
    surfaceElevated: color(manager, $r('app.color.surface_elevated'), $r('sys.color.comp_background_float')),
    surfaceCode: color(manager, $r('app.color.surface_code')),
    ink: ink,
    inkSecondary: color(manager, $r('app.color.ink_secondary'), $r('sys.color.font_secondary')),
    inkTertiary: color(manager, $r('app.color.ink_tertiary'), $r('sys.color.font_tertiary')),
    border: color(manager, $r('app.color.border'), $r('sys.color.comp_border_color')),
    borderSubtle: color(manager, $r('app.color.border_subtle'), $r('sys.color.comp_outline_color')),
    separator: color(manager, $r('app.color.separator'), $r('sys.color.comp_divider')),
    fill: color(manager, $r('app.color.fill'), $r('sys.color.comp_background_tertiary')),
    fill2: color(manager, $r('app.color.fill2'), $r('sys.color.comp_background_secondary')),
    fill3: color(manager, $r('app.color.fill3')),
    accent: color(manager, $r('app.color.accent')),
    accentSoft: color(manager, $r('app.color.accent_soft')),
    accentText: color(manager, $r('app.color.accent_text')),
    brandAccent: color(manager, $r('app.color.brand_accent')),
    brandAccentSoft: color(manager, $r('app.color.brand_accent_soft')),
    bubble: color(manager, $r('app.color.bubble')),
    bubbleText: color(manager, $r('app.color.bubble_text')),
    indicatorOrange: color(manager, $r('app.color.indicator_orange')),
    success: color(manager, $r('app.color.success')),
    successSoft: color(manager, $r('app.color.success_soft')),
    warning: color(manager, $r('app.color.warning')),
    warningSoft: color(manager, $r('app.color.warning_soft')),
    danger: color(manager, $r('app.color.danger')),
    dangerSoft: color(manager, $r('app.color.danger_soft')),
    diffAddBg: color(manager, $r('app.color.diff_add_bg')),
    diffAddFg: color(manager, $r('app.color.diff_add_fg')),
    diffDelBg: color(manager, $r('app.color.diff_del_bg')),
    diffDelFg: color(manager, $r('app.color.diff_del_fg')),
    gitAdd: color(manager, $r('app.color.git_add')),
    gitDel: color(manager, $r('app.color.git_del')),
    gitMerged: color(manager, $r('app.color.git_merged')),
    gitDirty: color(manager, $r('app.color.git_dirty')),
    sidebar: color(manager, $r('app.color.sidebar')),
    menu: color(manager, $r('app.color.menu')),
    bar: color(manager, $r('app.color.bar')),
    badgeBorder: color(manager, $r('app.color.badge_border')),
    selection: color(manager, $r('app.color.selection')),
    popover: color(manager, $r('app.color.popover')),
    linkLine: color(manager, $r('app.color.link_line')),
    storageOther: color(manager, $r('app.color.storage_other')),
    warningBorder: color(manager, $r('app.color.warning_border')),
    searchMatch: color(manager, $r('app.color.search_match')),
    fileOrange: color(manager, $r('app.color.file_orange')),
    mark: color(manager, $r('app.color.mark')),
    markText: color(manager, $r('app.color.mark_text')),
    gitMergedBadge: color(manager, $r('app.color.git_merged_badge')),
    gitAddSoft: color(manager, $r('app.color.git_add_soft')),
    gitMergedBadgeSoft: color(manager, $r('app.color.git_merged_badge_soft')),
    gitDirtySoft: color(manager, $r('app.color.git_dirty_soft')),
    gitAddBorder: color(manager, $r('app.color.git_add_border')),
    gitMergedBadgeBorder: color(manager, $r('app.color.git_merged_badge_border')),
    gitDirtyBorder: color(manager, $r('app.color.git_dirty_border')),
    herAccent: color(manager, $r('app.color.her_accent')),
    shadowSmall: color(manager, $r('app.color.shadow_small')),
    shadowCard: color(manager, $r('app.color.shadow_card')),
    shadowOverlay: color(manager, $r('app.color.shadow_overlay')),
    thumb: color(manager, $r('app.color.thumb')),
    demoBar: color(manager, $r('app.color.demo_bar')),
    demoOverlay: color(manager, $r('app.color.demo_overlay')),
    drawerMask: color(manager, $r('app.color.drawer_mask')),
    disabledOpacity: disabledOpacity,
    mathArgb: (0xff000000 | Number.parseInt(ink.slice(-6), 16)) >>> 0,
  };
}

export function initializePalettes(resources: resourceManager.ResourceManager): void {
  LIGHT_PALETTE = resolvePalette(resources, false);
  DARK_PALETTE = resolvePalette(resources, true);
}

export function paletteForMode(darkMode: boolean): HermeshPalette {
  return darkMode ? DARK_PALETTE : LIGHT_PALETTE;
}

export function appTheme(dark: boolean): CustomTheme {
  const p = paletteForMode(dark);
  return {
    colors: {
      brand: p.brandAccent,
      fontPrimary: p.ink,
      fontSecondary: p.inkSecondary,
      fontTertiary: p.inkTertiary,
      fontEmphasize: p.brandAccent,
      backgroundPrimary: p.bg,
      compDivider: p.separator,
      interactivePressed: $r('sys.color.interactive_pressed'),
      interactiveHover: $r('sys.color.interactive_hover'),
      interactiveFocus: $r('sys.color.interactive_focus'),
    },
  };
}
