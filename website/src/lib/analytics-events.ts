export const analyticsSections = [
  'hero', 'explore', 'counter_source', 'home_showcase', 'install', 'article', 'source_excerpts',
  'source_revision', 'native_run', 'demo_stage', 'demo_run', 'featured_app', 'featured_counter',
  'foundations', 'state', 'layout',
] as const;

export const snippetIds = ['counter_imports', 'full_source'] as const;
type Section = typeof analyticsSections[number];
type Snippet = typeof snippetIds[number];
export type CopyOutcome = 'success' | 'selection_fallback' | 'unavailable';
export type CopyType = 'full_source' | 'install' | 'run';
export type DemoFailure = 'timeout' | 'load' | 'unsupported';

type LinkParameters = { placement: Placement; destination_category: Category; destination_route?: string };
export type Placement = 'header' | 'footer' | 'home' | 'side' | 'toc' | 'prev_next' | 'body';
export type Category = 'internal' | 'anchor' | 'repository' | 'source' | 'scene' | 'npm' | 'package_docs' | 'godot' | 'publisher';

export interface AnalyticsAttribution {
  page_location: string;
  page_referrer: string;
  campaign_source?: string;
  campaign_medium?: string;
  campaign_name?: string;
}

export interface AnalyticsEvents {
  navigation_click: LinkParameters;
  doc_navigation: LinkParameters;
  get_started_click: LinkParameters;
  install_intent: LinkParameters;
  source_link_click: LinkParameters;
  demo_source_click: LinkParameters;
  local_run_click: LinkParameters;
  scroll_depth: { percent: 25 | 50 | 75 | 90 | 100 };
  section_view: { section_id: Section };
  run_instructions_view: { recipe: 'go_do' | 'checkout' };
  snippet_expand: { snippet_id: Snippet };
  source_copy: { copy_type: 'full_source' | 'install'; copy_outcome: CopyOutcome };
  run_command_copy: { copy_type: 'run'; copy_outcome: CopyOutcome; recipe: 'go_do' | 'checkout'; recipe_os: 'macos_linux' };
  demo_launch: { attempt: 'initial' | 'retry' };
  demo_ready: { duration_ms: number };
  demo_error: { error_category: DemoFailure; duration_ms: number };
  demo_close: { close_reason: 'button' | 'escape'; active_ms?: number };
  demo_fullscreen: Record<string, never>;
  demo_first_interaction: Record<string, never>;
}
