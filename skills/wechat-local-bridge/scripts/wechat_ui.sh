#!/bin/bash
# Manual, step-by-step WeChat UI driving for what `send` cannot do:
# sending files, real @mentions, and working when extra WeChat windows are open.
# Every step is separate so the Agent can screenshot and check before pressing Enter.
# Tested on WeChat 4.1.8 (macOS), 2026-12-11.
set -euo pipefail
cmd="${1:-}"; shift || true

js() { osascript -l JavaScript -e "$1"; }

case "$cmd" in
  windows)   # list WeChat windows (name | position | size)
    osascript -e 'tell application "System Events" to tell process "WeChat"
      set out to ""
      repeat with w in windows
        set out to out & (name of w) & " | " & (position of w as string) & " | " & (size of w as string) & linefeed
      end repeat
      return out
    end tell' ;;
  later-update)   # dismiss the "软件更新" dialog with 稍后提示我 (never installs)
    osascript -e 'tell application "System Events" to tell process "WeChat" to click (first button of window "软件更新" whose title is "稍后提示我")' ;;
  shot)   # screenshot scaled to 1400px wide; prints path and the factor to convert screenshot px -> click points
    out="${1:-/tmp/wx-shot.png}"
    screencapture -x /tmp/wx-shot-full.png
    sips -Z 1400 /tmp/wx-shot-full.png --out "$out" >/dev/null
    w=$(js 'ObjC.import("AppKit"); $.NSScreen.mainScreen.frame.size.width')
    echo "$out factor=$(python3 -c "print(round($w/1400,4))")" ;;
  search)   # raise the main window "微信", Cmd+F, paste the chat name; then use `down N` + `enter`
    js 'const se=Application("System Events"); const app=Application.currentApplication(); app.includeStandardAdditions=true;
      Application("WeChat").activate(); delay(0.5);
      const p=se.processes.byName("WeChat"); p.frontmost=true;
      const w=p.windows().filter(x=>x.name()==="微信"); if(w.length!==1) throw new Error("main_window_not_unique");
      w[0].actions.byName("AXRaise").perform(); delay(0.4);
      se.keystroke("f",{using:"command down"}); delay(0.3); se.keystroke("a",{using:"command down"});
      app.setTheClipboardTo('"$(python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$1")"');
      se.keyCode(9,{using:"command down"}); delay(2.0); "ok"' ;;
  down)   # press Down arrow N times (search results / @ picker)
    n="${1:-1}"; js "const se=Application('System Events'); for(let i=0;i<$n;i++){se.keyCode(125); delay(0.15);} 'ok'" ;;
  click)   # real mouse click at logical point x y (screenshot px * factor)
    cliclick "c:$1,$2" ;;
  at)   # type "@" + paste filter text to open the member picker; then `down N` + `enter`
    js 'const se=Application("System Events"); const app=Application.currentApplication(); app.includeStandardAdditions=true;
      se.keystroke("@"); delay(0.6); app.setTheClipboardTo('"$(python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$1")"');
      se.keyCode(9,{using:"command down"}); delay(1.0); "ok"' ;;
  paste-text)   # paste text at the cursor (does NOT send)
    js 'const se=Application("System Events"); const app=Application.currentApplication(); app.includeStandardAdditions=true;
      app.setTheClipboardTo('"$(python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$1")"');
      se.keyCode(9,{using:"command down"}); delay(0.5); "ok"' ;;
  paste-file)   # put a file on the clipboard and paste it into the input box (does NOT send)
    js 'ObjC.import("AppKit"); const se=Application("System Events");
      const pb=$.NSPasteboard.generalPasteboard; pb.clearContents;
      pb.writeObjects($.NSArray.arrayWithObject($.NSURL.fileURLWithPath('"$(python3 -c 'import json,os,sys;print(json.dumps(os.path.abspath(sys.argv[1])))' "$1")"')));
      se.keyCode(9,{using:"command down"}); delay(1.5); "ok"' ;;
  enter)   # press Enter once (sends whatever is in the input box)
    js 'Application("System Events").keyCode(36); delay(1.0); "ok"' ;;
  *)
    echo "usage: $0 windows|later-update|shot [out]|search NAME|down N|click X Y|at FILTER|paste-text TEXT|paste-file PATH|enter" >&2; exit 2 ;;
esac
