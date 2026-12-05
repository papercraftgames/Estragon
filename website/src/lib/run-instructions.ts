import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { examplesRevision, repository } from './documentation-source.ts';

const goDoDocsRevision = '54059d3ce99d9f69d832c318c8b29fe2a9a90594';
const goDoRunDigest = '91dac5f0e079c933372a07a22f1531b0ad726d7aa93ca3f7eb30cf1f2c4e6970';
export const goDoInstructions = `https://github.com/papercraftgames/estragon-demos/blob/${goDoDocsRevision}/go-do/README.md`;

export function goDoRun() {
  const recipe = readFileSync(resolve(process.cwd(), 'src/data/go-do-run.sh.txt'), 'utf8');
  if (createHash('sha256').update(recipe).digest('hex') !== goDoRunDigest) {
    throw new Error('Go Do launch instructions differ from the reviewed public README.');
  }
  return recipe.trimEnd();
}

export function checkoutRun(scene: string, generated: string) {
  if (!/^examples\/[a-z0-9_]+\/[A-Za-z0-9_]+\.tscn$/.test(scene) ||
      generated !== scene.replace(/\/([^/]+)\.tscn$/, '/generated/$1.gd')) {
    throw new Error(`Invalid native scene and generated script pair: ${scene}`);
  }

  return `(
  set -e
  godot=""
  existing_checkout=""

  fail() { printf '%s\\n' "$1" >&2; exit 1; }
  command -v git >/dev/null || fail "Install Git first."

  if [ -z "$godot" ]; then
    case "$(uname -s)" in
      Darwin) godot="/Applications/Godot.app/Contents/MacOS/Godot" ;;
      Linux) godot="$(command -v godot || command -v godot4 || true)" ;;
      *) fail "Set godot above to an absolute executable path." ;;
    esac
  fi
  case "$godot" in /*) ;; *) fail "Set godot above to an absolute executable path." ;; esac
  [ -x "$godot" ] || fail "Set godot above to your Godot 4.7 executable."
  case "$("$godot" --version)" in
    4.7.stable.*|4.7.0.stable.*) ;;
    *) fail "This recipe uses Godot 4.7 stable. Check the godot path above." ;;
  esac

  checkout="\${existing_checkout:-$PWD/Estragon}"
  case "$checkout" in /*) ;; *) fail "Use an absolute checkout path." ;; esac
  if [ -z "$existing_checkout" ]; then
    if [ -e "$checkout" ] || [ -L "$checkout" ]; then
      fail "Estragon already exists. Set existing_checkout above or use another directory."
    fi
    git clone ${repository}.git "$checkout"
    git -C "$checkout" switch --detach ${examplesRevision}
  fi

  cd "$checkout" || fail "Estragon checkout directory is missing."
  [ -f project.godot ] && [ -f addons/estragon/editor/plugin.cfg ] &&
    [ -f ${scene} ] && [ -f ${generated} ] ||
    fail "Select an Estragon checkout containing this scene and its generated script."
  "$godot" --headless --path . --editor --import
  "$godot" --path . "res://${scene}"
)`;
}

export function packageInstall(command: string) {
  return `(
  set -e
  command -v yarn >/dev/null || { printf '%s\\n' "Install Yarn first." >&2; exit 1; }
  [ -f project.godot ] && [ -f package.json ] ||
    { printf '%s\\n' "Open a terminal in your Godot project root with a package.json." >&2; exit 1; }
  [ ! -f addons/estragon/editor/plugin.cfg ] ||
    { printf '%s\\n' "This project already contains the Estragon addon." >&2; exit 1; }
  ${command}
)`;
}
