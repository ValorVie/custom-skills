#!/usr/bin/env python3
"""
SessionStart Hook - Load previous session context

Cross-platform (Windows, macOS, Linux)

Runs when a new Claude session starts. Loads the most recent session's
structured facts and injects them as context, then performs package
manager detection and alias display.
"""

import sys
from pathlib import Path

# Add scripts directory to path for imports
sys.path.insert(0, str(Path(__file__).parent.parent))

from utils import (
    get_sessions_dir,
    get_learned_skills_dir,
    find_files,
    read_file,
    ensure_dir,
    log,
    output,
    detect_package_manager,
    get_selection_prompt
)

MAX_CONTEXT_BYTES = 10 * 1024  # 10 KB


def main():
    sessions_dir = get_sessions_dir()
    learned_dir = get_learned_skills_dir()

    # Ensure directories exist
    ensure_dir(sessions_dir)
    ensure_dir(learned_dir)

    # Load and inject the most recent session's structured facts
    _load_recent_session(sessions_dir)

    # Check for learned skills
    learned_skills = find_files(learned_dir, '*.md')
    if learned_skills:
        log(f"[SessionStart] {len(learned_skills)} learned skill(s) available in {learned_dir}")

    # Check for session aliases
    _show_session_aliases()

    # Detect and report package manager
    pm = detect_package_manager()
    log(f"[SessionStart] Package manager: {pm['name']} ({pm['source']})")

    # If package manager was detected via fallback, show selection prompt
    if pm['source'] in ('fallback', 'default'):
        log('[SessionStart] No package manager preference found.')
        log(get_selection_prompt())

    sys.exit(0)


def _load_recent_session(sessions_dir: Path):
    """Load the most recent session file and output its content."""
    recent_sessions = find_files(sessions_dir, '*.tmp', max_age=7)

    if not recent_sessions:
        log('[SessionStart] No recent session files found')
        return

    log(f"[SessionStart] Found {len(recent_sessions)} recent session(s)")

    latest = recent_sessions[0]
    latest_path = Path(latest['path'])
    content = read_file(latest_path)

    if not content or content.strip() == '':
        log(f'[SessionStart] Latest session file is empty: {latest_path.name}')
        return

    # Truncate if too large
    truncated = False
    if len(content.encode('utf-8')) > MAX_CONTEXT_BYTES:
        content = content[:MAX_CONTEXT_BYTES]
        truncated = True

    # Extract date from filename for the boundary marker
    session_date = latest_path.stem.replace('-session', '')

    # Output to stdout (injected into Claude's context)
    lines = [f'[上次會話摘要 - {session_date}]']
    lines.append(content)
    if truncated:
        lines.append('[內容已截斷]')
    lines.append('[/上次會話摘要]')

    output('\n'.join(lines))
    log(f'[SessionStart] Loaded session context: {latest_path.name}')


def _show_session_aliases():
    """Display available session aliases via Node.js subprocess."""
    import subprocess

    # Locate the lib directory (sibling to memory-persistence)
    lib_dir = Path(__file__).parent.parent / 'lib'
    aliases_script = lib_dir / 'session-aliases.js'

    if not aliases_script.exists():
        return

    try:
        result = subprocess.run(
            ['node', '-e',
             f"const aa = require('{aliases_script}');"
             "const aliases = aa.listAliases({ limit: 5 });"
             "if (aliases.length > 0) {"
             "  console.log(JSON.stringify(aliases));"
             "}"],
            capture_output=True, text=True, timeout=5
        )
        if result.returncode == 0 and result.stdout.strip():
            import json
            aliases = json.loads(result.stdout.strip())
            if aliases:
                log(f'[SessionStart] {len(aliases)} session alias(es) available:')
                for a in aliases:
                    log(f'  {a["name"]} → {a.get("sessionPath", "")}')
    except (FileNotFoundError, subprocess.TimeoutExpired, Exception) as e:
        log(f'[SessionStart] Alias check skipped: {e}')


if __name__ == '__main__':
    try:
        main()
    except Exception as e:
        print(f'[SessionStart] Error: {e}', file=sys.stderr)
        sys.exit(0)  # Don't block on errors
